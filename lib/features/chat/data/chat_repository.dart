import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/di/dio_client.dart';

/// An individual event emitted from the SSE stream.
sealed class ChatStreamEvent {}

/// A text delta from the LLM.
class TextDeltaEvent extends ChatStreamEvent {
  TextDeltaEvent(this.content);
  final String content;
}

/// The LLM is calling an MCP tool.
class ToolCallEvent extends ChatStreamEvent {
  ToolCallEvent({
    required this.toolCallId,
    required this.toolName,
    required this.args,
  });
  final String toolCallId;
  final String toolName;
  final String args;
}

/// The MCP tool returned a result.
class ToolResultEvent extends ChatStreamEvent {
  ToolResultEvent({required this.toolCallId, required this.result});
  final String toolCallId;
  final String result;
}

/// A non-fatal error message from the server.
class ErrorEvent extends ChatStreamEvent {
  ErrorEvent(this.message);
  final String message;
}

class ChatRepository {
  ChatRepository(Ref ref) : _storage = _SecureStorageReader(ref);

  final _SecureStorageReader _storage;

  /// Sends [prompt] with optional [history] to the Python agent and returns
  /// a stream of [ChatStreamEvent]s. The stream closes when [DONE] is received.
  ///
  /// Each item in [history] must have 'role' (user|assistant) and 'content'.
  Stream<ChatStreamEvent> streamChat({
    required String prompt,
    List<Map<String, String>> history = const [],
    CancelToken? cancelToken,
  }) {
    final controller = StreamController<ChatStreamEvent>();

    _startStreaming(
      prompt: prompt,
      history: history,
      controller: controller,
      cancelToken: cancelToken,
    );

    return controller.stream;
  }

  /// Attempts to refresh the access token using the stored refresh token.
  /// Returns the new access token on success, or null if refresh failed
  /// (tokens are cleared on failure so the user is treated as logged-out).
  Future<String?> _tryRefreshToken() async {
    final refreshToken = await _storage.readRefreshToken();
    if (refreshToken == null || refreshToken.isEmpty) return null;
    try {
      final refreshDio = Dio(BaseOptions(
        baseUrl: AppConstants.baseUrl,
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 10),
        headers: {'Content-Type': 'application/json'},
      ));
      final response = await refreshDio.post(
        '${AppConstants.apiPrefix}/auth/refresh',
        data: {'refreshToken': refreshToken},
      );
      final data = (response.data as Map<String, dynamic>)['data']
          as Map<String, dynamic>;
      final newAccess = data['accessToken'] as String;
      final newRefresh = data['refreshToken'] as String;
      await _storage.saveTokens(newAccess, newRefresh);
      debugPrint('[ChatRepository] Token refreshed successfully');
      return newAccess;
    } catch (e) {
      debugPrint('[ChatRepository] Token refresh failed: $e — clearing tokens');
      await _storage.clearTokens();
      onTokensClearedHook?.call();
      return null;
    }
  }

  Future<void> _startStreaming({
    required String prompt,
    required List<Map<String, String>> history,
    required StreamController<ChatStreamEvent> controller,
    CancelToken? cancelToken,
    bool retried = false,
  }) async {
    var shouldCloseOnFinally = true;
    debugPrint('[ChatRepository] _startStreaming called, prompt_len=${prompt.length}');

    final token = await _storage.readAccessToken();
    final isAnonymous = token == null || token.isEmpty;

    if (isAnonymous) {
      debugPrint('[ChatRepository] No access token, sending as anonymous');
    } else {
      debugPrint('[ChatRepository] Token found (len=${token.length})');
    }

    final targetUrl = '${AppConstants.agentBaseUrl}/api/v1/chat/stream';
    debugPrint('[ChatRepository] POST $targetUrl (anonymous=$isAnonymous)');

    final headers = <String, dynamic>{
      'Content-Type': 'application/json',
      'Accept': 'text/event-stream',
    };
    if (!isAnonymous) {
      headers['Authorization'] = 'Bearer $token';
    }

    final dio = Dio(BaseOptions(
      baseUrl: AppConstants.agentBaseUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(minutes: 5),
      headers: headers,
      responseType: ResponseType.stream,
    ));

    try {
      debugPrint('[ChatRepository] Sending request...');
      final response = await dio.post<ResponseBody>(
        '/api/v1/chat/stream',
        data: {
          'prompt': prompt,
          'history': history,
        },
        cancelToken: cancelToken,
      );
      debugPrint('[ChatRepository] Response status=${response.statusCode}');

      final stream = response.data!.stream;
      final buffer = StringBuffer();
      var eventCount = 0;

      await for (final chunk in stream) {
        buffer.write(utf8.decode(chunk));
        final raw = buffer.toString();

        // SSE events are separated by \n\n
        final events = raw.split('\n\n');

        // The last element may be incomplete; keep it in buffer
        buffer
          ..clear()
          ..write(events.last);

        for (final event in events.take(events.length - 1)) {
          final line = event.trim();
          if (!line.startsWith('data:')) continue;

          final data = line.substring(5).trim();

          if (data == '[DONE]') {
            debugPrint('[ChatRepository] Stream DONE, total events=$eventCount');
            await controller.close();
            return;
          }

          try {
            final json = jsonDecode(data) as Map<String, dynamic>;
            final eventType = json['type'] as String?;

            if (eventType == 'text') {
              final content = json['content'] as String? ?? '';
              if (content.isNotEmpty) {
                eventCount++;
                controller.add(TextDeltaEvent(content));
              }
            } else if (eventType == 'tool_call') {
              eventCount++;
              controller.add(ToolCallEvent(
                toolCallId: json['tool_call_id'] as String? ?? '',
                toolName: json['tool_name'] as String? ?? '',
                args: json['args'] as String? ?? '',
              ));
            } else if (eventType == 'tool_result') {
              eventCount++;
              controller.add(ToolResultEvent(
                toolCallId: json['tool_call_id'] as String? ?? '',
                result: json['result'] as String? ?? '',
              ));
            } else if (eventType == 'error') {
              final message = json['message'] as String? ?? 'Unknown error';
              debugPrint('[ChatRepository] SSE error: $message');
              controller.add(ErrorEvent(message));
              await controller.close();
              return;
            } else if (json.containsKey('error')) {
              // Legacy error format
              final message = json['error'] as String? ?? 'Unknown error';
              debugPrint('[ChatRepository] SSE legacy error: $message');
              controller.addError(message);
              await controller.close();
              return;
            }
          } catch (_) {
            // Malformed SSE event — skip silently
          }
        }
      }
      debugPrint('[ChatRepository] Stream ended without [DONE]');
    } on DioException catch (e) {
      debugPrint('[ChatRepository] DioException type=${e.type} status=${e.response?.statusCode} message=${e.message}');
      debugPrint('[ChatRepository] DioException response body=${e.response?.data}');
      if (e.response?.statusCode == 401 && !retried) {
        debugPrint('[ChatRepository] 401 received, attempting token refresh...');
        final newToken = await _tryRefreshToken();
        if (newToken != null) {
          debugPrint('[ChatRepository] Token refreshed, retrying SSE request...');
          shouldCloseOnFinally = false;
          await _startStreaming(
            prompt: prompt,
            history: history,
            controller: controller,
            retried: true,
          );
          return;
        }
        debugPrint('[ChatRepository] Token refresh failed — user must re-login');
        controller.addError('Session expired. Please log in again.');
      } else {
        controller.addError(e.message ?? 'Network error');
      }
    } catch (e, st) {
      debugPrint('[ChatRepository] Unexpected error: $e\n$st');
      controller.addError(e.toString());
    } finally {
      if (shouldCloseOnFinally && !controller.isClosed) {
        await controller.close();
      }
    }
  }
}

// ---------------------------------------------------------------------------
// Thin wrapper so ChatRepository doesn't depend on FlutterSecureStorage directly
// ---------------------------------------------------------------------------

class _SecureStorageReader {
  _SecureStorageReader(this._ref);
  final Ref _ref;

  Future<String?> readAccessToken() async {
    final storage = _ref.read(secureStorageProvider);
    return storage.read(key: AppConstants.accessTokenKey);
  }

  Future<String?> readRefreshToken() async {
    final storage = _ref.read(secureStorageProvider);
    return storage.read(key: AppConstants.refreshTokenKey);
  }

  Future<void> saveTokens(String accessToken, String refreshToken) async {
    final storage = _ref.read(secureStorageProvider);
    await storage.write(key: AppConstants.accessTokenKey, value: accessToken);
    await storage.write(key: AppConstants.refreshTokenKey, value: refreshToken);
  }

  Future<void> clearTokens() async {
    final storage = _ref.read(secureStorageProvider);
    await storage.delete(key: AppConstants.accessTokenKey);
    await storage.delete(key: AppConstants.refreshTokenKey);
    await storage.delete(key: AppConstants.usernameKey);
    await storage.delete(key: AppConstants.emailKey);
  }
}

final chatRepositoryProvider = Provider<ChatRepository>((ref) {
  return ChatRepository(ref);
});
