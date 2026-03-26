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
    this.suggestions = const [],
    this.aiSuggestionsEnabled = true,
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

  /// AI-generated personalised suggestion chips shown when the conversation
  /// is empty.  Falls back to default templates when the API is unavailable.
  final List<String> suggestions;

  /// Whether AI suggestion chips are shown.  Persisted to SharedPreferences.
  final bool aiSuggestionsEnabled;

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
    List<String>? suggestions,
    bool? aiSuggestionsEnabled,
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
      suggestions: suggestions ?? this.suggestions,
      aiSuggestionsEnabled: aiSuggestionsEnabled ?? this.aiSuggestionsEnabled,
    );
  }
}

class ChatNotifier extends Notifier<ChatState> with WidgetsBindingObserver {
  static const planResumeMarker = '[PLAN_RESUME]';

  CancelToken? _cancelToken;

  /// Set to true when app is backgrounded during an active stream.
  /// Used to suppress spurious network errors caused by Android killing the
  /// connection when the app goes to background.
  bool _cancelledByBackground = false;

  /// Set to true just before a [client__launch_url] tool intentionally switches
  /// the user to another app (SMS, maps, browser, etc.).  Prevents
  /// [_onAppBackgrounded] from killing the still-running SSE stream while the
  /// user is temporarily away.  Cleared on [AppLifecycleState.resumed].
  bool _suppressBackgroundCancel = false;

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
    final aiSuggestionsEnabled =
        prefs.getBool(AppConstants.aiSuggestionsEnabledKey) ?? true;
    // Load suggestion chips asynchronously (don't block startup)
    Future.microtask(() => _loadSuggestions());
    return ChatState(
      conversations: conversations,
      officialModel: officialModel,
      officialModelSupportsVision: officialModelSupportsVision,
      aiSuggestionsEnabled: aiSuggestionsEnabled,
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
  // Suggestion chips
  // ---------------------------------------------------------------------------

  static const _defaultSuggestions = [
    '帮我搜索最新科技资讯',
    '给我推荐一本值得读的书',
    '告诉我一个实用的生活建议',
    '给我讲一个有趣的冷知识',
  ];

  /// Loads (or refreshes) personalised suggestion chips.
  ///
  /// Cache strategy: one set per calendar day stored in SharedPreferences as
  /// JSON ``{"date": "YYYY-MM-DD", "items": [...]}``  
  /// On cache hit reuse; on miss or error fall back to default templates.
  Future<void> _loadSuggestions() async {
    if (!state.aiSuggestionsEnabled) return;
    try {
      final prefs = ref.read(sharedPreferencesProvider);
      final today = DateTime.now().toIso8601String().substring(0, 10);
      final cached = prefs.getString(AppConstants.suggestionsCacheKey);
      if (cached != null) {
        final map = jsonDecode(cached) as Map<String, dynamic>;
        if (map['date'] == today) {
          final items = (map['items'] as List<dynamic>).cast<String>();
          if (items.isNotEmpty) {
            state = state.copyWith(suggestions: items);
            return;
          }
        }
      }

      // Check if logged in — suggestions are personalised only for auth'd users
      final isLoggedIn = await _isLoggedIn();
      if (!isLoggedIn) {
        state = state.copyWith(suggestions: _defaultSuggestions);
        return;
      }

      final dio = ref.read(agentDioProvider);
      final response = await dio.post(AppConstants.chatSuggestionsPath);
      final data = (response.data as Map<String, dynamic>)['suggestions'];
      if (data is List && data.isNotEmpty) {
        final items = data.cast<String>();
        await prefs.setString(
          AppConstants.suggestionsCacheKey,
          jsonEncode({'date': today, 'items': items}),
        );
        state = state.copyWith(suggestions: items);
      } else {
        state = state.copyWith(suggestions: _defaultSuggestions);
      }
    } catch (_) {
      // Never break startup — silently fall back to defaults
      if (state.suggestions.isEmpty) {
        state = state.copyWith(suggestions: _defaultSuggestions);
      }
    }
  }

  /// Enable or disable AI suggestion chips, persisting the preference.
  Future<void> setAiSuggestionsEnabled(bool enabled) async {
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setBool(AppConstants.aiSuggestionsEnabledKey, enabled);
    state = state.copyWith(aiSuggestionsEnabled: enabled);
    if (enabled && state.suggestions.isEmpty) {
      await _loadSuggestions();
    }
  }

  // ---------------------------------------------------------------------------
  // Open a notification content item inside a new chat conversation
  // ---------------------------------------------------------------------------

  /// Creates a read-only pseudo-conversation for [content] so the user can
  /// view the full article inline without leaving the chat interface.
  void openNotificationInChat({
    required String id,
    required String title,
    required String content,
    required List<Map<String, dynamic>> citations,
    String? subscriptionName,
  }) {
    // Start a new conversation dedicated to this notification
    final convId = _uuid.v4();
    final now = DateTime.now();

    final userMsg = ChatMessage(
      id: '${convId}_user',
      role: MessageRole.user,
      content: subscriptionName ?? title,
      createdAt: now,
    );

    final parsedCitations = citations
        .map(
          (c) => CitationItem(
            title: c['title'] as String? ?? '',
            url: c['url'] as String? ?? '',
            snippet: c['snippet'] as String? ?? '',
          ),
        )
        .toList();

    final assistantMsg = ChatMessage(
      id: '${convId}_assistant',
      role: MessageRole.assistant,
      content: content,
      createdAt: now.add(const Duration(milliseconds: 1)),
      isStreaming: false,
      citations: parsedCitations,
    );

    final messages = [userMsg, assistantMsg];
    final conversation = Conversation(
      id: convId,
      title: title,
      messages: messages,
      createdAt: now,
      updatedAt: now,
    );

    // Persist and activate
    _convRepo.save(conversation);
    final updated = [
      conversation,
      ...state.conversations.where((c) => c.id != convId),
    ];
    state = state.copyWith(
      conversations: updated,
      activeConversationId: convId,
      messages: messages,
      clearInterrupt: true,
    );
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
      _suppressBackgroundCancel = false;
    }
  }

  /// Proactively cancels any active SSE stream when the app goes to background.
  /// Android will kill long-lived network connections shortly after the app is
  /// paused; by cancelling first we get a clean CancelToken exception instead
  /// of a raw socket error, which lets us save partial content without showing
  /// an error to the user.
  ///
  /// Skipped when [_suppressBackgroundCancel] is set — that flag is raised by
  /// [client__launch_url] tools which intentionally switch to another app while
  /// the same SSE stream must remain alive.
  void _onAppBackgrounded() {
    if (_suppressBackgroundCancel) {
      debugPrint('[ChatNotifier] App backgrounded by client tool — keeping stream alive');
      // Don't cancel the token (let the stream survive as long as Android
      // allows), but still mark as background-cancelled so error handlers
      // suppress any eventual connection-killed error.
      _cancelledByBackground = true;
      return;
    }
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

  bool get hasResumablePlan {
    if (state.isSending || state.isResuming) return false;
    for (int i = state.messages.length - 1; i >= 0; i--) {
      final message = state.messages[i];
      if (!message.isAssistant) continue;
      return message.planSteps.any(
        (step) =>
            step.status == PlanStepStatus.pending ||
            step.status == PlanStepStatus.running ||
            step.status == PlanStepStatus.interrupted,
      );
    }
    return false;
  }

  Future<void> resumePendingPlan() async {
    if (state.activeConversationId == null || state.isSending || state.isResuming) {
      return;
    }

    final assistantIndex = state.messages.lastIndexWhere(
      (message) =>
          message.isAssistant &&
          message.planSteps.any(
            (step) =>
                step.status == PlanStepStatus.pending ||
                step.status == PlanStepStatus.running ||
                step.status == PlanStepStatus.interrupted,
          ),
    );
    if (assistantIndex == -1) return;

    final assistantMessage = state.messages[assistantIndex];
    debugPrint(
      '[ChatNotifier] resumePendingPlan: thread=${state.activeConversationId} assistant=${assistantMessage.id}',
    );

    _updateAssistantMessage(
      assistantMessage.id,
      assistantMessage.content,
      isStreaming: true,
      usage: assistantMessage.usage,
    );
    _restoreInterruptedPlanSteps(assistantMessage.id);

    state = state.copyWith(
      isSending: true,
      error: null,
      clearWarning: true,
      clearLastUsage: true,
      clearInterrupt: true,
    );

    final history = _buildHistory(state.messages);
    await _streamResponse(
      prompt: _buildPlanResumePrompt(assistantMessage.planSteps),
      threadId: state.activeConversationId!,
      history: history,
      messageId: assistantMessage.id,
      initialContent: assistantMessage.content,
      attachments: const [],
      configId: state.selectedConfigId,
    );
  }

  String _buildPlanResumePrompt(List<PlanStep> steps) {
    final stepIndex = steps.indexWhere(
      (step) =>
          step.status == PlanStepStatus.pending ||
          step.status == PlanStepStatus.running ||
          step.status == PlanStepStatus.interrupted,
    );
    final payload = {
      'plan_step_index': stepIndex == -1 ? steps.length : stepIndex,
      'plan': steps.map((step) {
        final json = step.toJson();
        if (json['status'] == PlanStepStatus.interrupted.name) {
          json['status'] = PlanStepStatus.pending.name;
        }
        return json;
      }).toList(),
    };
    debugPrint(
      '[ChatNotifier] resume plan payload built: steps=${steps.length} stepIndex=${payload['"'"'plan_step_index'"'"']}',
    );
    return '$planResumeMarker\n${jsonEncode(payload)}';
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
      initialContent: '',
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
    final normalizedMessages = _normalizeInterruptedPlans(
      List<ChatMessage>.of(conversation.messages),
    );
    final resumablePlan = normalizedMessages.lastWhere(
      (message) =>
          message.isAssistant &&
          message.planSteps.any(
            (step) =>
                step.status == PlanStepStatus.pending ||
                step.status == PlanStepStatus.running ||
                step.status == PlanStepStatus.interrupted,
          ),
      orElse: () => ChatMessage(
        id: '',
        role: MessageRole.assistant,
        content: '',
        createdAt: DateTime.fromMillisecondsSinceEpoch(0),
      ),
    );
    if (resumablePlan.id.isNotEmpty) {
      debugPrint(
        '[ChatNotifier] loadConversation: resumable plan detected in ${conversation.id}',
      );
    }
    state = state.copyWith(
      messages: normalizedMessages,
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
    String initialContent = '',
    List<ChatAttachment> attachments = const [],
    String? configId,
  }) async {
    String accumulated = initialContent;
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
            // Throttle UI state updates to ~16 fps (64 ms).
            // Text() rendering during streaming is O(1) so we no longer need
            // 32 ms to keep up with MarkdownBody parse cost.  Halving the
            // broadcast rate halves Riverpod notification overhead, Flutter
            // reconciliation work, and GC pressure from List copies.
            if (throttleWatch.elapsedMilliseconds - lastUpdate > 64) {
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

          case SkillActivatedEvent(:final skillName):
            _addActivatedSkill(messageId, skillName);

          case PlanUpdateEvent(:final steps):
            _updatePlanSteps(messageId, steps);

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
      if (CancelToken.isCancel(e) || _cancelledByBackground || _suppressBackgroundCancel) {
        // Stream was cancelled cleanly (user stop, app backgrounded, or
        // Android killed the connection after a client tool opened another
        // app) — save partial content without showing an error.
        debugPrint('[ChatNotifier] Stream interrupted (cancelled=${
            CancelToken.isCancel(e)} bg=$_cancelledByBackground suppress=$_suppressBackgroundCancel)');
        _markPlanInterrupted(messageId);
      } else {
        debugPrint('[ChatNotifier] Stream error: $e');
        state = state.copyWith(error: e.message ?? 'Network error');
      }
      _updateAssistantMessage(messageId, accumulated, isStreaming: false);
      await _persistCurrentConversation();
    } catch (e) {
      if (_cancelledByBackground || _suppressBackgroundCancel) {
        debugPrint('[ChatNotifier] Stream error suppressed (app backgrounded): $e');
        _markPlanInterrupted(messageId);
      } else {
        debugPrint('[ChatNotifier] Stream error: $e');
        state = state.copyWith(error: e.toString());
      }
      _updateAssistantMessage(messageId, accumulated, isStreaming: false);
      await _persistCurrentConversation();
    } finally {
      _cancelToken = null;
      _cancelledByBackground = false;
      _suppressBackgroundCancel = false;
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
            if (throttleWatch.elapsedMilliseconds - lastUpdate > 64) {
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

          case SkillActivatedEvent(:final skillName):
            _addActivatedSkill(assistantId, skillName);

          case PlanUpdateEvent(:final steps):
            _updatePlanSteps(assistantId, steps);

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
      if (CancelToken.isCancel(e) || _cancelledByBackground || _suppressBackgroundCancel) {
        debugPrint('[ChatNotifier] Resume interrupted (cancelled=${
            CancelToken.isCancel(e)} bg=$_cancelledByBackground suppress=$_suppressBackgroundCancel)');
        _markPlanInterrupted(assistantId);
      } else {
        state = state.copyWith(error: e.message ?? 'Network error');
      }
      _updateAssistantMessage(assistantId, accumulated, isStreaming: false);
      await _persistCurrentConversation();
    } catch (e) {
      _updateAssistantMessage(assistantId, accumulated, isStreaming: false);
      if (!_cancelledByBackground && !_suppressBackgroundCancel) {
        state = state.copyWith(error: e.toString());
      } else {
        _markPlanInterrupted(assistantId);
      }
      await _persistCurrentConversation();
    } finally {
      _cancelToken = null;
      _cancelledByBackground = false;
      _suppressBackgroundCancel = false;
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

  /// Replaces the plan steps on an assistant message with the latest snapshot
  /// received from a plan_update SSE event.  Full replacement — no merging.
  void _updatePlanSteps(String messageId, List<PlanStep> steps) {
    final messages = state.messages;
    final index = messages.lastIndexWhere((m) => m.id == messageId);
    if (index == -1) return;
    final updated = List<ChatMessage>.of(messages);
    updated[index] = messages[index].copyWith(planSteps: steps);
    state = state.copyWith(messages: updated);
  }

  void _restoreInterruptedPlanSteps(String messageId) {
    final messages = state.messages;
    final index = messages.lastIndexWhere((m) => m.id == messageId);
    if (index == -1) return;
    final msg = messages[index];
    if (msg.planSteps.isEmpty) return;

    var restoredAny = false;
    final restored = msg.planSteps.map((step) {
      if (step.status == PlanStepStatus.interrupted) {
        restoredAny = true;
        return PlanStep(
          id: step.id,
          title: step.title,
          description: step.description,
          status: PlanStepStatus.running,
          result: step.result,
        );
      }
      return step;
    }).toList();
    if (!restoredAny) return;

    final updated = List<ChatMessage>.of(messages);
    updated[index] = msg.copyWith(planSteps: restored);
    state = state.copyWith(messages: updated);
  }

  void _markPlanInterrupted(String messageId) {
    final messages = state.messages;
    final index = messages.lastIndexWhere((m) => m.id == messageId);
    if (index == -1) return;
    final msg = messages[index];
    if (msg.planSteps.isEmpty) return;

    var changed = false;
    final updatedSteps = msg.planSteps.map((step) {
      if (step.status == PlanStepStatus.running) {
        changed = true;
        return PlanStep(
          id: step.id,
          title: step.title,
          description: step.description,
          status: PlanStepStatus.interrupted,
          result: step.result,
        );
      }
      return step;
    }).toList();
    if (!changed) return;

    final updated = List<ChatMessage>.of(messages);
    updated[index] = msg.copyWith(planSteps: updatedSteps);
    state = state.copyWith(messages: updated);
  }

  List<ChatMessage> _normalizeInterruptedPlans(List<ChatMessage> messages) {
    return messages.map((message) {
      if (!message.isAssistant || message.planSteps.isEmpty) return message;

      var changed = false;
      final normalizedSteps = message.planSteps.map((step) {
        if (step.status == PlanStepStatus.running) {
          changed = true;
          return PlanStep(
            id: step.id,
            title: step.title,
            description: step.description,
            status: PlanStepStatus.interrupted,
            result: step.result,
          );
        }
        return step;
      }).toList();
      return changed ? message.copyWith(planSteps: normalizedSteps) : message;
    }).toList();
  }

  /// Appends a skill name to the activated-skills list on an assistant message.
  /// Guards against duplicates so re-activations (e.g. after a resume) are idempotent.
  void _addActivatedSkill(String messageId, String skillName) {
    final messages = state.messages;
    final index = messages.lastIndexWhere((m) => m.id == messageId);
    if (index == -1) return;
    final msg = messages[index];
    if (msg.activatedSkills.contains(skillName)) return;
    final updated = List<ChatMessage>.of(messages);
    updated[index] = msg.copyWith(
      activatedSkills: [...msg.activatedSkills, skillName],
    );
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
  ///
  /// Currently handled tools:
  ///   client__launch_url — launch any URL / deep link natively on the device.
  ///
  /// Adding support for a new URL-based app or service never requires touching
  /// this file — only new device-capability tools (camera, clipboard, etc.)
  /// would need an additional branch here.
  void _handleClientTool(String toolName, String args) {
    try {
      final decoded = jsonDecode(args) as Map<String, dynamic>;
      if (toolName == 'client__launch_url') {
        // Raise the flag *before* launching so the OS-level paused lifecycle
        // event (fired when the user switches to the target app) does not
        // kill the ongoing SSE stream.  Cleared on next resume.
        _suppressBackgroundCancel = true;
        _handleLaunchUrl(decoded);
      }
    } catch (e) {
      debugPrint('[ClientTool] Failed to handle $toolName: $e');
    }
  }

  /// Launches a URL or deep link on the device.
  ///
  /// The Python backend constructs the platform-specific URL; Flutter simply
  /// picks the right one and calls [launchUrl].  This single method covers:
  ///   • App deep links  (iosamap://, weixin://, …)
  ///   • System intents  (tel:, sms:)
  ///   • Web URLs        (https://)
  ///
  /// Expected keys in [args]:
  ///   ios_url      – URL to use on iOS (required)
  ///   android_url  – URL to use on Android (falls back to ios_url if absent)
  ///   fallback_url – Used when the primary URL cannot be launched (optional)
  ///   label        – Human-readable description used in debug logs (optional)
  Future<void> _handleLaunchUrl(Map<String, dynamic> args) async {
    final iosUrl      = (args['ios_url']     as String?) ?? '';
    final androidUrl  = (args['android_url'] as String?) ?? iosUrl;
    final fallbackUrl =  args['fallback_url'] as String?;
    final label       = (args['label']       as String?) ?? iosUrl;

    final rawUrl = Platform.isIOS ? iosUrl : androidUrl;
    if (rawUrl.isEmpty) {
      debugPrint('[ClientTool] launch_url: no url provided');
      return;
    }

    Future<bool> tryLaunch(String raw) async {
      final uri = Uri.tryParse(raw);
      if (uri == null) return false;
      try {
        if (await canLaunchUrl(uri)) {
          await launchUrl(uri, mode: LaunchMode.externalApplication);
          debugPrint('[ClientTool] launched: $label → $raw');
          return true;
        }
      } catch (e) {
        debugPrint('[ClientTool] launch failed for $raw: $e');
      }
      return false;
    }

    if (!await tryLaunch(rawUrl) && fallbackUrl != null) {
      await tryLaunch(fallbackUrl);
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
