import 'dart:async';
import 'dart:convert';
import 'dart:io' show Platform;

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:uuid/uuid.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/di/dio_client.dart';
import '../data/chat_repository.dart';
import '../data/conversation_repository.dart';
import '../data/quota_repository.dart';
import '../domain/chat_message.dart';
import '../../settings/presentation/pages/system_prompt_page.dart';

/// Holds the data for an active agent interrupt (tool auth or clarification).
class InterruptData {
  const InterruptData({
    required this.interruptType,
    required this.threadId,
    this.toolName,
    this.description,
    this.riskLevel,
    this.form,
  });

  /// ``"tool_authorization"`` or ``"clarification"``
  final String interruptType;

  /// LangGraph thread ID needed to resume.
  final String threadId;

  final String? toolName;
  final String? description;

  /// ``"low"`` | ``"medium"`` | ``"high"``
  final String? riskLevel;

  /// Decoded form descriptor for clarification interrupts.
  final Map<String, dynamic>? form;

  bool get isToolAuthorization => interruptType == 'tool_authorization';
  bool get isClarification => interruptType == 'clarification';
}

class ChatState {
  const ChatState({
    this.conversations = const [],
    this.activeConversationId,
    this.messages = const [],
    this.isSending = false,
    this.anonymousMessageCount = 0,
    this.officialModel,
    this.officialModelSupportsVision = true,
    this.error,
    this.warning,
    this.lastUsageTotalTokens,
    this.contextWindow,
    this.lastRequestTokens,
    this.pendingInterrupt,
    this.isResuming = false,
    this.selectedConfigId,
  });

  /// All persisted conversations (sorted newest first).
  final List<Conversation> conversations;

  /// ID of the currently active conversation.
  /// Generated as a UUID v4 at the start of each new conversation so it can
  /// serve as the stable LangGraph ``thread_id`` for interrupt/resume.
  final String? activeConversationId;

  final List<ChatMessage> messages;
  final bool isSending;

  /// Number of messages sent without a logged-in account.
  final int anonymousMessageCount;

  /// The user's preferred official (platform) model — stored in SharedPreferences.
  /// Sent as `model_hint` in each chat request; server ignores it when the user
  /// has their own active API key configured.
  final String? officialModel;

  /// Whether the selected official model supports multimodal (vision) input.
  final bool officialModelSupportsVision;

  final String? error;

  /// Non-fatal server warning (e.g. attachments stripped for non-vision model).
  final String? warning;

  /// Total tokens consumed by the latest completed response (null while streaming).
  final int? lastUsageTotalTokens;

  /// Context window size (max input tokens) of the current model.
  /// Populated from the first UsageEvent received in a conversation.
  /// Null when the model is unknown (custom/local providers).
  final int? contextWindow;

  /// Input (request) tokens consumed by the latest completed response.
  /// This equals the total context currently held by the LLM for this thread
  /// (history + system prompt + current turn). Used for the progress indicator.
  final int? lastRequestTokens;

  /// Set when the agent pauses and waits for user input.
  /// Cleared when the user responds (via [respondToInterrupt]) or cancels.
  final InterruptData? pendingInterrupt;

  /// True while a resume request SSE stream is active.
  final bool isResuming;

  /// The API config UUID to use for this conversation.
  /// When set, overrides the user's globally active config for the duration of
  /// this conversation (passed as ``config_id`` in the chat request so Python
  /// fetches that specific key instead of the active one).
  final String? selectedConfigId;

  /// True when the input bar should be blocked (generating or awaiting interrupt).
  bool get isInputBlocked => isSending || isResuming || pendingInterrupt != null;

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
    String? officialModel,
    bool clearOfficialModel = false,
    bool? officialModelSupportsVision,
    String? error,
    String? warning,
    bool clearWarning = false,
    int? lastUsageTotalTokens,
    bool clearLastUsage = false,
    int? contextWindow,
    bool clearContextWindow = false,
    int? lastRequestTokens,
    InterruptData? pendingInterrupt,
    bool clearInterrupt = false,
    bool? isResuming,
    String? selectedConfigId,
    bool clearSelectedConfigId = false,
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
      officialModel: clearOfficialModel ? null : officialModel ?? this.officialModel,
      officialModelSupportsVision: officialModelSupportsVision ?? this.officialModelSupportsVision,
      error: error,
      warning: clearWarning ? null : warning ?? this.warning,
      lastUsageTotalTokens: clearLastUsage ? null : lastUsageTotalTokens ?? this.lastUsageTotalTokens,
      contextWindow: clearContextWindow ? null : contextWindow ?? this.contextWindow,
      lastRequestTokens: clearLastUsage ? null : lastRequestTokens ?? this.lastRequestTokens,
      pendingInterrupt: clearInterrupt ? null : pendingInterrupt ?? this.pendingInterrupt,
      isResuming: isResuming ?? this.isResuming,
      selectedConfigId: clearSelectedConfigId ? null : selectedConfigId ?? this.selectedConfigId,
    );
  }
}

class ChatNotifier extends Notifier<ChatState> with WidgetsBindingObserver {
  CancelToken? _cancelToken;

  /// Set to true when app is backgrounded during an active stream.
  /// Used to suppress spurious network errors caused by Android killing the
  /// connection when the app goes to background.
  bool _cancelledByBackground = false;

  static const _uuid = Uuid();

  @override
  ChatState build() {
    WidgetsBinding.instance.addObserver(this);
    ref.onDispose(() => WidgetsBinding.instance.removeObserver(this));
    // Load persisted conversations on startup
    final conversations = ref.read(conversationRepositoryProvider).loadAll();
    // Load anonymous quota from server asynchronously
    _loadAnonymousCount();
    // Load persisted official model preference
    final prefs = ref.read(sharedPreferencesProvider);
    final officialModel = prefs.getString(AppConstants.officialModelKey);
    final officialModelSupportsVision =
        prefs.getBool(AppConstants.officialModelSupportsVisionKey) ?? true;
    return ChatState(
      conversations: conversations,
      officialModel: officialModel,
      officialModelSupportsVision: officialModelSupportsVision,
    );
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
  // App lifecycle
  // ---------------------------------------------------------------------------

  @override
  void didChangeAppLifecycleState(AppLifecycleState appState) {
    if (appState == AppLifecycleState.paused) {
      _onAppBackgrounded();
    } else if (appState == AppLifecycleState.resumed) {
      _cancelledByBackground = false;
    }
  }

  /// Proactively cancels any active SSE stream when the app goes to background.
  /// Android will kill long-lived network connections shortly after the app is
  /// paused; by cancelling first we get a clean CancelToken exception instead
  /// of a raw socket error, which lets us save partial content without showing
  /// an error to the user.
  void _onAppBackgrounded() {
    if (_cancelToken != null && !_cancelToken!.isCancelled) {
      debugPrint('[ChatNotifier] App backgrounded — cancelling active stream gracefully');
      _cancelledByBackground = true;
      _cancelToken!.cancel('app_backgrounded');
    }
  }

  // ---------------------------------------------------------------------------
  // Official model selection
  // ---------------------------------------------------------------------------

  /// Persist the user's preferred official (platform) model preference.
  /// This is only used when the user has no own API key configured.
  Future<void> selectOfficialModel(String modelId, {bool supportsVision = false}) async {
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setString(AppConstants.officialModelKey, modelId);
    await prefs.setBool(AppConstants.officialModelSupportsVisionKey, supportsVision);
    state = state.copyWith(
      officialModel: modelId,
      officialModelSupportsVision: supportsVision,
    );
  }

  // ---------------------------------------------------------------------------
  // Config selection (per-conversation key override)
  // ---------------------------------------------------------------------------

  /// Select a specific API config for the current conversation.
  /// Pass null to clear the override and use the globally active config.
  /// The selection is persisted to SharedPreferences keyed by conversation ID.
  Future<void> selectConfig(String? configId) async {
    final convId = state.activeConversationId;
    if (convId != null) {
      final prefs = ref.read(sharedPreferencesProvider);
      final key = 'conv_${convId}_configId';
      if (configId != null) {
        await prefs.setString(key, configId);
      } else {
        await prefs.remove(key);
      }
    }
    state = configId != null
        ? state.copyWith(selectedConfigId: configId)
        : state.copyWith(clearSelectedConfigId: true);
  }

  // ---------------------------------------------------------------------------
  // Send message
  // ---------------------------------------------------------------------------

  Future<void> sendMessage(String text, {List<ChatAttachment> attachments = const []}) {
    return _submitUserTurn(prompt: text, attachments: attachments);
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
      // Attachments from history have no bytes, so they cannot be re-encoded;
      // only include them to be stored on the re-sent message for display.
      attachments: promptMessage.attachments,
    );
  }

  Future<void> _submitUserTurn({
    required String prompt,
    List<ChatMessage>? baseMessages,
    String? messageId,
    DateTime? createdAt,
    List<ChatAttachment> attachments = const [],
  }) async {
    final trimmedPrompt = prompt.trim();
    if ((trimmedPrompt.isEmpty && attachments.isEmpty) || state.isSending) return;
    debugPrint(
      '[ChatNotifier] submitUserTurn called, text_len=${trimmedPrompt.length}, attachments=${attachments.length}',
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

    // Ensure we have a stable UUID for LangGraph thread_id before building state.
    // Loaded conversations already carry their persisted UUID; new conversations
    // get one now so the very first turn has a stable thread_id for interrupts.
    final conversationId = state.activeConversationId ?? _uuid.v4();

    final previousAnonymousCount = state.anonymousMessageCount;
    final now = DateTime.now();
    final userMessage = ChatMessage(
      id: messageId ?? now.microsecondsSinceEpoch.toString(),
      role: MessageRole.user,
      content: trimmedPrompt,
      createdAt: createdAt ?? now,
      attachments: attachments,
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
      activeConversationId: conversationId,
      isSending: true,
      anonymousMessageCount: newCount,
      error: null,
      clearWarning: true,
      clearLastUsage: true,
      clearInterrupt: true,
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
      threadId: conversationId,
      history: history,
      messageId: assistantId,
      attachments: attachments,
      configId: state.selectedConfigId,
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
      clearContextWindow: true,
      clearLastUsage: true,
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
    required String threadId,
    required List<Map<String, String>> history,
    required String messageId,
    List<ChatAttachment> attachments = const [],
    String? configId,
  }) async {
    String accumulated = '';
    _cancelToken = CancelToken();

    final throttleWatch = Stopwatch()..start();
    int lastUpdate = 0;
    UsageInfo? pendingUsage;

    // Read the custom system prompt once per streaming call.
    final systemPrompt = ref.read(systemPromptProvider);

    try {
      final encodedAttachments = _encodeAttachments(attachments);
      final stream = _repo.streamChat(
        prompt: prompt,
        threadId: threadId,
        history: history,
        attachments: encodedAttachments,
        model: state.officialModel,
        systemPrompt: systemPrompt.isNotEmpty ? systemPrompt : null,
        cancelToken: _cancelToken,
        configId: configId,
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
            // Intercept client-side tool calls (prefix: client__) and
            // execute the matching native action without blocking the stream.
            if (toolName.startsWith('client__')) {
              _handleClientTool(toolName, args);
            }
            _addToolCall(messageId, ToolCallItem(
              toolCallId: toolCallId,
              toolName: toolName,
              args: args,
              textOffset: accumulated.length,
            ));

          case ToolResultEvent(:final toolCallId, :final result):
            _updateToolCallResult(messageId, toolCallId, result);

          case CitationsEvent(:final sources):
            _updateMessageCitations(messageId, sources);

          case UsageEvent(:final totalTokens, :final requestTokens, :final responseTokens, :final contextWindow):
            pendingUsage = UsageInfo(
              totalTokens: totalTokens,
              requestTokens: requestTokens,
              responseTokens: responseTokens,
              contextWindow: contextWindow,
            );
            state = state.copyWith(
              lastUsageTotalTokens: totalTokens,
              lastRequestTokens: requestTokens,
              // Persist contextWindow for the lifetime of the conversation;
              // only update if server sends a non-null value.
              contextWindow: contextWindow ?? state.contextWindow,
            );

          case WarnEvent(:final message):
            debugPrint('[ChatNotifier] SSE warning event: $message');
            state = state.copyWith(warning: message);

          case ErrorEvent(:final message):
            debugPrint('[ChatNotifier] SSE error event: $message');
            _updateAssistantMessage(messageId, accumulated, isStreaming: false);
            state = state.copyWith(error: message);
            return;

          case InterruptEvent(
              :final interruptType,
              :final threadId,
              :final toolName,
              :final description,
              :final riskLevel,
              :final form,
            ):
            debugPrint('[ChatNotifier] SSE interrupt: type=$interruptType thread=$threadId');
            _updateAssistantMessage(messageId, accumulated, isStreaming: false);
            state = state.copyWith(
              pendingInterrupt: InterruptData(
                interruptType: interruptType,
                threadId: threadId,
                toolName: toolName,
                description: description,
                riskLevel: riskLevel,
                form: form,
              ),
            );
            // Stream ends here; resume will be handled by respondToInterrupt()
            return;
        }
      }
      debugPrint('[ChatNotifier] Stream completed, len=${accumulated.length}');
      _updateAssistantMessage(messageId, accumulated, isStreaming: false, usage: pendingUsage);
      await _persistCurrentConversation();
    } on DioException catch (e) {
      if (CancelToken.isCancel(e) || _cancelledByBackground) {
        // Stream was cancelled cleanly (user or app backgrounded) — save
        // whatever partial content was received without showing an error.
        debugPrint('[ChatNotifier] Stream interrupted (cancelled or app backgrounded)');
      } else {
        debugPrint('[ChatNotifier] Stream error: $e');
        state = state.copyWith(error: e.message ?? 'Network error');
      }
      _updateAssistantMessage(messageId, accumulated, isStreaming: false);
      await _persistCurrentConversation();
    } catch (e) {
      if (_cancelledByBackground) {
        debugPrint('[ChatNotifier] Stream error suppressed (app backgrounded): $e');
      } else {
        debugPrint('[ChatNotifier] Stream error: $e');
        state = state.copyWith(error: e.toString());
      }
      _updateAssistantMessage(messageId, accumulated, isStreaming: false);
      await _persistCurrentConversation();
    } finally {
      _cancelToken = null;
      _cancelledByBackground = false;
      state = state.copyWith(isSending: false);
    }
  }

  // ---------------------------------------------------------------------------
  // Interrupt / resume
  // ---------------------------------------------------------------------------

  /// Called when the user responds to an agent interrupt (tool auth or
  /// clarification form).  Streams the resume response as a continuation of the
  /// existing assistant message that was paused by the interrupt.
  Future<void> respondToInterrupt(Map<String, dynamic> response) async {
    final interrupt = state.pendingInterrupt;
    if (interrupt == null) return;

    // Find the last assistant message — the one that was paused by the
    // interrupt — and continue streaming into it (instead of creating a
    // separate message which would appear as two distinct assistant turns).
    final lastAssistantIndex =
        state.messages.lastIndexWhere((m) => m.isAssistant);
    if (lastAssistantIndex == -1) return;
    final existingMsg = state.messages[lastAssistantIndex];
    final assistantId = existingMsg.id;

    // Resume from where the previous stream left off.
    String accumulated = existingMsg.content;
    _updateAssistantMessage(assistantId, accumulated, isStreaming: true);
    UsageInfo? pendingUsage;

    state = state.copyWith(
      clearInterrupt: true,
      isResuming: true,
      clearWarning: true,
      clearLastUsage: true,
    );

    _cancelToken = CancelToken();
    final throttleWatch = Stopwatch()..start();
    int lastUpdate = 0;

    try {
      final stream = _repo.resumeChat(
        threadId: interrupt.threadId,
        response: response,
        cancelToken: _cancelToken,
      );

      await for (final event in stream) {
        switch (event) {
          case TextDeltaEvent(:final content):
            accumulated += content;
            if (throttleWatch.elapsedMilliseconds - lastUpdate > 32) {
              _updateAssistantMessage(assistantId, accumulated, isStreaming: true);
              lastUpdate = throttleWatch.elapsedMilliseconds;
            }

          case ToolCallEvent(:final toolCallId, :final toolName, :final args):
            if (toolName.startsWith('client__')) {
              _handleClientTool(toolName, args);
            }
            _addToolCall(assistantId, ToolCallItem(
              toolCallId: toolCallId,
              toolName: toolName,
              args: args,
              textOffset: accumulated.length,
            ));

          case ToolResultEvent(:final toolCallId, :final result):
            _updateToolCallResult(assistantId, toolCallId, result);

          case CitationsEvent(:final sources):
            _updateMessageCitations(assistantId, sources);

          case UsageEvent(:final totalTokens, :final requestTokens, :final responseTokens, :final contextWindow):
            pendingUsage = UsageInfo(
              totalTokens: totalTokens,
              requestTokens: requestTokens,
              responseTokens: responseTokens,
              contextWindow: contextWindow,
            );
            state = state.copyWith(
              lastUsageTotalTokens: totalTokens,
              lastRequestTokens: requestTokens,
              contextWindow: contextWindow ?? state.contextWindow,
            );

          case WarnEvent(:final message):
            state = state.copyWith(warning: message);

          case ErrorEvent(:final message):
            _updateAssistantMessage(assistantId, accumulated, isStreaming: false);
            state = state.copyWith(error: message);
            return;

          case InterruptEvent(
              :final interruptType,
              :final threadId,
              :final toolName,
              :final description,
              :final riskLevel,
              :final form,
            ):
            _updateAssistantMessage(assistantId, accumulated, isStreaming: false);
            state = state.copyWith(
              pendingInterrupt: InterruptData(
                interruptType: interruptType,
                threadId: threadId,
                toolName: toolName,
                description: description,
                riskLevel: riskLevel,
                form: form,
              ),
            );
            return;
        }
      }
      _updateAssistantMessage(assistantId, accumulated, isStreaming: false, usage: pendingUsage);
      await _persistCurrentConversation();
    } on DioException catch (e) {
      if (CancelToken.isCancel(e) || _cancelledByBackground) {
        debugPrint('[ChatNotifier] Resume interrupted (cancelled or app backgrounded)');
      } else {
        state = state.copyWith(error: e.message ?? 'Network error');
      }
      _updateAssistantMessage(assistantId, accumulated, isStreaming: false);
      await _persistCurrentConversation();
    } catch (e) {
      _updateAssistantMessage(assistantId, accumulated, isStreaming: false);
      if (!_cancelledByBackground) {
        state = state.copyWith(error: e.toString());
      }
      await _persistCurrentConversation();
    } finally {
      _cancelToken = null;
      _cancelledByBackground = false;
      state = state.copyWith(isResuming: false);
    }
  }

  /// Dismiss a pending interrupt without sending a response.
  /// Marks the last streaming message as complete and clears the interrupt state.
  void cancelInterrupt() {
    final interrupt = state.pendingInterrupt;
    if (interrupt == null) return;
    debugPrint('[ChatNotifier] cancelInterrupt: clearing interrupt state');
    state = state.copyWith(clearInterrupt: true);
    // Mark any still-streaming assistant message as done
    final updated = state.messages.map((m) {
      if (m.isStreaming) return m.copyWith(isStreaming: false);
      return m;
    }).toList();
    state = state.copyWith(messages: updated);
    _persistCurrentConversation();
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
    state = state.copyWith(
      conversations: _convRepo.loadAll(),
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
    UsageInfo? usage,
  }) {
    final messages = state.messages;
    final index = messages.lastIndexWhere((m) => m.id == messageId);
    if (index == -1) return;
    final updated = List<ChatMessage>.of(messages);
    updated[index] = messages[index].copyWith(
      content: content,
      isStreaming: isStreaming,
      usage: usage,
    );
    state = state.copyWith(messages: updated);
  }

  void _addToolCall(String messageId, ToolCallItem toolCall) {
    final messages = state.messages;
    final index = messages.lastIndexWhere((m) => m.id == messageId);
    if (index == -1) return;
    final msg = messages[index];
    final updated = List<ChatMessage>.of(messages);
    updated[index] = msg.copyWith(toolCalls: [...msg.toolCalls, toolCall]);
    state = state.copyWith(messages: updated);
  }

  void _updateToolCallResult(String messageId, String toolCallId, String result) {
    final messages = state.messages;
    final msgIndex = messages.lastIndexWhere((m) => m.id == messageId);
    if (msgIndex == -1) return;
    final msg = messages[msgIndex];
    final tcIndex = msg.toolCalls.indexWhere((tc) => tc.toolCallId == toolCallId);
    if (tcIndex == -1) return;
    final updatedCalls = List<ToolCallItem>.of(msg.toolCalls);
    updatedCalls[tcIndex] = msg.toolCalls[tcIndex].withResult(result);
    final updated = List<ChatMessage>.of(messages);
    updated[msgIndex] = msg.copyWith(toolCalls: updatedCalls);
    state = state.copyWith(messages: updated);
  }

  void _updateMessageCitations(String messageId, List<CitationItem> citations) {
    final messages = state.messages;
    final index = messages.lastIndexWhere((m) => m.id == messageId);
    if (index == -1) return;
    final msg = messages[index];
    // Merge: keep any existing citations, append new ones (dedup by url).
    final existing = msg.citations;
    final merged = [
      ...existing,
      ...citations.where((c) => !existing.any((e) => e.url == c.url)),
    ];
    final updated = List<ChatMessage>.of(messages);
    updated[index] = msg.copyWith(citations: merged);
    state = state.copyWith(messages: updated);
  }

  void clearError() {
    state = state.copyWith(error: null);
  }

  void clearWarning() {
    state = state.copyWith(clearWarning: true);
  }

  // ---------------------------------------------------------------------------
  // Client-side tool execution
  //
  // Tools whose names begin with "client__" are handled natively on the device.
  // The Python backend dispatches the tool_call SSE event as normal (so the
  // tool-call card is rendered in the UI), but the mobile client simultaneously
  // performs the matching native action — no user tap required.
  // ---------------------------------------------------------------------------

  /// Dispatches a client-side tool to the appropriate native handler.
  /// Called fire-and-forget from the SSE stream loop; errors are swallowed.
  void _handleClientTool(String toolName, String args) {
    try {
      final decoded = jsonDecode(args) as Map<String, dynamic>;
      if (toolName == 'client__launch_navigation') {
        final destination = (decoded['destination'] as String?) ?? '';
        final mode = (decoded['mode'] as String?) ?? 'driving';
        _launchAmapNavigation(destination, mode);
      }
    } catch (e) {
      debugPrint('[ClientTool] Failed to handle $toolName: $e');
    }
  }

  /// Opens Amap (高德地图) with the given destination and travel mode.
  /// Silently skips if Amap is not installed; the tool-result card still
  /// shows the deep links as a manual fallback.
  Future<void> _launchAmapNavigation(String destination, String mode) async {
    if (destination.isEmpty) return;

    final modeCodes = {'driving': 0, 'transit': 1, 'walking': 2, 'cycling': 3};
    final t = modeCodes[mode] ?? 0;
    const source = 'AIChatAgent';

    // Uri() with queryParameters handles encoding of Chinese characters.
    final uri = Platform.isIOS
        ? Uri(
            scheme: 'iosamap',
            host: 'path',
            queryParameters: {
              'sourceApplication': source,
              'dname': destination,
              'dev': '0',
              't': '$t',
            },
          )
        : Uri(
            scheme: 'androidamap',
            host: 'route',
            queryParameters: {
              'sourceApplication': source,
              'dname': destination,
              'dev': '0',
              't': '$t',
            },
          );

    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
        debugPrint('[ClientTool] Amap launched for destination: $destination');
      } else {
        debugPrint('[ClientTool] Amap not installed, skipping auto-launch');
      }
    } catch (e) {
      debugPrint('[ClientTool] Amap launch failed: $e');
    }
  }

  /// Encodes [ChatAttachment]s with bytes into transport dicts.
  /// Attachments without bytes (loaded from history) are silently skipped.
  List<Map<String, dynamic>> _encodeAttachments(
      List<ChatAttachment> attachments) {
    final result = <Map<String, dynamic>>[];
    for (final a in attachments) {
      if (a.bytes == null) continue;
      result.add({
        'type': a.type.name,
        'data': base64Encode(a.bytes!),
        'mime_type': a.mimeType,
        if (a.fileName != null) 'name': a.fileName,
      });
    }
    return result;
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
