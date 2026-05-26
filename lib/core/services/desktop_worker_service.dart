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
import 'device_authorization_handler.dart';
import 'execution_environment.dart';
import 'local_mcp_manager.dart';
import 'worker_activity.dart';
import 'worker_activity_notifier.dart';
import '../../features/mcp/presentation/local_mcp_notifier.dart';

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
    // Clear remote control indicator.
    _ref.read(remoteControlActiveProvider.notifier).state = false;
    // Stop local MCP server processes.
    if (LocalMcpManager.isSupported) {
      await _ref.read(localMcpManagerProvider).stopAll();
    }
  }

  Future<void> _connectLoop() async {
    var backoff = const Duration(seconds: 2);
    const maxBackoff = Duration(seconds: 30);

    while (_running) {
      try {
        await _connect();
      } on DioException catch (e) {
        final statusCode = e.response?.statusCode;
        if (statusCode == 401) {
          // The access token may have silently expired while the service was
          // idle.  The local ±2-minute proactive-refresh window in
          // TokenRefreshManager does not cover every scenario (e.g. the app
          // was suspended for a long period).  Attempt a single explicit
          // refresh before giving up — this handles the case where the
          // refresh token is still valid but the access token was rejected by
          // the server.
          debugPrint('[DesktopWorker] 401 received — attempting token refresh');
          final manager = _ref.read(tokenRefreshManagerProvider);
          try {
            await manager.refreshToken();
          } catch (_) {
            // Swallow; getAccessToken() below is the authoritative gate.
          }
          final newToken = await manager.getAccessToken();
          if (newToken != null) {
            debugPrint(
              '[DesktopWorker] Token refreshed — retrying immediately',
            );
            // Skip the backoff delay: reconnect at once with fresh credentials.
            continue;
          }
          debugPrint('[DesktopWorker] Session expired — stopping worker loop');
          _running = false;
          break;
        }
        if (statusCode == 403) {
          // 403 is a hard permission failure that a token refresh cannot
          // resolve (e.g. the account no longer has access).
          debugPrint('[DesktopWorker] 403 Forbidden — stopping worker loop');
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
    final metadata = desktopWorkerRegistrationMetadata();
    final baseUri = Uri.parse(
      '${AppConstants.effectiveAgentBaseUrl}${AppConstants.desktopWorkerStreamPath}',
    );
    final url = baseUri
        .replace(queryParameters: {'device_id': deviceId, ...metadata})
        .toString();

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
      // Clear remote control indicator — will re-activate on next tool dispatch.
      _ref.read(remoteControlActiveProvider.notifier).state = false;
    }
  }

  void _handleEvent(String data) {
    if (data.trim().isEmpty) return;
    try {
      final json = jsonDecode(data) as Map<String, dynamic>;
      final type = json['type'] as String? ?? '';
      if (type == 'connected') {
        debugPrint('[DesktopWorker] Connected as device: ${json['device_id']}');
        // Start local MCP servers and report their tools to the Python server.
        unawaited(
          _startMcpServersAndReport(json['device_id'] as String? ?? ''),
        );
        return;
      }
      if (type == 'desktop_tool_request') {
        _executeTool(json);
        return;
      }
      if (type == 'authorization_request') {
        _handleAuthorizationRequest(json);
        return;
      }
      if (type == 'mcp_tool_request') {
        _executeMcpTool(json);
      }
    } catch (e) {
      debugPrint('[DesktopWorker] Failed to parse event: $e');
    }
  }

  void _executeTool(Map<String, dynamic> event) {
    final toolName = event['tool_name'] as String? ?? '';
    final toolCallId = event['tool_call_id'] as String? ?? toolName;
    final threadId = event['thread_id'] as String? ?? '';
    final args = event['args'] as Map<String, dynamic>? ?? {};

    debugPrint('[DesktopWorker] Executing: $toolName');

    // Activate remote control indicator (camera-LED style) on first tool dispatch.
    _ref.read(remoteControlActiveProvider.notifier).state = true;

    // Record activity for the PC-side activity panel.
    final argsSummary = _summarizeArgs(args);
    _ref
        .read(workerActivityNotifierProvider.notifier)
        .addActivity(
          WorkerActivityEvent(
            id: toolCallId,
            toolName: toolName,
            argsSummary: argsSummary,
            status: WorkerActivityStatus.executing,
            startedAt: DateTime.now(),
          ),
        );

    // Run async but do not block the event loop.
    unawaited(_runAndReport(toolName, toolCallId, threadId, args));
  }

  Future<void> _runAndReport(
    String toolName,
    String toolCallId,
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

    // Update activity status.
    final success = result['ok'] == true;
    _ref
        .read(workerActivityNotifierProvider.notifier)
        .completeActivity(toolCallId, success: success);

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

  // ---------------------------------------------------------------------------
  // Local MCP integration
  // ---------------------------------------------------------------------------

  /// Called once the SSE stream connects.  Starts enabled local MCP servers,
  /// collects the tool manifest, and reports it to the Python server so that
  /// the Agent can expose `lm_*` tools in the current session.
  Future<void> _startMcpServersAndReport(String deviceId) async {
    if (!LocalMcpManager.isSupported) return;
    final manager = _ref.read(localMcpManagerProvider);
    await manager.startEnabledServers();
    await _reportMcpTools(deviceId, manager);
  }

  /// POSTs the current tool manifest to `POST /api/v1/desktop/worker/mcp-tools`.
  Future<void> _reportMcpTools(String deviceId, LocalMcpManager manager) async {
    final tools = manager.getAvailableTools();
    if (tools.isEmpty) return;

    final tokenManager = _ref.read(tokenRefreshManagerProvider);
    final token = await tokenManager.getAccessToken();
    if (token == null) return;

    final url =
        '${AppConstants.effectiveAgentBaseUrl}/api/v1/desktop/worker/mcp-tools';
    try {
      final dio = _ref.read(dioProvider);
      await dio.post<void>(
        url,
        data: {
          'device_id': deviceId,
          'tools': tools.map((t) => t.toJson()).toList(),
        },
        options: Options(
          headers: {'Authorization': 'Bearer $token'},
          sendTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 10),
        ),
      );
      debugPrint('[DesktopWorker] Reported ${tools.length} MCP tools');
    } catch (e) {
      debugPrint('[DesktopWorker] Failed to report MCP tools: $e');
    }
  }

  /// Executes an `mcp_tool_request` event from the Python server.
  void _executeMcpTool(Map<String, dynamic> event) {
    final toolName = event['tool_name'] as String? ?? '';
    final toolCallId = event['tool_call_id'] as String? ?? toolName;
    final threadId = event['thread_id'] as String? ?? '';
    final args = event['args'] as Map<String, dynamic>? ?? {};

    debugPrint('[DesktopWorker] MCP tool request: $toolName');

    // Record activity for the PC-side activity panel.
    final argsSummary = _summarizeArgs(args);
    _ref
        .read(workerActivityNotifierProvider.notifier)
        .addActivity(
          WorkerActivityEvent(
            id: toolCallId,
            toolName: toolName,
            argsSummary: argsSummary,
            status: WorkerActivityStatus.executing,
            startedAt: DateTime.now(),
          ),
        );

    unawaited(_runMcpAndReport(toolName, toolCallId, threadId, args));
  }

  Future<void> _runMcpAndReport(
    String lmToolName,
    String toolCallId,
    String threadId,
    Map<String, dynamic> args,
  ) async {
    Map<String, dynamic> result;
    try {
      final manager = _ref.read(localMcpManagerProvider);
      // Resolve server_id from the lm_ prefix: format is lm_{id6}_{tool}
      // We need the full server UUID.  Match the id[:6] against known servers.
      final allTools = manager.getAvailableTools();
      final prefix = lmToolName.startsWith('lm_')
          ? lmToolName.substring(3)
          : lmToolName;
      // prefix is: {serverId[:6]}_{originalToolName}
      final underscoreIdx = prefix.indexOf('_');
      if (underscoreIdx < 0)
        throw StateError('Invalid lm_ tool name: $lmToolName');
      final serverIdShort = prefix.substring(0, underscoreIdx);
      final originalToolName = prefix.substring(underscoreIdx + 1);

      final match = allTools.firstWhere(
        (t) =>
            t.serverId.substring(
                  0,
                  serverIdShort.length.clamp(0, t.serverId.length),
                ) ==
                serverIdShort &&
            t.toolName == originalToolName,
        orElse: () =>
            throw StateError('No running MCP server with tool $lmToolName'),
      );

      final rawResult = await manager.callTool(
        match.serverId,
        match.toolName,
        args,
      );
      result = {'ok': true, 'data': rawResult, 'error': null};
    } catch (e) {
      result = {'ok': false, 'data': null, 'error': e.toString()};
    }

    // Update activity status.
    final mcpSuccess = result['ok'] == true;
    _ref
        .read(workerActivityNotifierProvider.notifier)
        .completeActivity(toolCallId, success: mcpSuccess);

    if (threadId.isEmpty) {
      debugPrint('[DesktopWorker] No thread_id for MCP result — cannot post');
      return;
    }

    try {
      final repo = _ref.read(clientResultRepositoryProvider);
      await repo.submitClientToolResult(threadId: threadId, result: result);
      debugPrint('[DesktopWorker] MCP $lmToolName → ok=${result['ok']} posted');
    } catch (e) {
      debugPrint('[DesktopWorker] Failed to post MCP result: $e');
    }
  }

  /// Handles an `authorization_request` event from the Python server.
  ///
  /// Pushes the request into [deviceAuthorizationProvider] so the UI layer
  /// can show a consent dialog.  The user's decision is then POSTed back by
  /// [DeviceAuthorizationNotifier.respond].
  void _handleAuthorizationRequest(Map<String, dynamic> event) {
    final deviceId = event['device_id'] as String? ?? '';
    final deviceName = event['device_name'] as String? ?? '';
    final controllerUserId = event['controller_user_id'] as String? ?? '';
    final requestedAt = event['requested_at'] as num?;

    debugPrint(
      '[DesktopWorker] Authorization request: device=$deviceId controller=$controllerUserId',
    );

    _ref.read(deviceAuthorizationProvider.notifier).showRequest(
      DeviceAuthorizationRequest(
        deviceId: deviceId,
        controllerUserId: controllerUserId,
        deviceName: deviceName,
        requestedAt: requestedAt?.toDouble(),
      ),
    );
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

  /// Returns this machine's desktop-worker device ID **iff** the current
  /// platform actually hosts a worker (i.e. macOS / Windows / Linux running
  /// the chat_agent app).  Returns `null` on iOS/Android — those platforms
  /// never register as a worker, so they have no "self" to filter from a
  /// remote-devices list.
  ///
  /// Used by the chat-page device selector to hide the local host from the
  /// "remote PC" list (otherwise a Mac running the app would see itself
  /// listed as a remote device, which is misleading).
  static Future<String?> localHostDeviceId() async {
    if (!DesktopToolExecutor.isSupported) return null;
    return _getOrCreateDeviceId();
  }

  /// Produces a concise summary of tool arguments for the activity panel.
  static String _summarizeArgs(Map<String, dynamic> args) {
    // Prefer the most descriptive field for quick visual identification.
    final path = args['path'] ?? args['file_path'] ?? args['directory'];
    if (path is String)
      return path.length > 80 ? '…${path.substring(path.length - 77)}' : path;
    final command = args['command'];
    if (command is String)
      return command.length > 80 ? '${command.substring(0, 77)}…' : command;
    final query = args['query'] ?? args['keyword'];
    if (query is String)
      return query.length > 80 ? '${query.substring(0, 77)}…' : query;
    // Fallback: serialize the whole map, truncated.
    final s = args.toString();
    return s.length > 80 ? '${s.substring(0, 77)}…' : s;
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
