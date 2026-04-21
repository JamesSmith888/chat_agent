import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/auth/token_refresh_manager.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/di/dio_client.dart';
import '../domain/chat_message.dart';

/// An individual event emitted from the SSE stream.
sealed class ChatStreamEvent {}

/// Incremental reasoning / thinking content emitted before the model's final
/// response.  Sent by models with extended thinking enabled (minimax, Qwen3,
/// DeepSeek-R1, etc.).  Accumulate deltas to reconstruct the full reasoning.
class ThinkingDeltaEvent extends ChatStreamEvent {
  ThinkingDeltaEvent(this.content);
  final String content;
}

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

/// The model has started generating arguments for a tool call.
/// Emitted when the model begins streaming tool arguments, before the
/// tool actually executes.  The client should show a tool-call card with
/// a spinner and begin accumulating argument deltas.
class ToolCallStartEvent extends ChatStreamEvent {
  ToolCallStartEvent({required this.toolCallId, required this.toolName});
  final String toolCallId;
  final String toolName;
}

/// Incremental tool-call argument text from the model.
/// Append [argsDelta] to the matching [ToolCallStartEvent]'s accumulated args.
class ToolCallDeltaEvent extends ChatStreamEvent {
  ToolCallDeltaEvent({required this.toolCallId, required this.argsDelta});
  final String toolCallId;
  final String argsDelta;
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

/// A non-fatal warning from the server (e.g. attachments stripped for
/// non-vision model). The stream continues after this event.
class WarnEvent extends ChatStreamEvent {
  WarnEvent(this.message);
  final String message;
}

/// Token usage statistics reported at the end of each response.
class UsageEvent extends ChatStreamEvent {
  UsageEvent({
    required this.totalTokens,
    required this.requestTokens,
    required this.responseTokens,
    this.contextWindow,
  });
  final int totalTokens;
  final int requestTokens;
  final int responseTokens;

  /// The model's context window size in tokens. Null for unknown models.
  final int? contextWindow;
}

/// The agent has paused and requires user input before continuing.
///
/// Sent as a final event before [DONE] when the agent calls
/// ``request_authorization`` or ``ask_user``.  The client should:
///   1. Display the appropriate UI (auth dialog or clarification form).
///   2. Submit the user's response via ``ChatRepository.resumeChat()``.
class InterruptEvent extends ChatStreamEvent {
  InterruptEvent({
    required this.interruptType,
    required this.threadId,
    this.toolName,
    this.description,
    this.riskLevel,
    this.form,
  });

  /// ``"tool_authorization"`` or ``"clarification"``
  final String interruptType;

  /// LangGraph thread ID — must be passed back to ``resumeChat()``.
  final String threadId;

  // ── tool_authorization fields ──────────────────────────────────────────
  final String? toolName;
  final String? description;

  /// ``"low"`` | ``"medium"`` | ``"high"``
  final String? riskLevel;

  // ── clarification fields ───────────────────────────────────────────────
  /// Decoded form descriptor from the server.  Shape:
  /// ``{title, description, fields: [{id, type, label, options?, allow_custom?, required?}]}``
  final Map<String, dynamic>? form;

  bool get isToolAuthorization => interruptType == 'tool_authorization';
  bool get isClarification => interruptType == 'clarification';
}

/// Web search citation sources accompanying an assistant message that
/// performed a web search.  Emitted immediately after the tool_result event.
class CitationsEvent extends ChatStreamEvent {
  CitationsEvent({required this.sources});
  final List<CitationItem> sources;
}

/// Supplementary images related to the web search query, sourced from
/// DuckDuckGo image search.  Emitted near the end of the turn, after the
/// LLM has composed its text response.  Used to render a horizontal
/// scrollable image gallery below the assistant message.
class RelatedImagesEvent extends ChatStreamEvent {
  RelatedImagesEvent({required this.images});
  final List<RelatedImageItem> images;
}

/// Supplementary videos related to the web search query, sourced from
/// DuckDuckGo video search.  Emitted near the end of the turn, after the
/// LLM has composed its text response.  Used to render a horizontal
/// scrollable video recommendation row below the assistant message.
class RelatedVideosEvent extends ChatStreamEvent {
  RelatedVideosEvent({required this.videos});
  final List<RelatedVideoItem> videos;
}

/// The agent has activated an Agent Skill (progressive disclosure Tier 2).
/// Emitted in place of the generic [ToolCallEvent]/[ToolResultEvent] pair
/// for ``activate_skill`` calls — the skill name is surfaced to the user as
/// a compact chip below the assistant message bubble.
class SkillActivatedEvent extends ChatStreamEvent {
  SkillActivatedEvent(this.skillName);
  final String skillName;
}

/// The agent has updated its multi-step execution plan.
/// Emitted when the plan is first created, when a step begins executing,
/// when a step completes, or when the plan is revised via ``revise_plan``.
/// The [steps] list is a full replacement snapshot — clients should replace
/// the stored plan rather than merging.
class PlanUpdateEvent extends ChatStreamEvent {
  PlanUpdateEvent({required this.steps});
  final List<PlanStep> steps;
}

/// A server-side preparation step has started or completed.
/// Emitted from ``memory_retrieval_node`` and ``chat_node`` before the model
/// begins generating text.  The client uses these events to render a compact
/// workflow progress indicator during the "thinking" phase.
class WorkflowStepEvent extends ChatStreamEvent {
  WorkflowStepEvent({
    required this.step,
    required this.status,
    this.durationMs,
    this.cached = false,
  });

  /// Step identifier, e.g. ``memory_retrieval``, ``model_call``.
  final String step;

  /// ``started`` or ``completed``.
  final String status;

  /// Wall-clock milliseconds (only on ``completed``).
  final int? durationMs;

  /// True when the result was served from a local cache.
  final bool cached;
}

/// A remote PC worker has started or completed executing a tool call.
///
/// Emitted by the Python server when a ``desktop__*`` or ``lm_*`` tool is
/// routed to a connected PC via the desktop worker channel.  The mobile
/// client uses these events to render compact inline progress indicators
/// inside the chat bubble, giving the user visibility into remote execution.
class RemoteToolStatusEvent extends ChatStreamEvent {
  RemoteToolStatusEvent({
    required this.toolCallId,
    required this.toolName,
    required this.status,
    this.ok,
  });

  /// Correlates ``started`` and ``completed`` events for the same call.
  final String toolCallId;

  /// Full tool name, e.g. ``desktop__read_file`` or ``lm_abc123_search``.
  final String toolName;

  /// ``started`` or ``completed``.
  final String status;

  /// Whether the tool execution succeeded (only on ``completed``).
  final bool? ok;
}

class ChatRepository {
  ChatRepository(Ref ref) : _manager = ref.read(tokenRefreshManagerProvider);

  final TokenRefreshManager _manager;

  /// Sends [prompt] with optional [history] and [attachments] to the Python
  /// agent and returns a stream of [ChatStreamEvent]s.
  ///
  /// [threadId] is the stable conversation identifier (Flutter ``Conversation.id``,
  /// UUID v4 generated client-side). Pass it on every turn so the server can
  /// maintain the LangGraph checkpoint for interrupt/resume support.
  ///
  /// [attachments] is a list of pre-encoded dicts with keys:
  ///   `type`, `data` (base64), `mime_type`, `name` (optional).
  Stream<ChatStreamEvent> streamChat({
    required String prompt,
    required String threadId,
    List<Map<String, String>> history = const [],
    List<Map<String, dynamic>> attachments = const [],
    String? model,
    String? systemPrompt,
    CancelToken? cancelToken,
    String? configId,
    bool accessibilityConnected = false,
    bool desktopConnected = false,
    String? targetDeviceId,
  }) {
    final controller = StreamController<ChatStreamEvent>();

    _startStreaming(
      prompt: prompt,
      threadId: threadId,
      history: history,
      attachments: attachments,
      model: model,
      systemPrompt: systemPrompt,
      controller: controller,
      cancelToken: cancelToken,
      configId: configId,
      accessibilityConnected: accessibilityConnected,
      desktopConnected: desktopConnected,
      targetDeviceId: targetDeviceId,
    );

    return controller.stream;
  }

  /// Resumes a paused LangGraph thread after the user responds to an interrupt.
  ///
  /// [threadId] is the value received in [InterruptEvent.threadId].
  /// [response] is the user's answer:
  ///   - tool_authorization: ``{"approved": true/false}``
  ///   - clarification: ``{"fields": {"field_id": value, ...}}``
  ///                     or ``{"cancelled": true}``
  Stream<ChatStreamEvent> resumeChat({
    required String threadId,
    required Map<String, dynamic> response,
    CancelToken? cancelToken,
  }) {
    final controller = StreamController<ChatStreamEvent>();

    _startResume(
      threadId: threadId,
      response: response,
      controller: controller,
      cancelToken: cancelToken,
    );

    return controller.stream;
  }

  Future<void> _startStreaming({
    required String prompt,
    required String threadId,
    required List<Map<String, String>> history,
    List<Map<String, dynamic>> attachments = const [],
    String? model,
    String? systemPrompt,
    required StreamController<ChatStreamEvent> controller,
    CancelToken? cancelToken,
    bool retried = false,
    String? configId,
    bool accessibilityConnected = false,
    bool desktopConnected = false,
    String? targetDeviceId,
  }) async {
    var shouldCloseOnFinally = true;
    debugPrint(
      '[ChatRepository] _startStreaming called, prompt_len=${prompt.length}',
    );

    final token = await _manager.getAccessToken();
    final isAnonymous = token == null;

    if (isAnonymous) {
      debugPrint('[ChatRepository] No access token, sending as anonymous');
    } else {
      debugPrint('[ChatRepository] Token found (len=${token.length})');
    }

    final targetUrl =
        '${AppConstants.effectiveAgentBaseUrl}/api/v1/chat/stream';
    debugPrint('[ChatRepository] POST $targetUrl (anonymous=$isAnonymous)');

    final headers = <String, dynamic>{
      'Content-Type': 'application/json',
      'Accept': 'text/event-stream',
    };
    if (!isAnonymous) {
      headers['Authorization'] = 'Bearer $token';
    }

    final dio = Dio(
      BaseOptions(
        baseUrl: AppConstants.effectiveAgentBaseUrl,
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(minutes: 5),
        headers: headers,
        responseType: ResponseType.stream,
      ),
    );

    try {
      final response = await dio.post<ResponseBody>(
        '/api/v1/chat/stream',
        data: {
          'prompt': prompt,
          'thread_id': threadId,
          'history': history,
          if (attachments.isNotEmpty) 'attachments': attachments,
          if (model != null && model.isNotEmpty) 'model': model,
          if (systemPrompt != null && systemPrompt.isNotEmpty)
            'system_prompt': systemPrompt,
          if (configId != null && configId.isNotEmpty) 'config_id': configId,
          'accessibility_connected': accessibilityConnected,
          'desktop_connected': desktopConnected,
          if (targetDeviceId != null && targetDeviceId.isNotEmpty)
            'target_device_id': targetDeviceId,
        },
        cancelToken: cancelToken,
      );
      debugPrint('[ChatRepository] Response status=${response.statusCode}');

      final responseBody = response.data;
      if (responseBody == null) {
        throw DioException(
          requestOptions: response.requestOptions,
          response: response,
          message: 'Server returned empty response body (expected SSE stream)',
        );
      }
      final stream = responseBody.stream;
      final buffer = StringBuffer();
      var eventCount = 0;

      await for (final strChunk in stream.cast<List<int>>().transform(utf8.decoder)) {
        buffer.write(strChunk);

        // Guard against runaway SSE payloads (e.g. a bug causing the server to
        // stream a response without any \n\n delimiters).  1 MB is far larger
        // than any legitimate SSE event; exceeding it means the connection is
        // broken or malicious.  This mirrors the same guard in DesktopWorkerService.
        if (buffer.length > 1_000_000) {
          controller.addError(StateError('SSE buffer overflow'));
          await controller.close();
          return;
        }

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
            debugPrint(
              '[ChatRepository] Stream DONE, total events=$eventCount',
            );
            await controller.close();
            return;
          }

          try {
            final json = jsonDecode(data) as Map<String, dynamic>;
            final eventType = json['type'] as String?;

            if (eventType == 'thinking_delta') {
              final content = json['content'] as String? ?? '';
              if (content.isNotEmpty) controller.add(ThinkingDeltaEvent(content));
            } else if (eventType == 'text') {
              final content = json['content'] as String? ?? '';
              if (content.isNotEmpty) {
                eventCount++;
                controller.add(TextDeltaEvent(content));
              }
            } else if (eventType == 'tool_call_start') {
              eventCount++;
              controller.add(
                ToolCallStartEvent(
                  toolCallId: json['tool_call_id'] as String? ?? '',
                  toolName: json['tool_name'] as String? ?? '',
                ),
              );
            } else if (eventType == 'tool_call_delta') {
              final delta = json['args_delta'] as String? ?? '';
              if (delta.isNotEmpty) {
                controller.add(
                  ToolCallDeltaEvent(
                    toolCallId: json['tool_call_id'] as String? ?? '',
                    argsDelta: delta,
                  ),
                );
              }
            } else if (eventType == 'tool_call') {
              eventCount++;
              controller.add(
                ToolCallEvent(
                  toolCallId: json['tool_call_id'] as String? ?? '',
                  toolName: json['tool_name'] as String? ?? '',
                  args: json['args'] as String? ?? '',
                ),
              );
            } else if (eventType == 'tool_result') {
              eventCount++;
              controller.add(
                ToolResultEvent(
                  toolCallId: json['tool_call_id'] as String? ?? '',
                  result: json['result'] as String? ?? '',
                ),
              );
            } else if (eventType == 'citations') {
              eventCount++;
              final sourcesJson = json['sources'] as List<dynamic>? ?? const [];
              controller.add(
                CitationsEvent(
                  sources: sourcesJson
                      .whereType<Map<String, dynamic>>()
                      .map(CitationItem.fromJson)
                      .toList(),
                ),
              );
            } else if (eventType == 'related_images') {
              eventCount++;
              final imagesJson = json['images'] as List<dynamic>? ?? const [];
              controller.add(
                RelatedImagesEvent(
                  images: imagesJson
                      .whereType<Map<String, dynamic>>()
                      .map(RelatedImageItem.fromJson)
                      .toList(),
                ),
              );
            } else if (eventType == 'related_videos') {
              eventCount++;
              final videosJson = json['videos'] as List<dynamic>? ?? const [];
              controller.add(
                RelatedVideosEvent(
                  videos: videosJson
                      .whereType<Map<String, dynamic>>()
                      .map(RelatedVideoItem.fromJson)
                      .toList(),
                ),
              );
            } else if (eventType == 'error') {
              final message = json['message'] as String? ?? 'Unknown error';
              debugPrint('[ChatRepository] SSE error: $message');
              controller.add(ErrorEvent(message));
              // Do NOT return here: drain remaining buffered chunks so we process
              // any usage / tool_summary event that the server may have already
              // written before the error event.  The stream will close naturally
              // after we encounter [DONE] or exhaust the connection.
            } else if (eventType == 'usage') {
              controller.add(
                UsageEvent(
                  totalTokens: (json['total_tokens'] as num?)?.toInt() ?? 0,
                  requestTokens: (json['request_tokens'] as num?)?.toInt() ?? 0,
                  responseTokens:
                      (json['response_tokens'] as num?)?.toInt() ?? 0,
                  contextWindow: (json['context_window'] as num?)?.toInt(),
                ),
              );
            } else if (eventType == 'warning') {
              final message = json['message'] as String? ?? '';
              debugPrint('[ChatRepository] SSE warning: $message');
              controller.add(WarnEvent(message));
            } else if (eventType == 'skill_activated') {
              final skillName = json['skill_name'] as String? ?? '';
              if (skillName.isNotEmpty) {
                eventCount++;
                controller.add(SkillActivatedEvent(skillName));
              }
            } else if (eventType == 'plan_update') {
              final stepsJson = json['steps'] as List<dynamic>? ?? const [];
              controller.add(
                PlanUpdateEvent(
                  steps: stepsJson
                      .whereType<Map<String, dynamic>>()
                      .map(PlanStep.fromJson)
                      .toList(),
                ),
              );
            } else if (eventType == 'workflow_step') {
              controller.add(
                WorkflowStepEvent(
                  step: json['step'] as String? ?? '',
                  status: json['status'] as String? ?? 'started',
                  durationMs: json['duration_ms'] as int?,
                  cached: json['cached'] as bool? ?? false,
                ),
              );
            } else if (eventType == 'remote_tool_status') {
              controller.add(
                RemoteToolStatusEvent(
                  toolCallId: json['tool_call_id'] as String? ?? '',
                  toolName: json['tool_name'] as String? ?? '',
                  status: json['status'] as String? ?? 'started',
                  ok: json['ok'] as bool?,
                ),
              );
            } else if (eventType == 'interrupt') {
              // Graph paused — agent needs user input before continuing.
              final interruptType = json['interrupt_type'] as String? ?? '';
              final tid = json['thread_id'] as String? ?? '';
              debugPrint(
                '[ChatRepository] SSE interrupt: type=$interruptType thread=$tid',
              );
              controller.add(
                InterruptEvent(
                  interruptType: interruptType,
                  threadId: tid,
                  toolName: json['tool_name'] as String?,
                  description: json['description'] as String?,
                  riskLevel: json['risk_level'] as String?,
                  form: json['form'] as Map<String, dynamic>?,
                ),
              );
            } else if (json.containsKey('error')) {
              // Legacy error format
              final message = json['error'] as String? ?? 'Unknown error';
              debugPrint('[ChatRepository] SSE legacy error: $message');
              controller.addError(message);
              await controller.close();
              return;
            }
          } catch (e) {
            debugPrint('[ChatRepository] Malformed SSE event skipped: $e');
          }
        }
      }
      debugPrint('[ChatRepository] Stream ended without [DONE]');
    } on DioException catch (e) {
      debugPrint(
        '[ChatRepository] DioException type=${e.type} status=${e.response?.statusCode} message=${e.message}',
      );
      debugPrint(
        '[ChatRepository] DioException response body=${e.response?.data}',
      );
      // CancelToken cancellation (user abort or app backgrounded) — do NOT
      // propagate an error into the stream controller. The notifier layer
      // will save partial content and clean up state.
      if (CancelToken.isCancel(e)) {
        debugPrint(
          '[ChatRepository] Request cancelled — suppressing error propagation',
        );
        return;
      }
      if (e.response?.statusCode == 401 && !retried) {
        // Guard: if the original CancelToken was cancelled while we were
        // handling the 401, do NOT retry — the caller has already abandoned
        // this stream and a recursive call would produce an orphan request.
        if (cancelToken?.isCancelled ?? false) {
          debugPrint(
            '[ChatRepository] 401 retry skipped — CancelToken already cancelled',
          );
          return;
        }
        debugPrint(
          '[ChatRepository] 401 received, attempting token refresh...',
        );
        final newToken = await _manager.refreshToken();
        if (newToken != null) {
          debugPrint(
            '[ChatRepository] Token refreshed, retrying SSE request...',
          );
          shouldCloseOnFinally = false;
          await _startStreaming(
            prompt: prompt,
            threadId: threadId,
            history: history,
            attachments: attachments,
            model: model,
            systemPrompt: systemPrompt,
            controller: controller,
            retried: true,
            configId: configId,
            accessibilityConnected: accessibilityConnected,
            desktopConnected: desktopConnected,
            targetDeviceId: targetDeviceId,
          );
          return;
        }
        debugPrint(
          '[ChatRepository] Token refresh failed — user must re-login',
        );
        controller.addError('Session expired. Please log in again.');
      } else if (e.response?.statusCode == 429) {
        controller.add(ErrorEvent('服务繁忙，请稍后重试'));
      } else {
        controller.addError(e.message ?? 'Network error');
      }
    } catch (e, st) {
      debugPrint('[ChatRepository] Unexpected error: $e\n$st');
      controller.addError(e.toString());
    } finally {
      // Always close the Dio instance to release the underlying HttpClient,
      // connection pool, and TLS session state.  Without this, each SSE call
      // leaks file descriptors and socket memory.
      // Wrapped in try-catch: Dio.close() can throw on a corrupted connection
      // state; an exception here must not prevent controller.close() below.
      try {
        dio.close(force: true);
      } catch (_) {}
      if (shouldCloseOnFinally && !controller.isClosed) {
        await controller.close();
      }
    }
  }

  /// Sends a resume request to the Python agent and emits SSE events into
  /// [controller].  Used by [resumeChat] after the user responds to an interrupt.
  Future<void> _startResume({
    required String threadId,
    required Map<String, dynamic> response,
    required StreamController<ChatStreamEvent> controller,
    CancelToken? cancelToken,
    bool retried = false,
  }) async {
    debugPrint('[ChatRepository] _startResume called, threadId=$threadId');
    var shouldCloseOnFinally = true;

    final token = await _manager.getAccessToken();
    if (token == null) {
      controller.add(ErrorEvent('Authentication required to resume'));
      await controller.close();
      return;
    }

    final dio = Dio(
      BaseOptions(
        baseUrl: AppConstants.effectiveAgentBaseUrl,
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(minutes: 5),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'text/event-stream',
          'Authorization': 'Bearer $token',
        },
        responseType: ResponseType.stream,
      ),
    );

    try {
      final resp = await dio.post<ResponseBody>(
        AppConstants.chatResumePath,
        data: {'thread_id': threadId, 'response': response},
        cancelToken: cancelToken,
      );

      final resumeBody = resp.data;
      if (resumeBody == null) {
        throw DioException(
          requestOptions: resp.requestOptions,
          response: resp,
          message: 'Server returned empty response body (expected SSE stream)',
        );
      }
      final stream = resumeBody.stream;
      final buffer = StringBuffer();

      await for (final strChunk in stream.cast<List<int>>().transform(utf8.decoder)) {
        buffer.write(strChunk);

        // Same overflow guard as _startStreaming — prevents OOM on broken streams.
        if (buffer.length > 1_000_000) {
          controller.addError(StateError('SSE buffer overflow'));
          await controller.close();
          return;
        }

        final raw = buffer.toString();
        final events = raw.split('\n\n');
        buffer
          ..clear()
          ..write(events.last);

        for (final event in events.take(events.length - 1)) {
          final line = event.trim();
          if (!line.startsWith('data:')) continue;
          final data = line.substring(5).trim();

          if (data == '[DONE]') {
            await controller.close();
            return;
          }

          try {
            final json = jsonDecode(data) as Map<String, dynamic>;
            final eventType = json['type'] as String?;

            if (eventType == 'thinking_delta') {
              final content = json['content'] as String? ?? '';
              if (content.isNotEmpty) controller.add(ThinkingDeltaEvent(content));
            } else if (eventType == 'text') {
              final content = json['content'] as String? ?? '';
              if (content.isNotEmpty) controller.add(TextDeltaEvent(content));
            } else if (eventType == 'tool_call_start') {
              controller.add(
                ToolCallStartEvent(
                  toolCallId: json['tool_call_id'] as String? ?? '',
                  toolName: json['tool_name'] as String? ?? '',
                ),
              );
            } else if (eventType == 'tool_call_delta') {
              final delta = json['args_delta'] as String? ?? '';
              if (delta.isNotEmpty) {
                controller.add(
                  ToolCallDeltaEvent(
                    toolCallId: json['tool_call_id'] as String? ?? '',
                    argsDelta: delta,
                  ),
                );
              }
            } else if (eventType == 'tool_call') {
              controller.add(
                ToolCallEvent(
                  toolCallId: json['tool_call_id'] as String? ?? '',
                  toolName: json['tool_name'] as String? ?? '',
                  args: json['args'] as String? ?? '',
                ),
              );
            } else if (eventType == 'tool_result') {
              controller.add(
                ToolResultEvent(
                  toolCallId: json['tool_call_id'] as String? ?? '',
                  result: json['result'] as String? ?? '',
                ),
              );
            } else if (eventType == 'citations') {
              final sourcesJson = json['sources'] as List<dynamic>? ?? const [];
              controller.add(
                CitationsEvent(
                  sources: sourcesJson
                      .whereType<Map<String, dynamic>>()
                      .map(CitationItem.fromJson)
                      .toList(),
                ),
              );
            } else if (eventType == 'related_images') {
              final imagesJson = json['images'] as List<dynamic>? ?? const [];
              controller.add(
                RelatedImagesEvent(
                  images: imagesJson
                      .whereType<Map<String, dynamic>>()
                      .map(RelatedImageItem.fromJson)
                      .toList(),
                ),
              );
            } else if (eventType == 'related_videos') {
              final videosJson = json['videos'] as List<dynamic>? ?? const [];
              controller.add(
                RelatedVideosEvent(
                  videos: videosJson
                      .whereType<Map<String, dynamic>>()
                      .map(RelatedVideoItem.fromJson)
                      .toList(),
                ),
              );
            } else if (eventType == 'usage') {
              controller.add(
                UsageEvent(
                  totalTokens: (json['total_tokens'] as num?)?.toInt() ?? 0,
                  requestTokens: (json['request_tokens'] as num?)?.toInt() ?? 0,
                  responseTokens:
                      (json['response_tokens'] as num?)?.toInt() ?? 0,
                  contextWindow: (json['context_window'] as num?)?.toInt(),
                ),
              );
            } else if (eventType == 'warning') {
              controller.add(WarnEvent(json['message'] as String? ?? ''));
            } else if (eventType == 'skill_activated') {
              final skillName = json['skill_name'] as String? ?? '';
              if (skillName.isNotEmpty) {
                controller.add(SkillActivatedEvent(skillName));
              }
            } else if (eventType == 'plan_update') {
              final stepsJson = json['steps'] as List<dynamic>? ?? const [];
              controller.add(
                PlanUpdateEvent(
                  steps: stepsJson
                      .whereType<Map<String, dynamic>>()
                      .map(PlanStep.fromJson)
                      .toList(),
                ),
              );
            } else if (eventType == 'workflow_step') {
              controller.add(
                WorkflowStepEvent(
                  step: json['step'] as String? ?? '',
                  status: json['status'] as String? ?? 'started',
                  durationMs: json['duration_ms'] as int?,
                  cached: json['cached'] as bool? ?? false,
                ),
              );
            } else if (eventType == 'remote_tool_status') {
              controller.add(
                RemoteToolStatusEvent(
                  toolCallId: json['tool_call_id'] as String? ?? '',
                  toolName: json['tool_name'] as String? ?? '',
                  status: json['status'] as String? ?? 'started',
                  ok: json['ok'] as bool?,
                ),
              );
            } else if (eventType == 'interrupt') {
              controller.add(
                InterruptEvent(
                  interruptType: json['interrupt_type'] as String? ?? '',
                  threadId: json['thread_id'] as String? ?? threadId,
                  toolName: json['tool_name'] as String?,
                  description: json['description'] as String?,
                  riskLevel: json['risk_level'] as String?,
                  form: json['form'] as Map<String, dynamic>?,
                ),
              );
            } else if (eventType == 'error') {
              controller.add(
                ErrorEvent(json['message'] as String? ?? 'Unknown error'),
              );
              await controller.close();
              return;
            }
          } catch (e) {
            debugPrint('[ChatRepository] Malformed SSE event skipped: $e');
          }
        }
      }
    } on DioException catch (e) {
      if (e.response?.statusCode == 401 && !retried) {
        debugPrint('[ChatRepository] resume 401 — refreshing token...');
        final newToken = await _manager.refreshToken();
        if (newToken != null) {
          debugPrint('[ChatRepository] Token refreshed, retrying resume...');
          shouldCloseOnFinally = false;
          await _startResume(
            threadId: threadId,
            response: response,
            controller: controller,
            cancelToken: cancelToken,
            retried: true,
          );
          return;
        }
        debugPrint('[ChatRepository] Token refresh failed on resume');
        controller.addError('Session expired. Please log in again.');
      } else if (e.response?.statusCode == 404) {
        controller.add(ErrorEvent('中断会话已过期，请重新发送消息'));
      } else if (!CancelToken.isCancel(e)) {
        controller.addError(e.message ?? 'Network error');
      }
    } catch (e, st) {
      debugPrint('[ChatRepository] resume error: $e\n$st');
      controller.addError(e.toString());
    } finally {
      // Always close the Dio instance to release socket resources.
      // Wrapped in try-catch: Dio.close() can throw on corrupted connection
      // states; the exception must not prevent controller.close() below.
      try {
        dio.close(force: true);
      } catch (_) {}
      if (shouldCloseOnFinally && !controller.isClosed) await controller.close();
    }
  }
}

final chatRepositoryProvider = Provider<ChatRepository>((ref) {
  return ChatRepository(ref);
});
