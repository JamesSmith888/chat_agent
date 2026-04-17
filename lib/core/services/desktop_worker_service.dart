import 'dart:async';
import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../constants/app_constants.dart';
import '../di/dio_client.dart';
import '../../features/chat/data/client_result_repository.dart';
import 'desktop_tool_executor.dart';

/// SSE worker service for the Flutter desktop app.
///
/// On macOS / Windows / Linux the app registers itself with the Python server
/// as a desktop worker.  The server routes all ``desktop__`` tool calls for
/// the authenticated user to this connection.  The service:
///
///   1. Connects to ``GET /api/v1/desktop/worker/stream?device_id=<stable-uuid>``
///      after login.
///   2. Listens for ``desktop_tool_request`` events.
///   3. Executes the requested command via [DesktopToolExecutor.executeCommand].
///   4. POSTs the result to ``POST /api/v1/chat/client-tool-result``.
///   5. Auto-reconnects on disconnect with exponential backoff.
///
/// Only runs on desktop platforms where [DesktopToolExecutor.isSupported] is
/// true.  On iOS/Android this service is a no-op.
class DesktopWorkerService {
  DesktopWorkerService(this._ref);

  final Ref _ref;

  bool _running = false;
  Dio? _activeDio;
  StreamSubscription<String>? _subscription;

  /// Start the worker connection.  Safe to call multiple times — subsequent
  /// calls while already running are no-ops.
  Future<void> start() async {
    if (!DesktopToolExecutor.isSupported) return;
    if (_running) return;
    _running = true;
    unawaited(_connectLoop());
  }

  /// Stop the worker and disconnect cleanly.
  Future<void> stop() async {
    _running = false;
    await _subscription?.cancel();
    _subscription = null;
    _activeDio?.close(force: true);
    _activeDio = null;
  }

  Future<void> _connectLoop() async {
    var backoff = const Duration(seconds: 2);
    const maxBackoff = Duration(seconds: 30);

    while (_running) {
      try {
        await _connect();
      } on DioException catch (e) {
        // Permanent auth/authorization failures mean the credentials are
        // invalid or revoked.  Retrying is pointless — stop the loop so we
        // don't drain battery indefinitely after a logout or token revocation.
        final statusCode = e.response?.statusCode;
        if (statusCode == 401 || statusCode == 403) {
          debugPrint('[DesktopWorker] Auth error ($statusCode) — stopping worker loop');
          _running = false;
          break;
        }
        debugPrint('[DesktopWorker] Connection error: $e');
      } catch (e) {
        debugPrint('[DesktopWorker] Connection error: $e');
      }
      if (!_running) break;
      debugPrint('[DesktopWorker] Reconnecting in ${backoff.inSeconds}s…');
      await Future<void>.delayed(backoff);
      backoff = Duration(
        seconds: (backoff.inSeconds * 2).clamp(2, maxBackoff.inSeconds),
      );
    }
  }

  Future<void> _connect() async {
    final manager = _ref.read(tokenRefreshManagerProvider);
    final token = await manager.getAccessToken();
    if (token == null) {
      debugPrint('[DesktopWorker] No access token — skipping connection');
      // Wait a bit and retry; the user may not be logged in yet.
      await Future<void>.delayed(const Duration(seconds: 5));
      return;
    }

    final deviceId = await _getOrCreateDeviceId();
    final url =
        '${AppConstants.effectiveAgentBaseUrl}${AppConstants.desktopWorkerStreamPath}'
        '?device_id=$deviceId';

    debugPrint('[DesktopWorker] Connecting: $url');

    final dio = Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(minutes: 60),
        headers: {
          'Accept': 'text/event-stream',
          'Authorization': 'Bearer $token',
        },
        responseType: ResponseType.stream,
      ),
    );
    // Assign _activeDio immediately after construction so that stop() can always
    // close this instance, even if an exception fires before we reach the try block.
    _activeDio = dio;

    try {
      final response = await dio.get<ResponseBody>(url);
      final stream = response.data!.stream;
      final buffer = StringBuffer();

      final completer = Completer<void>();

      _subscription = stream
          .cast<List<int>>()
          .transform(utf8.decoder)
          .listen(
        (chunk) {
          buffer.write(chunk);

          // Guard against unbounded buffer growth from malformed or adversarial
          // SSE streams.  A legitimate SSE event fits well within a few KB;
          // 1 MB without a double-newline delimiter indicates something has gone
          // wrong (e.g. the server sent raw binary or a runaway log line).
          // Trigger a reconnect rather than risk an OOM crash.
          if (buffer.length > 1000000) {
            debugPrint(
              '[DesktopWorker] SSE buffer overflow (${buffer.length} chars) — reconnecting',
            );
            completer.completeError(StateError('SSE buffer overflow'));
            return;
          }

          final raw = buffer.toString();
          final parts = raw.split('\n\n');
          buffer.clear();
          buffer.write(parts.last);

          for (var i = 0; i < parts.length - 1; i++) {
            final line = parts[i].trim();
            if (line.startsWith('data: ')) {
              _handleEvent(line.substring(6));
            }
          }
        },
        onError: (Object e) {
          debugPrint('[DesktopWorker] Stream error: $e');
          completer.completeError(e);
        },
        onDone: () {
          debugPrint('[DesktopWorker] Stream closed');
          if (!completer.isCompleted) completer.complete();
        },
        cancelOnError: true,
      );

      await completer.future;
    } finally {
      await _subscription?.cancel();
      _subscription = null;
      dio.close(force: true);
      if (_activeDio == dio) _activeDio = null;
    }
  }

  void _handleEvent(String data) {
    if (data.trim().isEmpty) return;
    try {
      final json = jsonDecode(data) as Map<String, dynamic>;
      final type = json['type'] as String? ?? '';
      if (type == 'connected') {
        debugPrint(
          '[DesktopWorker] Connected as device: ${json['device_id']}',
        );
        return;
      }
      if (type == 'desktop_tool_request') {
        _executeTool(json);
      }
    } catch (e) {
      debugPrint('[DesktopWorker] Failed to parse event: $e');
    }
  }

  void _executeTool(Map<String, dynamic> event) {
    final toolName = event['tool_name'] as String? ?? '';
    final threadId = event['thread_id'] as String? ?? '';
    final args = event['args'] as Map<String, dynamic>? ?? {};

    debugPrint('[DesktopWorker] Executing: $toolName');

    // Run async but do not block the event loop.
    unawaited(_runAndReport(toolName, threadId, args));
  }

  Future<void> _runAndReport(
    String toolName,
    String threadId,
    Map<String, dynamic> args,
  ) async {
    Map<String, dynamic> result;
    try {
      final command = toolName.replaceFirst('desktop__', '');
      result = await DesktopToolExecutor.executeCommand(command, args);
    } catch (e) {
      result = {'ok': false, 'data': null, 'error': e.toString()};
    }

    if (threadId.isEmpty) {
      debugPrint('[DesktopWorker] No thread_id in event — cannot post result');
      return;
    }

    try {
      final repo = _ref.read(clientResultRepositoryProvider);
      await repo.submitClientToolResult(threadId: threadId, result: result);
      debugPrint('[DesktopWorker] $toolName → ok=${result['ok']} posted');
    } catch (e) {
      debugPrint('[DesktopWorker] Failed to post result for $toolName: $e');
    }
  }

  /// Returns the stable desktop worker device ID, creating it on first use.
  static Future<String> _getOrCreateDeviceId() async {
    final prefs = await SharedPreferences.getInstance();
    final existing = prefs.getString(AppConstants.desktopWorkerDeviceIdKey);
    if (existing != null && existing.isNotEmpty) return existing;
    final newId = const Uuid().v4();
    await prefs.setString(AppConstants.desktopWorkerDeviceIdKey, newId);
    return newId;
  }
}

/// Global singleton provider for the desktop worker service.
///
/// The service is started after login and stopped on logout.
/// On mobile platforms it is instantiated but immediately exits [start] as a
/// no-op because [DesktopToolExecutor.isSupported] is false.
final desktopWorkerServiceProvider = Provider<DesktopWorkerService>((ref) {
  return DesktopWorkerService(ref);
});
