enum MessageRole { user, assistant }

class ToolCallItem {
  const ToolCallItem({
    required this.toolCallId,
    required this.toolName,
    required this.args,
    this.result,
  });

  final String toolCallId;
  final String toolName;
  final String args;
  final String? result;

  bool get hasResult => result != null;

  ToolCallItem withResult(String result) {
    return ToolCallItem(
      toolCallId: toolCallId,
      toolName: toolName,
      args: args,
      result: result,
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
  });

  final String id;
  final MessageRole role;
  final String content;
  final DateTime createdAt;
  final bool isStreaming;
  final List<ToolCallItem> toolCalls;

  ChatMessage copyWith({
    String? content,
    bool? isStreaming,
    List<ToolCallItem>? toolCalls,
  }) {
    return ChatMessage(
      id: id,
      role: role,
      content: content ?? this.content,
      createdAt: createdAt,
      isStreaming: isStreaming ?? this.isStreaming,
      toolCalls: toolCalls ?? this.toolCalls,
    );
  }

  bool get isUser => role == MessageRole.user;
  bool get isAssistant => role == MessageRole.assistant;
}
