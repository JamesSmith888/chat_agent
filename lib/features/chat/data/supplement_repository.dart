import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/di/dio_client.dart';
import 'quota_repository.dart';

/// Outcome of a `POST /api/v1/chat/{thread_id}/supplement` request.
///
/// Mirrors the JSON contract documented in
/// `ai-chat-agent/docs/SSE_PROTOCOL.md` § *In-flight Supplement Request*.
sealed class SupplementResult {
  const SupplementResult();
}

/// Server queued the supplement (HTTP 200 + ``ok=true``).
class SupplementQueued extends SupplementResult {
  const SupplementQueued({
    required this.supplementId,
    required this.mode,
    required this.queueSteer,
    required this.queueEnqueue,
  });
  final String supplementId;
  final String mode;
  final int queueSteer;
  final int queueEnqueue;
}

/// Honest cue from the server (HTTP 200 + ``ok=false``).
///
/// The most common case is [reason] = ``"no_active_stream"`` — the
/// caller should fall back to a regular `/stream` POST instead of
/// retrying the supplement endpoint.  Returned as a non-throwing
/// outcome so the UI can swap behaviours without a try/catch.
class SupplementInactive extends SupplementResult {
  const SupplementInactive({required this.reason, this.detail});
  final String reason;
  final String? detail;
}

/// Server rejected the supplement with HTTP 422 / 429.
///
/// [code] mirrors the documented error codes:
/// ``text_empty`` / ``text_too_long`` / ``rate_limited`` / ``queue_full``.
/// Pydantic-shape errors (invalid mode) may surface as
/// [code] = ``"invalid_request"`` with the raw Pydantic detail in
/// [message].
class SupplementRejected extends SupplementResult {
  const SupplementRejected({
    required this.statusCode,
    required this.code,
    required this.message,
  });
  final int statusCode;
  final String code;
  final String message;
}

/// Network or unexpected transport error.
///
/// Distinct from [SupplementRejected] so the UI can show "服务器繁忙，
/// 稍后再试" instead of a server-attributed reason.
class SupplementNetworkError extends SupplementResult {
  const SupplementNetworkError(this.message);
  final String message;
}

/// Thin REST client for the in-flight supplement endpoint.
///
/// One method, one purpose — this repository deliberately avoids any
/// state of its own (rate-limit tracking, retry, dedupe …) so the
/// notifier can compose it with chat-state updates without leaking
/// transport concerns.  All shape decisions live in [sendSupplement].
class SupplementRepository {
  SupplementRepository(Ref ref)
      : _dio = ref.read(agentDioProvider),
        _quota = ref.read(quotaRepositoryProvider);

  final Dio _dio;
  final QuotaRepository _quota;

  /// POST `/api/v1/chat/{threadId}/supplement` with [text] / [mode].
  ///
  /// Returns one of [SupplementQueued] / [SupplementInactive] /
  /// [SupplementRejected] / [SupplementNetworkError] without throwing
  /// for documented error paths — the caller chooses how to surface
  /// each.  ``X-Device-Id`` is always supplied so anonymous identity
  /// scoping matches `client-tool-result` (constraint #117).
  Future<SupplementResult> sendSupplement({
    required String threadId,
    required String text,
    String mode = 'steer',
  }) async {
    if (threadId.isEmpty) {
      return const SupplementNetworkError('Empty threadId');
    }
    String? deviceId;
    try {
      deviceId = await _quota.getDeviceId();
    } catch (_) {
      // Best-effort header.  See client_result_repository.dart.
    }
    final path = AppConstants.chatSupplementPathTemplate.replaceFirst(
      '{thread_id}',
      threadId,
    );
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        path,
        data: {'text': text, 'mode': mode},
        options: Options(
          headers: deviceId == null || deviceId.isEmpty
              ? null
              : {'X-Device-Id': deviceId},
          // Validate ourselves so 422/429 do not throw — we want to
          // map them to typed [SupplementRejected] outcomes below.
          validateStatus: (status) => status != null && status < 500,
        ),
      );
      final data = response.data ?? const <String, dynamic>{};
      final status = response.statusCode ?? 0;
      if (status >= 200 && status < 300) {
        if (data['ok'] == true) {
          return SupplementQueued(
            supplementId: data['supplement_id'] as String? ?? '',
            mode: data['mode'] as String? ?? mode,
            queueSteer: (data['queue_steer'] as num?)?.toInt() ?? 0,
            queueEnqueue: (data['queue_enqueue'] as num?)?.toInt() ?? 0,
          );
        }
        return SupplementInactive(
          reason: data['reason'] as String? ?? 'unknown',
          detail: data['detail'] as String?,
        );
      }
      // 422 / 429 — dig the structured detail body out.
      final detail = data['detail'];
      if (detail is Map<String, dynamic>) {
        return SupplementRejected(
          statusCode: status,
          code: detail['code'] as String? ?? 'unknown',
          message: detail['message'] as String? ?? '',
        );
      }
      return SupplementRejected(
        statusCode: status,
        code: 'invalid_request',
        message: detail?.toString() ?? '',
      );
    } on DioException catch (e) {
      return SupplementNetworkError(e.message ?? 'Network error');
    } catch (e) {
      return SupplementNetworkError(e.toString());
    }
  }
}

final supplementRepositoryProvider = Provider<SupplementRepository>(
  SupplementRepository.new,
);
