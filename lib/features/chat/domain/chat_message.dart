import 'attachment.dart';

export 'attachment.dart';

enum MessageRole { user, assistant }

/// Execution status of a single plan step.
///
/// `interrupted` is a Flutter-local status used when the mobile app was
/// backgrounded / killed while a plan step was still running. The backend only
/// emits `pending|running|done|failed`; the client derives `interrupted` so the
/// UI can stop showing a spinner for a dead stream and offer a resume action.
enum PlanStepStatus { pending, running, done, failed, interrupted }

/// A single step in a multi-step execution plan created by the ``create_plan``
/// tool.  Status progresses: pending → running → done | failed.
class PlanStep {
  const PlanStep({
    required this.id,
    required this.title,
    required this.description,
    required this.status,
    this.result,
  });

  final String id;
  final String title;
  final String description;
  final PlanStepStatus status;

  /// Short summary of the step result (first 500 chars of the LLM response).
  /// Populated only when status == done.
  final String? result;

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
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'description': description,
    'status': status.name,
    if (result != null) 'result': result,
  };

  PlanStep copyWith({
    String? id,
    String? title,
    String? description,
    PlanStepStatus? status,
    String? result,
  }) {
    return PlanStep(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      status: status ?? this.status,
      result: result ?? this.result,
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
  });

  final String toolCallId;
  final String toolName;
  final String args;
  final String? result;

  /// Character offset into the assistant message text at the moment this tool
  /// call was dispatched.  Used to render tool-call cards in the correct
  /// position relative to the surrounding text.
  final int textOffset;

  bool get hasResult => result != null;

  ToolCallItem withResult(String result) {
    return ToolCallItem(
      toolCallId: toolCallId,
      toolName: toolName,
      args: args,
      result: result,
      textOffset: textOffset,
    );
  }

  ToolCallItem appendArgs(String delta) {
    return ToolCallItem(
      toolCallId: toolCallId,
      toolName: toolName,
      args: args + delta,
      result: result,
      textOffset: textOffset,
    );
  }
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
  });

  final int totalTokens;
  final int requestTokens;
  final int responseTokens;

  /// Maximum input tokens for the model that produced this response.
  /// Null when the model is not in the known context-window table (e.g. custom/local).
  final int? contextWindow;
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

  bool get isCompleted => status == 'completed';
  bool get isStarted => status == 'started';

  WorkflowStep complete({int? durationMs, bool? cached}) => WorkflowStep(
        step: step,
        status: 'completed',
        durationMs: durationMs ?? this.durationMs,
        cached: cached ?? this.cached,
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
    this.workflowSteps = const [],
    this.remoteToolStatuses = const [],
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

  /// Server-side preparation workflow steps (memory retrieval, model call).
  /// Populated from ``workflow_step`` SSE events.  Only meaningful while
  /// [isStreaming] is true — once the model starts producing text the widget
  /// fades out automatically.
  final List<WorkflowStep> workflowSteps;

  /// Remote PC tool execution statuses.  Populated from
  /// ``remote_tool_status`` SSE events when desktop/lm_ tools are routed to
  /// a connected PC worker.  Rendered as compact inline progress indicators.
  final List<RemoteToolStatus> remoteToolStatuses;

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
    List<WorkflowStep>? workflowSteps,
    List<RemoteToolStatus>? remoteToolStatuses,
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
      workflowSteps: workflowSteps ?? this.workflowSteps,
      remoteToolStatuses: remoteToolStatuses ?? this.remoteToolStatuses,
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
