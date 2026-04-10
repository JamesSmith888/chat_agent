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
  });

  final String title;
  final String url;
  final String snippet;

  factory CitationItem.fromJson(Map<String, dynamic> json) => CitationItem(
    title: json['title'] as String? ?? '',
    url: json['url'] as String? ?? '',
    snippet: json['snippet'] as String? ?? '',
  );

  Map<String, dynamic> toJson() => {
    'title': title,
    'url': url,
    'snippet': snippet,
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
    );
  }

  bool get isUser => role == MessageRole.user;
  bool get isAssistant => role == MessageRole.assistant;
}
