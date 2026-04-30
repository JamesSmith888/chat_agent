import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/di/dio_client.dart';
import 'quota_repository.dart';

/// Sends an android tool execution result back to the Python agent.
///
/// Called by [ChatNotifier._handleAndroidTool] after the Flutter client has
/// executed the native accessibility command.  The Python-side async Future
/// is resolved and the AI agent continues with the returned data.
class ClientResultRepository {
  ClientResultRepository(Ref ref)
      : _dio = ref.read(agentDioProvider),
        _quota = ref.read(quotaRepositoryProvider);

  final Dio _dio;
  final QuotaRepository _quota;

  /// POST /api/v1/chat/client-tool-result
  ///
  /// [threadId]  The active LangGraph thread ID (= Flutter conversation ID).
  /// [result]    Shape: ``{"ok": bool, "data": dynamic, "error": String?}``
  ///
  /// Throws [DioException] on network or HTTP errors other than 404.
  /// A 404 response is silently ignored — it means the agent already moved on
  /// (timeout or session ended), which is non-fatal.
  ///
  /// The ``X-Device-Id`` header is always supplied so that the Python side can
  /// scope the per-thread anonymous owner identity to this device (constraint
  /// #115 A4).  Without it, two anonymous clients sharing the same backend
  /// would both appear as bare ``"anonymous"`` and could resolve each
  /// other's pending tool futures.
  Future<void> submitClientToolResult({
    required String threadId,
    required Map<String, dynamic> result,
  }) async {
    String? deviceId;
    try {
      deviceId = await _quota.getDeviceId();
    } catch (_) {
      // Best-effort header; the legacy "anonymous" identity remains valid
      // server-side when X-Device-Id is missing.
    }
    try {
      await _dio.post<void>(
        AppConstants.clientToolResultPath,
        data: {'thread_id': threadId, 'result': result},
        options: deviceId == null || deviceId.isEmpty
            ? null
            : Options(headers: {'X-Device-Id': deviceId}),
      );
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) {
        // Agent timed out or session ended — benign, do not propagate.
        return;
      }
      rethrow;
    }
  }
}

final clientResultRepositoryProvider = Provider<ClientResultRepository>(
  ClientResultRepository.new,
);
