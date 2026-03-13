import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/di/dio_client.dart';
import '../data/chat_repository.dart';
import '../data/conversation_repository.dart';
import '../data/quota_repository.dart';
import '../domain/chat_message.dart';

class ChatState {
  const ChatState({
    this.conversations = const [],
    this.activeConversationId,
    this.messages = const [],
    this.isSending = false,
    this.anonymousMessageCount = 0,
    this.error,
  });

  /// All persisted conversations (sorted newest first).
  final List<Conversation> conversations;

  /// ID of the currently active conversation (null = not yet saved).
  final String? activeConversationId;

  final List<ChatMessage> messages;
  final bool isSending;

  /// Number of messages sent without a logged-in account.
  final int anonymousMessageCount;
  final String? error;

  bool get isAnonymousLimitReached =>
      anonymousMessageCount >= AppConstants.anonymousMessageLimit;

  int get anonymousRemaining =>
      (AppConstants.anonymousMessageLimit - anonymousMessageCount)
          .clamp(0, AppConstants.anonymousMessageLimit);

  ChatState copyWith({
    List<Conversation>? conversations,
    String? activeConversationId,
    bool clearActiveConversationId = false,
    List<ChatMessage>? messages,
    bool? isSending,
    int? anonymousMessageCount,
    String? error,
  }) {
    return ChatState(
      conversations: conversations ?? this.conversations,
      activeConversationId: clearActiveConversationId
          ? null
          : activeConversationId ?? this.activeConversationId,
      messages: messages ?? this.messages,
      isSending: isSending ?? this.isSending,
      anonymousMessageCount:
          anonymousMessageCount ?? this.anonymousMessageCount,
      error: error,
    );
  }
}

class ChatNotifier extends Notifier<ChatState> {
  CancelToken? _cancelToken;

  @override
  ChatState build() {
    // Load persisted conversations on startup
    final conversations = ref.read(conversationRepositoryProvider).loadAll();
    // Load anonymous quota from server asynchronously
    _loadAnonymousCount();
    return ChatState(conversations: conversations);
  }

  ChatRepository get _repo => ref.read(chatRepositoryProvider);
  ConversationRepository get _convRepo =>
      ref.read(conversationRepositoryProvider);
  QuotaRepository get _quotaRepo => ref.read(quotaRepositoryProvider);

  Future<void> _loadAnonymousCount() async {
    final isLoggedIn = await _isLoggedIn();
    if (!isLoggedIn) {
      final count = await _quotaRepo.fetchAnonymousCount();
      state = state.copyWith(anonymousMessageCount: count);
    }
  }

  // ---------------------------------------------------------------------------
  // Send message
  // ---------------------------------------------------------------------------

  Future<void> sendMessage(String text) {
    return _submitUserTurn(prompt: text);
  }

  Future<void> editUserMessageAndResend({
    required String messageId,
    required String text,
  }) async {
    if (state.isSending) return;

    final messageIndex = state.messages.indexWhere(
      (message) => message.id == messageId && message.isUser,
    );
    if (messageIndex == -1) return;

    final originalMessage = state.messages[messageIndex];
    final baseMessages = List<ChatMessage>.from(
      state.messages.take(messageIndex),
    );

    await _submitUserTurn(
      prompt: text,
      baseMessages: baseMessages,
      messageId: originalMessage.id,
      createdAt: originalMessage.createdAt,
    );
  }

  Future<void> regenerateAssistantResponse(String assistantMessageId) async {
    if (state.isSending) return;

    final assistantIndex = state.messages.indexWhere(
      (message) => message.id == assistantMessageId && message.isAssistant,
    );
    if (assistantIndex <= 0) return;

    final userIndex = _findPromptIndexForAssistant(assistantIndex);
    if (userIndex == -1) return;

    final promptMessage = state.messages[userIndex];
    final baseMessages = List<ChatMessage>.from(state.messages.take(userIndex));

    await _submitUserTurn(
      prompt: promptMessage.content,
      baseMessages: baseMessages,
      messageId: promptMessage.id,
      createdAt: promptMessage.createdAt,
    );
  }

  Future<void> _submitUserTurn({
    required String prompt,
    List<ChatMessage>? baseMessages,
    String? messageId,
    DateTime? createdAt,
  }) async {
    final trimmedPrompt = prompt.trim();
    if (trimmedPrompt.isEmpty || state.isSending) return;
    debugPrint(
      '[ChatNotifier] submitUserTurn called, text_len=${trimmedPrompt.length}',
    );

    final isLoggedIn = await _isLoggedIn();
    debugPrint(
      '[ChatNotifier] isLoggedIn=$isLoggedIn, anonymousCount=${state.anonymousMessageCount}',
    );

    if (!isLoggedIn && state.isAnonymousLimitReached) {
      debugPrint('[ChatNotifier] Anonymous limit reached');
      state = state.copyWith(error: 'anonymous_limit_reached');
      return;
    }

    final previousAnonymousCount = state.anonymousMessageCount;
    final now = DateTime.now();
    final userMessage = ChatMessage(
      id: messageId ?? now.microsecondsSinceEpoch.toString(),
      role: MessageRole.user,
      content: trimmedPrompt,
      createdAt: createdAt ?? now,
    );

    final assistantId = '${userMessage.id}_response';
    final assistantPlaceholder = ChatMessage(
      id: assistantId,
      role: MessageRole.assistant,
      content: '',
      createdAt: now,
      isStreaming: true,
    );

    final nextMessages = [
      ...(baseMessages ?? state.messages),
      userMessage,
      assistantPlaceholder,
    ];

    // Optimistically update local count, then sync from server
    int newCount = state.anonymousMessageCount + (isLoggedIn ? 0 : 1);
    state = state.copyWith(
      messages: nextMessages,
      isSending: true,
      anonymousMessageCount: newCount,
      error: null,
    );

    // Persist the count server-side for anonymous users
    if (!isLoggedIn) {
      final serverCount = await _quotaRepo.incrementAnonymousCount(
        currentCount: previousAnonymousCount,
      );
      state = state.copyWith(anonymousMessageCount: serverCount);
    }

    final history = _buildHistory(nextMessages);
    await _streamResponse(
      prompt: trimmedPrompt,
      history: history,
      messageId: assistantId,
    );
  }

  // ---------------------------------------------------------------------------
  // Conversation management
  // ---------------------------------------------------------------------------

  /// Cancels the current AI generation request if one is active.
  void cancelGeneration() {
    if (state.isSending && _cancelToken != null) {
      _cancelToken?.cancel('User aborted');
      _cancelToken = null;
      state = state.copyWith(isSending: false);
      _persistCurrentConversation();
    }
  }

  /// Start a blank new conversation (clears the current view).
  void newConversation() {
    state = state.copyWith(
      messages: [],
      clearActiveConversationId: true,
      error: null,
    );
  }

  /// Load a historical conversation into the active view.
  void loadConversation(Conversation conversation) {
    state = state.copyWith(
      messages: List.of(conversation.messages),
      activeConversationId: conversation.id,
      error: null,
    );
  }

  /// Delete a persisted conversation.
  Future<void> deleteConversation(String conversationId) async {
    await _convRepo.delete(conversationId);
    final updated = _convRepo.loadAll();
    final isActive = state.activeConversationId == conversationId;
    state = state.copyWith(
      conversations: updated,
      messages: isActive ? [] : null,
      clearActiveConversationId: isActive,
    );
  }

  // ---------------------------------------------------------------------------
  // Helpers
  // ---------------------------------------------------------------------------

  int _findPromptIndexForAssistant(int assistantIndex) {
    for (var index = assistantIndex - 1; index >= 0; index--) {
      if (state.messages[index].isUser) {
        return index;
      }
    }
    return -1;
  }

  Future<bool> _isLoggedIn() async {
    final storage = ref.read(secureStorageProvider);
    final token = await storage.read(key: AppConstants.accessTokenKey);
    return token != null && token.isNotEmpty;
  }

  Future<void> _streamResponse({
    required String prompt,
    required List<Map<String, String>> history,
    required String messageId,
  }) async {
    String accumulated = '';
    _cancelToken = CancelToken();

    final throttleWatch = Stopwatch()..start();
    int lastUpdate = 0;

    try {
      final stream = _repo.streamChat(
        prompt: prompt,
        history: history,
        cancelToken: _cancelToken,
      );
      await for (final event in stream) {
        switch (event) {
          case TextDeltaEvent(:final content):
            accumulated += content;
            // Throttle state updates to ~30fps (32ms) to optimize massive markdown re-rendering
            if (throttleWatch.elapsedMilliseconds - lastUpdate > 32) {
              _updateAssistantMessage(messageId, accumulated, isStreaming: true);
              lastUpdate = throttleWatch.elapsedMilliseconds;
            }

          case ToolCallEvent(:final toolCallId, :final toolName, :final args):
            _addToolCall(messageId, ToolCallItem(
              toolCallId: toolCallId,
              toolName: toolName,
              args: args,
            ));

          case ToolResultEvent(:final toolCallId, :final result):
            _updateToolCallResult(messageId, toolCallId, result);

          case ErrorEvent(:final message):
            debugPrint('[ChatNotifier] SSE error event: $message');
            _updateAssistantMessage(messageId, accumulated, isStreaming: false);
            state = state.copyWith(error: message);
            return;
        }
      }
      debugPrint('[ChatNotifier] Stream completed, len=${accumulated.length}');
      _updateAssistantMessage(messageId, accumulated, isStreaming: false);
      await _persistCurrentConversation();
    } on DioException catch (e) {
      if (CancelToken.isCancel(e)) {
        debugPrint('[ChatNotifier] Request was cancelled by user');
      } else {
        debugPrint('[ChatNotifier] Stream error: $e');
        state = state.copyWith(error: e.message ?? 'Network error');
      }
      _updateAssistantMessage(messageId, accumulated, isStreaming: false);
      await _persistCurrentConversation();
    } catch (e) {
      debugPrint('[ChatNotifier] Stream error: $e');
      _updateAssistantMessage(messageId, accumulated, isStreaming: false);
      state = state.copyWith(error: e.toString());
      await _persistCurrentConversation();
    } finally {
      _cancelToken = null;
      state = state.copyWith(isSending: false);
    }
  }

  /// Save current messages to local storage.
  Future<void> _persistCurrentConversation() async {
    final messages =
        state.messages.where((m) => !m.isStreaming).toList();
    if (messages.isEmpty) return;

    final firstUserMsg = messages.firstWhere(
      (m) => m.isUser,
      orElse: () => messages.first,
    );
    final title = firstUserMsg.content.length > 40
        ? '${firstUserMsg.content.substring(0, 40)}…'
        : firstUserMsg.content;

    final id = state.activeConversationId ??
        DateTime.now().microsecondsSinceEpoch.toString();

    final conversation = Conversation(
      id: id,
      title: title,
      messages: messages,
      createdAt: messages.first.createdAt,
      updatedAt: DateTime.now(),
    );

    await _convRepo.save(conversation);
    final updated = _convRepo.loadAll();
    state = state.copyWith(
      conversations: updated,
      activeConversationId: id,
    );
  }

  List<Map<String, String>> _buildHistory(List<ChatMessage> messages) {
    final priorMessages =
        messages.length > 2 ? messages.sublist(0, messages.length - 2) : <ChatMessage>[];
    return priorMessages.map((m) => {
          'role': m.isUser ? 'user' : 'assistant',
          'content': m.content,
        }).toList();
  }

  void _updateAssistantMessage(
    String messageId,
    String content, {
    required bool isStreaming,
  }) {
    final updated = state.messages.map((m) {
      if (m.id == messageId) {
        return m.copyWith(content: content, isStreaming: isStreaming);
      }
      return m;
    }).toList();
    state = state.copyWith(messages: updated);
  }

  void _addToolCall(String messageId, ToolCallItem toolCall) {
    final updated = state.messages.map((m) {
      if (m.id == messageId) {
        return m.copyWith(toolCalls: [...m.toolCalls, toolCall]);
      }
      return m;
    }).toList();
    state = state.copyWith(messages: updated);
  }

  void _updateToolCallResult(String messageId, String toolCallId, String result) {
    final updated = state.messages.map((m) {
      if (m.id == messageId) {
        final updatedCalls = m.toolCalls.map((tc) {
          if (tc.toolCallId == toolCallId) {
            return tc.withResult(result);
          }
          return tc;
        }).toList();
        return m.copyWith(toolCalls: updatedCalls);
      }
      return m;
    }).toList();
    state = state.copyWith(messages: updated);
  }

  void clearError() {
    state = state.copyWith(error: null);
  }

  /// Called after a successful login or registration.
  /// Transfers the anonymous quota from the device to the server-side user
  /// record and updates the local count so the inherited usage is shown.
  Future<void> onAuthSuccess() async {
    final transferred = await _quotaRepo.transferAnonymousCount();
    state = state.copyWith(anonymousMessageCount: transferred);
  }
}

final chatProvider = NotifierProvider<ChatNotifier, ChatState>(
  ChatNotifier.new,
);
