import 'attachment.dart';

export 'attachment.dart';

enum MessageRole { user, assistant }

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

  ChatMessage copyWith({
    String? content,
    bool? isStreaming,
    List<ToolCallItem>? toolCalls,
    List<ChatAttachment>? attachments,
    UsageInfo? usage,
    List<CitationItem>? citations,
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
    );
  }

  bool get isUser => role == MessageRole.user;
  bool get isAssistant => role == MessageRole.assistant;
}
