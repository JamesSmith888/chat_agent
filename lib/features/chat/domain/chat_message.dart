import 'attachment.dart';

export 'attachment.dart';

enum MessageRole { user, assistant }

/// Execution status of a single plan step.
///
/// `interrupted` is a Flutter-local status used when the mobile app was
/// backgrounded / killed while a plan step was still running. The backend only
/// emits `pending|running|done|failed|evaluating`; the client derives
/// `interrupted` so the UI can stop showing a spinner for a dead stream and
/// offer a resume action.
///
/// `evaluating` is a transient sub-state of `running` emitted by the backend
/// while the LLM-as-judge gates the step result.  Treat it like `running`
/// for completion checks (it is still in-flight); only the UI presents a
/// distinct visual ("评估中…") so users understand the gap between the
/// chat-completion phase and the next-step kickoff.
enum PlanStepStatus { pending, running, evaluating, done, failed, interrupted }

/// A single step in a multi-step execution plan created by the ``create_plan``
/// tool.  Status progresses: pending → running → done | failed.
class PlanStep {
  const PlanStep({
    required this.id,
    required this.title,
    required this.description,
    required this.status,
    this.result,
    this.failureReason,
  });

  final String id;
  final String title;
  final String description;
  final PlanStepStatus status;

  /// Short summary of the step result (first 500 chars of the LLM response).
  /// Populated only when status == done.
  final String? result;

  /// Diagnostic explanation of WHY the step failed.  Server-side `_failure_reason`
  /// promoted to public `failure_reason` by `_dispatch_plan_update` (constraint #83 D).
  /// Populated only when status == failed.
  final String? failureReason;

  factory PlanStep.fromJson(Map<String, dynamic> json) {
    final statusStr = json['status'] as String? ?? 'pending';
    final status = PlanStepStatus.values.firstWhere(
      (s) => s.name == statusStr,
      orElse: () => PlanStepStatus.pending,
    );
    return PlanStep(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      description: json['description'] as String? ?? '',
      status: status,
      result: json['result'] as String?,
      failureReason: json['failure_reason'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'description': description,
    'status': status.name,
    if (result != null) 'result': result,
    if (failureReason != null) 'failure_reason': failureReason,
  };

  PlanStep copyWith({
    String? id,
    String? title,
    String? description,
    PlanStepStatus? status,
    String? result,
    String? failureReason,
  }) {
    return PlanStep(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      status: status ?? this.status,
      result: result ?? this.result,
      failureReason: failureReason ?? this.failureReason,
    );
  }
}

class ToolCallItem {
  const ToolCallItem({
    required this.toolCallId,
    required this.toolName,
    required this.args,
    this.result,
    this.textOffset = 0,
    this.progress = const [],
    this.backupId,
    this.reverted = false,
  });

  final String toolCallId;
  final String toolName;
  final String args;
  final String? result;

  /// Character offset into the assistant message text at the moment this tool
  /// call was dispatched.  Used to render tool-call cards in the correct
  /// position relative to the surrounding text.
  final int textOffset;

  /// Live progress rows emitted from inside a research sub-agent
  /// (constraint #113).  Populated only for tool calls whose [toolName]
  /// is ``"spawn_research_subagent"``; always empty for every other tool.
  /// Intentionally **not** persisted to disk by
  /// `conversation_repository.dart` — when a conversation is reloaded,
  /// the `result` field already carries the sub-agent's final summary,
  /// and live progress is by definition only meaningful while the call
  /// is in flight.
  final List<SubagentProgressItem> progress;

  /// Opaque UUID returned by Flutter's ``editFile()`` backup stack.
  /// Non-null only for ``codebase__edit_file`` calls that successfully
  /// wrote to disk (not dry-run).  The user can invoke ``revertEdit()``
  /// with this ID to restore the file.  Persisted to local conversation
  /// cache so the Revert button survives page rebuilds.
  final String? backupId;

  /// Whether the edit has been reverted by the user.  Once true the
  /// Revert button is disabled / shows "Reverted".
  final bool reverted;

  bool get hasResult => result != null;

  ToolCallItem withResult(String result) {
    return ToolCallItem(
      toolCallId: toolCallId,
      toolName: toolName,
      args: args,
      result: result,
      textOffset: textOffset,
      progress: progress,
      backupId: backupId,
      reverted: reverted,
    );
  }

  ToolCallItem appendArgs(String delta) {
    return ToolCallItem(
      toolCallId: toolCallId,
      toolName: toolName,
      args: args + delta,
      result: result,
      textOffset: textOffset,
      progress: progress,
      backupId: backupId,
      reverted: reverted,
    );
  }

  /// Append one sub-agent progress row, preserving immutability so the
  /// surrounding [ChatMessage] copy semantics (used by the Riverpod
  /// notifier to fan state changes out to listeners) keep working.
  ToolCallItem appendProgress(SubagentProgressItem item) {
    return ToolCallItem(
      toolCallId: toolCallId,
      toolName: toolName,
      args: args,
      result: result,
      textOffset: textOffset,
      progress: [...progress, item],
      backupId: backupId,
      reverted: reverted,
    );
  }

  /// Return a copy with [backupId] set.  Used when the ``file_edit_applied``
  /// SSE event arrives after the tool call was already created.
  ToolCallItem withBackupId(String id) {
    return ToolCallItem(
      toolCallId: toolCallId,
      toolName: toolName,
      args: args,
      result: result,
      textOffset: textOffset,
      progress: progress,
      backupId: id,
      reverted: reverted,
    );
  }

  /// Return a copy marked as reverted.
  ToolCallItem asReverted() {
    return ToolCallItem(
      toolCallId: toolCallId,
      toolName: toolName,
      args: args,
      result: result,
      textOffset: textOffset,
      progress: progress,
      backupId: backupId,
      reverted: true,
    );
  }
}

/// One auto-approval audit record emitted by the Python service before a tool
/// call that would otherwise have required an interrupt.
class AutoApprovalItem {
  const AutoApprovalItem({
    required this.toolName,
    required this.decision,
    required this.source,
    required this.reasoning,
    required this.mode,
    required this.ts,
    this.confidence,
    this.riskLevel,
    this.description,
  });

  final String toolName;
  final String decision;
  final String source;
  final String reasoning;
  final String mode;
  final double? confidence;
  final String? riskLevel;
  final String? description;
  final double ts;

  bool get isApproved => decision == 'APPROVED';

  Map<String, dynamic> toJson() => {
    'tool_name': toolName,
    'decision': decision,
    'source': source,
    'reasoning': reasoning,
    'mode': mode,
    'ts': ts,
    if (confidence != null) 'confidence': confidence,
    if (riskLevel != null) 'risk_level': riskLevel,
    if (description != null) 'description': description,
  };

  factory AutoApprovalItem.fromJson(Map<String, dynamic> json) =>
      AutoApprovalItem(
        toolName: json['tool_name'] as String? ?? '',
        decision: json['decision'] as String? ?? '',
        source: json['source'] as String? ?? '',
        reasoning: json['reasoning'] as String? ?? '',
        mode: json['mode'] as String? ?? '',
        confidence: (json['confidence'] as num?)?.toDouble(),
        riskLevel: json['risk_level'] as String?,
        description: json['description'] as String?,
        ts: (json['ts'] as num?)?.toDouble() ?? 0,
      );
}

/// A single live progress row emitted from inside a research sub-agent.
/// Schema mirrors the server-side ``subagent_progress`` SSE event
/// (see `app/agent/subagent.py::_trace_tool_call` / constraint #113).
class SubagentProgressItem {
  const SubagentProgressItem({
    required this.phase,
    required this.tool,
    required this.preview,
    required this.iter,
    required this.elapsedMs,
    this.ok,
    this.hits,
  });

  /// ``"tool_start"`` or ``"tool_end"``.  The renderer pairs them by
  /// matching [iter] so the UI can show start → end as a single row
  /// with a duration in between.
  final String phase;

  /// Sub-tool name (currently ``"web_search"`` or ``"fetch_url"``).
  final String tool;

  /// Already-truncated server-side display string (≤ 240 chars, with
  /// query strings stripped from URLs to avoid leaking tracking params).
  final String preview;

  /// 1-based round counter inside the sub-agent run.
  final int iter;

  /// Wall-clock ms since the sub-agent started.
  final int elapsedMs;

  /// Only set on ``"tool_end"``.  ``true`` if the tool produced any
  /// usable output, ``false`` if it errored / returned empty.
  final bool? ok;

  /// Only set on ``"tool_end"``.  Search-result count for ``web_search``
  /// or content-byte length for ``fetch_url``.
  final int? hits;
}

/// A single citation source from a web search result.
class CitationItem {
  const CitationItem({
    required this.title,
    required this.url,
    required this.snippet,
    this.thumbnailUrl,
  });

  final String title;
  final String url;
  final String snippet;

  /// Optional thumbnail URL sourced from rich search providers (Brave / Serper).
  /// Null when the search provider does not return thumbnail data.
  final String? thumbnailUrl;

  factory CitationItem.fromJson(Map<String, dynamic> json) => CitationItem(
    title: json['title'] as String? ?? '',
    url: json['url'] as String? ?? '',
    snippet: json['snippet'] as String? ?? '',
    thumbnailUrl: json['thumbnail_url'] as String?,
  );

  Map<String, dynamic> toJson() => {
    'title': title,
    'url': url,
    'snippet': snippet,
    if (thumbnailUrl != null) 'thumbnail_url': thumbnailUrl,
  };
}

/// Token usage statistics for a single assistant response.
class UsageInfo {
  const UsageInfo({
    required this.totalTokens,
    required this.requestTokens,
    required this.responseTokens,
    this.contextWindow,
    this.lastRequestInputTokens,
    this.thinkingTokens,
  });

  final int totalTokens;

  /// Cumulative input tokens across all LLM calls in this turn.
  final int requestTokens;
  final int responseTokens;

  /// Maximum input tokens for the model that produced this response.
  /// Null when the model is not in the known context-window table (e.g. custom/local).
  final int? contextWindow;

  /// Input tokens for the **last** individual LLM call in this turn.
  /// Retained as a diagnostic metric; the ring-chart now uses cumulative
  /// [requestTokens] for consistency with the displayed token counts.
  /// Null when the server does not provide it (older backend).
  final int? lastRequestInputTokens;

  /// Reasoning / thinking tokens consumed by chain-of-thought models
  /// (e.g. MiniMax-M2.7 `<think>` tags, GLM `reasoning_content`).
  ///
  /// This is a **subset** of [responseTokens] — the value is already
  /// counted in [responseTokens] and [totalTokens]; it is surfaced
  /// separately only for diagnostic display.  Null when the model does
  /// not use a reasoning budget or the server backend predates this field.
  final int? thinkingTokens;
}

/// A single step in the server-side preparation workflow (memory retrieval,
/// model call, etc.).  Emitted via ``workflow_step`` SSE events before the
/// model starts generating text, allowing the UI to show a compact progress
/// indicator during the "thinking" phase.
class WorkflowStep {
  const WorkflowStep({
    required this.step,
    required this.status,
    this.durationMs,
    this.cached = false,
    this.items = const [],
  });

  /// Identifier for this workflow stage, e.g. ``memory_retrieval``,
  /// ``model_call``.
  final String step;

  /// ``started`` or ``completed``.
  final String status;

  /// Wall-clock time in milliseconds (populated on ``completed``).
  final int? durationMs;

  /// True when the result came from a local cache hit (e.g. frozen snapshot).
  final bool cached;

  /// Optional structured payload attached to the ``completed`` event of
  /// supporting steps.  Currently populated only by ``memory_retrieval``
  /// and used by the UI to render a tap-to-view sheet listing the
  /// memories actually consulted this turn.  Empty when the server-side
  /// surfacing setting is disabled or the batch was empty.
  final List<RetrievedMemoryItem> items;

  bool get isCompleted => status == 'completed';
  bool get isStarted => status == 'started';

  /// True when this step has structured user-visible details to expand.
  bool get hasDetails => items.isNotEmpty;

  WorkflowStep complete({
    int? durationMs,
    bool? cached,
    List<RetrievedMemoryItem>? items,
  }) => WorkflowStep(
    step: step,
    status: 'completed',
    durationMs: durationMs ?? this.durationMs,
    cached: cached ?? this.cached,
    items: (items != null && items.isNotEmpty) ? items : this.items,
  );

  Map<String, dynamic> toJson() => {
    'step': step,
    'status': status,
    if (durationMs != null) 'durationMs': durationMs,
    if (cached) 'cached': cached,
    if (items.isNotEmpty)
      'items': items.map((i) => i.toJson()).toList(growable: false),
  };

  factory WorkflowStep.fromJson(Map<String, dynamic> json) => WorkflowStep(
    step: json['step'] as String? ?? '',
    status: json['status'] as String? ?? 'completed',
    durationMs: (json['durationMs'] as num?)?.toInt(),
    cached: json['cached'] as bool? ?? false,
    items: ((json['items'] as List<dynamic>?) ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(RetrievedMemoryItem.fromJson)
        .toList(growable: false),
  );
}

/// One memory entry surfaced to the user via the "记忆检索 / Memory retrieval"
/// workflow row.  Populated from the optional ``items`` field on the
/// ``workflow_step`` SSE event emitted by ``memory_retrieval_node``
/// (Python side: ``app.memory.retrieval.summarise_batch_for_ui``).
///
/// All values are pre-sanitised and pre-truncated server-side, so the
/// client may render them as-is.
class RetrievedMemoryItem {
  const RetrievedMemoryItem({
    required this.type,
    required this.memKey,
    required this.valuePreview,
    this.source = '',
  });

  /// Bucket the entry belongs to: ``profile`` / ``behavioral_rule`` /
  /// ``lesson`` / ``skill_suggestion`` / ``summary`` / ``note`` /
  /// ``episodic``.  Used to group rows in the bottom sheet.
  final String type;

  /// Memory key (e.g. ``name``, ``rule_speak_chinese``).  Stable
  /// identifier the user could match against the dedicated Memory page.
  final String memKey;

  /// Already-sanitised, ellipsis-truncated value preview.  Safe to render
  /// verbatim — no extra escaping or truncation needed on the client.
  final String valuePreview;

  /// Run-level retrieval provenance: ``vector`` (embedding upgrade
  /// succeeded), ``keyword`` (keyword fallback), or empty when unknown.
  /// Surfaced as a small chip so the user understands *why* a given
  /// memory was retrieved.
  final String source;

  Map<String, dynamic> toJson() => {
    'type': type,
    'mem_key': memKey,
    'value_preview': valuePreview,
    if (source.isNotEmpty) 'source': source,
  };

  factory RetrievedMemoryItem.fromJson(Map<String, dynamic> json) =>
      RetrievedMemoryItem(
        type: json['type'] as String? ?? '',
        memKey: json['mem_key'] as String? ?? '',
        valuePreview: json['value_preview'] as String? ?? '',
        source: json['source'] as String? ?? '',
      );
}

/// Tracks the execution status of a tool call routed to a remote PC worker.
///
/// Emitted via ``remote_tool_status`` SSE events.  The mobile client renders
/// these as compact progress indicators inside the chat bubble, giving the
/// user visibility into what the remote PC is doing on their behalf.
class RemoteToolStatus {
  const RemoteToolStatus({
    required this.toolCallId,
    required this.toolName,
    required this.status,
    this.ok,
  });

  /// Unique tool call identifier (correlates started → completed).
  final String toolCallId;

  /// Full tool name, e.g. ``desktop__read_file`` or ``lm_abc123_search``.
  final String toolName;

  /// ``started`` or ``completed``.
  final String status;

  /// Populated on ``completed`` — whether the tool succeeded.
  final bool? ok;

  bool get isStarted => status == 'started';
  bool get isCompleted => status == 'completed';

  RemoteToolStatus complete({bool ok = true}) => RemoteToolStatus(
    toolCallId: toolCallId,
    toolName: toolName,
    status: 'completed',
    ok: ok,
  );
}

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.role,
    required this.content,
    required this.createdAt,
    this.isStreaming = false,
    this.toolCalls = const [],
    this.attachments = const [],
    this.usage,
    this.citations = const [],
    this.activatedSkills = const [],
    this.planSteps = const [],
    this.thinkingContent,
    this.relatedImages = const [],
    this.relatedVideos = const [],
    this.generatedImages = const [],
    this.autoApprovals = const [],
    this.workflowSteps = const [],
    this.remoteToolStatuses = const [],
    this.totalDurationMs,
    this.isSupplement = false,
    this.supplementId,
    this.supplementMode,
    this.supplementAcknowledged = false,
    this.supplementAutoSent = false,
  });

  final String id;
  final MessageRole role;
  final String content;
  final DateTime createdAt;
  final bool isStreaming;
  final List<ToolCallItem> toolCalls;

  /// Attachments for user messages. Bytes are only populated in-memory at send
  /// time; when loaded from persisted history, bytes will be null.
  final List<ChatAttachment> attachments;

  /// Token usage for assistant messages. Null for user messages and while streaming.
  final UsageInfo? usage;

  /// Web search citation sources attached to this assistant message.
  final List<CitationItem> citations;

  /// Names of Agent Skills activated during this assistant turn
  /// (progressive disclosure Tier 2).  Used to render compact skill chips
  /// below the AI response bubble, confirming which skill instructions
  /// guided the answer.
  final List<String> activatedSkills;

  /// Multi-step execution plan steps for this assistant message.
  /// Non-empty when the agent created a plan via ``create_plan``.
  /// Each step's status progresses in real-time as plan_update SSE events
  /// arrive: pending → running → done | failed.
  final List<PlanStep> planSteps;

  /// Accumulated reasoning / thinking content emitted by the model before its
  /// final response.  Non-null only for models that support extended thinking
  /// (e.g. minimax-m2.5, Qwen3, DeepSeek-R1 via OpenRouter).
  final String? thinkingContent;

  /// Related images from the automatic supplementary DuckDuckGo image search
  /// triggered after a ``web_search`` tool call.  Rendered as a horizontal
  /// scrollable gallery below the assistant message action bar.
  final List<RelatedImageItem> relatedImages;

  /// Related videos from the automatic supplementary DuckDuckGo video search
  /// triggered after a ``web_search`` tool call.  Rendered as a horizontal
  /// scrollable card row below the image gallery.
  final List<RelatedVideoItem> relatedVideos;

  /// AI-generated images delivered out-of-band via ``generated_image`` SSE
  /// events.  This guarantees the image is rendered in the bubble even when
  /// the LLM paraphrases the ``generate_image`` tool output and drops the
  /// ``![alt](URL)`` markdown line.  The renderer dedups by [GeneratedImageItem.imageUrl]
  /// against any markdown images already present in [content], so a
  /// well-behaved model that DOES inline the markdown still shows exactly
  /// one image (markdown path wins).
  final List<GeneratedImageItem> generatedImages;

  /// Auto-approval / auto-denial audit records for tool calls in this
  /// assistant turn.  These records are delivered before the related tool call,
  /// so they live at message level and are matched to tool cards by tool name
  /// during rendering; unmatched denials are still shown as standalone audit
  /// chips rather than disappearing.
  final List<AutoApprovalItem> autoApprovals;

  /// Server-side preparation workflow steps (memory retrieval, model call).
  /// Populated from ``workflow_step`` SSE events.  Only meaningful while
  /// [isStreaming] is true — once the model starts producing text the widget
  /// fades out automatically.
  final List<WorkflowStep> workflowSteps;

  /// Remote PC tool execution statuses.  Populated from
  /// ``remote_tool_status`` SSE events when desktop/lm_ tools are routed to
  /// a connected PC worker.  Rendered as compact inline progress indicators.
  final List<RemoteToolStatus> remoteToolStatuses;

  /// Client-measured wall-clock time in milliseconds from the start of the
  /// streaming request to stream completion.  Populated once [isStreaming]
  /// transitions to false.  Displayed in the workflow-steps summary row as
  /// the overall "total elapsed" duration.
  final int? totalDurationMs;

  /// True when this user message was authored as an in-flight supplement
  /// (constraint #49) — i.e. typed by the user while the agent was still
  /// streaming a previous turn and POSTed to
  /// ``/api/v1/chat/{thread_id}/supplement`` instead of starting a fresh
  /// turn.  Renders an `↩ 补充` badge under the user bubble.
  final bool isSupplement;

  /// Server-issued supplement id (12-char hex) returned in the 200 OK
  /// response body.  Used to correlate the bubble with the matching
  /// ``supplement_acknowledged`` SSE event.  Null for non-supplement
  /// messages.
  final String? supplementId;

  /// ``"steer"`` (mid-turn injection) or ``"enqueue"`` (auto-followup).
  /// Null for non-supplement messages.
  final String? supplementMode;

  /// True once a matching ``supplement_acknowledged`` SSE event has
  /// arrived and the agent has injected the supplement into its
  /// ``message_history``.  Renders an additional `✓ 已采纳` chip.
  /// Only meaningful when [isSupplement] is true.
  final bool supplementAcknowledged;

  /// True when this user message was *auto-sent* by Flutter in response
  /// to a ``supplement_followup_queued`` SSE event (the user originally
  /// posted the text in `mode='enqueue'` while the previous turn was
  /// still in flight).  Renders an `↩ 自动续发` badge.
  final bool supplementAutoSent;

  ChatMessage copyWith({
    String? content,
    bool? isStreaming,
    List<ToolCallItem>? toolCalls,
    List<ChatAttachment>? attachments,
    UsageInfo? usage,
    List<CitationItem>? citations,
    List<String>? activatedSkills,
    List<PlanStep>? planSteps,
    String? thinkingContent,
    List<RelatedImageItem>? relatedImages,
    List<RelatedVideoItem>? relatedVideos,
    List<GeneratedImageItem>? generatedImages,
    List<AutoApprovalItem>? autoApprovals,
    List<WorkflowStep>? workflowSteps,
    List<RemoteToolStatus>? remoteToolStatuses,
    int? totalDurationMs,
    bool? isSupplement,
    String? supplementId,
    String? supplementMode,
    bool? supplementAcknowledged,
    bool? supplementAutoSent,
  }) {
    return ChatMessage(
      id: id,
      role: role,
      content: content ?? this.content,
      createdAt: createdAt,
      isStreaming: isStreaming ?? this.isStreaming,
      toolCalls: toolCalls ?? this.toolCalls,
      attachments: attachments ?? this.attachments,
      usage: usage ?? this.usage,
      citations: citations ?? this.citations,
      activatedSkills: activatedSkills ?? this.activatedSkills,
      planSteps: planSteps ?? this.planSteps,
      thinkingContent: thinkingContent ?? this.thinkingContent,
      relatedImages: relatedImages ?? this.relatedImages,
      relatedVideos: relatedVideos ?? this.relatedVideos,
      generatedImages: generatedImages ?? this.generatedImages,
      autoApprovals: autoApprovals ?? this.autoApprovals,
      workflowSteps: workflowSteps ?? this.workflowSteps,
      remoteToolStatuses: remoteToolStatuses ?? this.remoteToolStatuses,
      totalDurationMs: totalDurationMs ?? this.totalDurationMs,
      isSupplement: isSupplement ?? this.isSupplement,
      supplementId: supplementId ?? this.supplementId,
      supplementMode: supplementMode ?? this.supplementMode,
      supplementAcknowledged:
          supplementAcknowledged ?? this.supplementAcknowledged,
      supplementAutoSent: supplementAutoSent ?? this.supplementAutoSent,
    );
  }

  bool get isUser => role == MessageRole.user;
  bool get isAssistant => role == MessageRole.assistant;
}

/// A single image result from the supplementary DuckDuckGo image search that
/// is automatically triggered after a ``web_search`` tool call.
class RelatedImageItem {
  const RelatedImageItem({
    required this.title,
    required this.imageUrl,
    required this.thumbnailUrl,
    required this.sourceUrl,
    this.width = 0,
    this.height = 0,
  });

  final String title;

  /// Full-resolution image URL (always HTTPS).
  final String imageUrl;

  /// Thumbnail URL for rendering in the horizontal gallery strip.
  /// May equal [imageUrl] when the provider returns no dedicated thumbnail.
  final String thumbnailUrl;

  /// URL of the source webpage where the image was found.
  final String sourceUrl;

  final int width;
  final int height;

  factory RelatedImageItem.fromJson(Map<String, dynamic> json) =>
      RelatedImageItem(
        title: json['title'] as String? ?? '',
        imageUrl: json['image_url'] as String? ?? '',
        thumbnailUrl: json['thumbnail_url'] as String? ?? '',
        sourceUrl: json['source_url'] as String? ?? '',
        width: (json['width'] as num?)?.toInt() ?? 0,
        height: (json['height'] as num?)?.toInt() ?? 0,
      );

  Map<String, dynamic> toJson() => {
    'title': title,
    'image_url': imageUrl,
    'thumbnail_url': thumbnailUrl,
    'source_url': sourceUrl,
    'width': width,
    'height': height,
  };
}

/// A single video result from the supplementary DuckDuckGo video search that
/// is automatically triggered after a ``web_search`` tool call.
class RelatedVideoItem {
  const RelatedVideoItem({
    required this.title,
    required this.url,
    this.thumbnailUrl = '',
    this.duration = '',
    this.publisher = '',
    this.publishedDate = '',
  });

  final String title;

  /// Video page URL (HTTPS). Tapped to open in the in-app browser.
  final String url;

  /// Thumbnail / poster frame URL. Empty string when unavailable.
  final String thumbnailUrl;

  /// Human-readable duration string (e.g. ``"3:45"``). Empty when unknown.
  final String duration;

  /// Publisher / channel name (e.g. ``"YouTube"``). Empty when unknown.
  final String publisher;

  /// ISO date string or human-readable date. Empty when unknown.
  final String publishedDate;

  factory RelatedVideoItem.fromJson(Map<String, dynamic> json) =>
      RelatedVideoItem(
        title: json['title'] as String? ?? '',
        url: json['url'] as String? ?? '',
        thumbnailUrl: json['thumbnail_url'] as String? ?? '',
        duration: json['duration'] as String? ?? '',
        publisher: json['publisher'] as String? ?? '',
        publishedDate: json['published_date'] as String? ?? '',
      );

  Map<String, dynamic> toJson() => {
    'title': title,
    'url': url,
    'thumbnail_url': thumbnailUrl,
    'duration': duration,
    'publisher': publisher,
    'published_date': publishedDate,
  };
}

/// One AI-generated image associated with an assistant message, delivered
/// out-of-band via the ``generated_image`` SSE event.
///
/// Persisted alongside the message so reloading the conversation shows the
/// same image even when the original LLM response did not embed the
/// ``![alt](URL)`` markdown line.  [imageUrl] may be either ``file:///``
/// (constraint #91 local persistence) or ``https://`` (provider fallback);
/// the renderer chooses the appropriate widget.
class GeneratedImageItem {
  const GeneratedImageItem({
    required this.imageUrl,
    this.prompt = '',
    this.model = '',
    this.aspectRatio = '',
    this.cached = false,
  });

  /// The image URL embedded in the bubble.  ``file:///...`` for local
  /// copies, ``https://...`` for provider fallbacks.
  final String imageUrl;

  /// The user's original generation prompt (may be revised by the
  /// provider).  Used as the alt-text and as the fullscreen-viewer caption.
  final String prompt;

  /// Provider model name (e.g. ``"image-01"``).  Surfaced as a small badge
  /// in the gallery row when non-empty.
  final String model;

  /// Aspect ratio used (``"1:1"``, ``"9:16"`` …).  Lets the renderer reserve
  /// the right placeholder size before the bytes load.
  final String aspectRatio;

  /// True when the server reused a cached entry rather than re-issuing the
  /// upstream provider call (constraint #71 idempotency cache).  UI may
  /// surface a small "cached" badge or ignore it.
  final bool cached;

  factory GeneratedImageItem.fromJson(Map<String, dynamic> json) =>
      GeneratedImageItem(
        imageUrl: json['image_url'] as String? ?? '',
        prompt: json['prompt'] as String? ?? '',
        model: json['model'] as String? ?? '',
        aspectRatio: json['aspect_ratio'] as String? ?? '',
        cached: json['cached'] as bool? ?? false,
      );

  Map<String, dynamic> toJson() => {
    'image_url': imageUrl,
    if (prompt.isNotEmpty) 'prompt': prompt,
    if (model.isNotEmpty) 'model': model,
    if (aspectRatio.isNotEmpty) 'aspect_ratio': aspectRatio,
    if (cached) 'cached': cached,
  };
}
