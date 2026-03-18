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

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.role,
    required this.content,
    required this.createdAt,
    this.isStreaming = false,
    this.toolCalls = const [],
    this.attachments = const [],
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

  ChatMessage copyWith({
    String? content,
    bool? isStreaming,
    List<ToolCallItem>? toolCalls,
    List<ChatAttachment>? attachments,
  }) {
    return ChatMessage(
      id: id,
      role: role,
      content: content ?? this.content,
      createdAt: createdAt,
      isStreaming: isStreaming ?? this.isStreaming,
      toolCalls: toolCalls ?? this.toolCalls,
      attachments: attachments ?? this.attachments,
    );
  }

  bool get isUser => role == MessageRole.user;
  bool get isAssistant => role == MessageRole.assistant;
}
