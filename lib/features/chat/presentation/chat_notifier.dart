import 'dart:async';
import 'dart:convert';
import 'dart:io' show Platform;

import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:uuid/uuid.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/di/dio_client.dart';
import '../../../core/locale/locale_provider.dart';
import '../../../core/notifications/app_notifier.dart';
import '../../../l10n/app_localizations.dart';
import '../../../core/services/android_accessibility_service.dart';
import '../../../core/services/desktop_tool_executor.dart';
import '../../../core/services/execution_environment.dart';
import '../../workspace/domain/workspace.dart';
import '../../workspace/data/workspace_file_service.dart';
import '../../workspace/presentation/workspace_notifier.dart';
import '../../../core/services/floating_overlay_service.dart';
import '../../../core/services/pip_service.dart';
import '../../../core/services/task_notification_service.dart';
import '../../mcp/presentation/local_mcp_notifier.dart'
    show localMcpManagerProvider;
import '../data/chat_repository.dart';
import '../data/client_result_repository.dart';
import '../data/conversation_repository.dart';
import '../data/conversation_sync_repository.dart';
import '../data/quota_repository.dart';
import '../data/supplement_repository.dart';
import '../domain/chat_message.dart';
import '../../remote_devices/data/remote_device_repository.dart';
import '../../remote_devices/domain/remote_device.dart';
import '../../settings/presentation/pages/system_prompt_page.dart';

/// URL schemes permitted by [ChatNotifier._handleLaunchUrl].
///
/// The LLM constructs `client__launch_url` arguments; restricting to this
/// allowlist prevents a malicious or mistaken model output from triggering
/// dangerous device actions via `javascript:`, `data:`, `file:`, or
/// `content:` URIs.  Legitimate app deep-links (tel, sms, mailto, geo,
/// market, itms-apps) are explicitly included so that phone, map, and
/// app-store actions continue to work.
const _allowedLaunchSchemes = {
  'https',
  'http',
  'tel',
  'sms',
  'mailto',
  'geo',
  'market', // Android Play Store deep-links
  'itms-apps', // iOS App Store deep-links
};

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

/// A single item representing something the agent learned during this
/// conversation (memory saved, skill patch, experience lesson, etc.).
class AgentLearnedItem {
  const AgentLearnedItem({
    required this.id,
    required this.category,
    required this.summary,
    this.skillName,
    this.memKey,
    this.memoryType,
    this.undone = false,
  });

  /// Unique ID for list key / dedup (auto-generated UUID).
  final String id;

  /// Category from the SSE event: ``memory``, ``skill_patch``,
  /// ``skill_suggestion``, ``experience_lesson``, ``failure_lesson``.
  final String category;

  /// Human-readable one-line summary.
  final String summary;

  /// Skill name if applicable (for skill_patch / skill_suggestion).
  final String? skillName;

  /// Memory key for undo (null if undo is not supported for this item).
  final String? memKey;

  /// Memory type qualifier for undo (e.g. ``procedural``, ``note``).
  final String? memoryType;

  /// True after a successful undo — item is kept in list but visually struck.
  final bool undone;

  AgentLearnedItem copyWith({bool? undone}) => AgentLearnedItem(
    id: id,
    category: category,
    summary: summary,
    skillName: skillName,
    memKey: memKey,
    memoryType: memoryType,
    undone: undone ?? this.undone,
  );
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
    this.lastResponseTokens,
    this.contextPercentage,
    this.currentToolRound,
    this.pendingInterrupt,
    this.isResuming = false,
    this.selectedConfigId,
    this.suggestions = const [],
    this.aiSuggestionsEnabled = true,
    this.accessibilityServiceNeeded = false,
    this.isInPipMode = false,
    this.targetDeviceId,
    this.activeWorkspaceId,
    this.agentLearnedItems = const [],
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

  /// Output (response) tokens consumed by the latest completed response.
  /// Used as fallback when building UsageInfo before persistence completes.
  final int? lastResponseTokens;

  /// Server-computed context utilisation ratio (0.0–1.0+) from intermediate
  /// usage events.  Uses the dual-source `max(local, provider_observed)` for
  /// accuracy.  Reset to null when a turn completes.
  final double? contextPercentage;

  /// 1-based tool-call round index within the current streaming turn.
  /// Reset to null when a turn completes.
  final int? currentToolRound;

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

  /// Set when an android__ tool fails because the AccessibilityService is not
  /// enabled.  The chat page reacts by showing a SnackBar that deep-links the
  /// user to the system Accessibility Settings.  Cleared on the next
  /// [AppLifecycleState.resumed] event (user may have just enabled the service)
  /// or when [clearAccessibilityHint] is called.
  final bool accessibilityServiceNeeded;

  /// True while the app is displayed in Picture-in-Picture mode.
  /// Set by [ChatNotifier] via the native PiP event stream.
  final bool isInPipMode;

  /// The remote PC device ID selected for this conversation.
  /// When set, desktop__* tools are routed to this remote worker instead of
  /// being executed locally.  Mirrors [selectedConfigId] in persistence logic.
  final String? targetDeviceId;

  /// ID of the user-defined Agent Workspace bound to the active conversation.
  /// Mirrors `Conversation.workspaceId`; reflected to the agent service on every
  /// SSE request via the `workspace` request-body field. Cleared when the user
  /// switches to a conversation that has no workspace bound, or when the
  /// underlying workspace is deleted.
  final String? activeWorkspaceId;

  /// Accumulated agent self-learning events for the current conversation turn.
  /// Populated during SSE streaming; cleared on new conversation / load.
  final List<AgentLearnedItem> agentLearnedItems;

  /// True when the input bar should be blocked (generating or awaiting interrupt).
  bool get isInputBlocked =>
      isSending || isResuming || pendingInterrupt != null;

  bool get isAnonymousLimitReached =>
      anonymousMessageCount >= AppConstants.anonymousMessageLimit;

  int get anonymousRemaining =>
      (AppConstants.anonymousMessageLimit - anonymousMessageCount).clamp(
        0,
        AppConstants.anonymousMessageLimit,
      );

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
    int? lastResponseTokens,
    double? contextPercentage,
    bool clearContextPercentage = false,
    int? currentToolRound,
    bool clearCurrentToolRound = false,
    InterruptData? pendingInterrupt,
    bool clearInterrupt = false,
    bool? isResuming,
    String? selectedConfigId,
    bool clearSelectedConfigId = false,
    List<String>? suggestions,
    bool? aiSuggestionsEnabled,
    bool? accessibilityServiceNeeded,
    bool clearAccessibilityHint = false,
    bool? isInPipMode,
    String? targetDeviceId,
    bool clearTargetDeviceId = false,
    String? activeWorkspaceId,
    bool clearActiveWorkspace = false,
    List<AgentLearnedItem>? agentLearnedItems,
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
      officialModel: clearOfficialModel
          ? null
          : officialModel ?? this.officialModel,
      officialModelSupportsVision:
          officialModelSupportsVision ?? this.officialModelSupportsVision,
      error: error,
      warning: clearWarning ? null : warning ?? this.warning,
      lastUsageTotalTokens: clearLastUsage
          ? null
          : lastUsageTotalTokens ?? this.lastUsageTotalTokens,
      contextWindow: clearContextWindow
          ? null
          : contextWindow ?? this.contextWindow,
      lastRequestTokens: clearLastUsage
          ? null
          : lastRequestTokens ?? this.lastRequestTokens,
      lastResponseTokens: clearLastUsage
          ? null
          : lastResponseTokens ?? this.lastResponseTokens,
      contextPercentage: clearContextPercentage || clearLastUsage
          ? null
          : contextPercentage ?? this.contextPercentage,
      currentToolRound: clearCurrentToolRound || clearLastUsage
          ? null
          : currentToolRound ?? this.currentToolRound,
      pendingInterrupt: clearInterrupt
          ? null
          : pendingInterrupt ?? this.pendingInterrupt,
      isResuming: isResuming ?? this.isResuming,
      selectedConfigId: clearSelectedConfigId
          ? null
          : selectedConfigId ?? this.selectedConfigId,
      suggestions: suggestions ?? this.suggestions,
      aiSuggestionsEnabled: aiSuggestionsEnabled ?? this.aiSuggestionsEnabled,
      accessibilityServiceNeeded: clearAccessibilityHint
          ? false
          : accessibilityServiceNeeded ?? this.accessibilityServiceNeeded,
      isInPipMode: isInPipMode ?? this.isInPipMode,
      targetDeviceId: clearTargetDeviceId
          ? null
          : targetDeviceId ?? this.targetDeviceId,
      activeWorkspaceId: clearActiveWorkspace
          ? null
          : activeWorkspaceId ?? this.activeWorkspaceId,
      agentLearnedItems: agentLearnedItems ?? this.agentLearnedItems,
    );
  }
}

class ChatNotifier extends Notifier<ChatState> with WidgetsBindingObserver {
  static const planResumeMarker = '[PLAN_RESUME]';

  CancelToken? _cancelToken;

  /// Client-side stopwatch started at the beginning of each streaming call
  /// ([_streamResponse] / [respondToInterrupt]).  Elapsed milliseconds are
  /// written to [ChatMessage.totalDurationMs] when the stream ends.
  Stopwatch? _turnElapsedWatch;

  /// Subscription to native PiP mode changes.
  StreamSubscription<bool>? _pipSubscription;

  /// Subscription to [FloatingOverlayService.onOverlayEvent] while waiting
  /// for an auth response on the overlay.  Cancelled when the interrupt is
  /// resolved (either via the overlay or the main-app auth card).
  StreamSubscription<Map<String, dynamic>>? _overlayAuthSubscription;

  /// Set to true when [_handleAndroidTool] successfully shows the overlay
  /// this turn.  Drives the overlay completion-mode logic in the finally
  /// blocks: instead of immediately hiding, we show a brief result summary.
  /// Reset to false at the start of every new stream call.
  bool _overlayActivatedThisTurn = false;

  /// Tracks whether the app is currently in the foreground.
  /// Starts as true (app launches in foreground). Updated by
  /// [didChangeAppLifecycleState]: false on [AppLifecycleState.paused],
  /// true on [AppLifecycleState.resumed].
  ///
  /// Used to gate [FloatingOverlayService.showOverlay] — the overlay window
  /// must only be shown when the user is in another app, not on top of our own
  /// chat UI.
  bool _isAppInForeground = true;

  /// Set to true when app is backgrounded during an active stream.
  /// Used to suppress spurious network errors caused by Android killing the
  /// connection when the app goes to background.
  bool _cancelledByBackground = false;

  /// Set to true just before a [client__launch_url] tool intentionally switches
  /// the user to another app (SMS, maps, browser, etc.).  Prevents
  /// [_onAppBackgrounded] from killing the still-running SSE stream while the
  /// user is temporarily away.  Cleared on [AppLifecycleState.resumed].
  bool _suppressBackgroundCancel = false;

  /// Timestamp of the last SSE `error` event.  Used by [hasResumablePlan] and
  /// auto-resume logic to impose a cooldown period that gives the backend
  /// enough time to detect client disconnect and release the per-thread
  /// execution lock before a new resume request is issued.
  DateTime? _lastErrorTimestamp;

  /// Timer that fires a delayed auto-resume after an SSE error interrupts a
  /// plan step.  The delay allows the backend to release the thread lock.
  /// Cancelled if the user manually triggers a resume or starts a new message.
  Timer? _autoResumeTimer;

  /// Serial execution queue for `android__` tool commands.
  ///
  /// The Python agent blocks on `wait_for_client_result` between tool calls,
  /// so android commands are inherently sequential at the protocol level.
  /// This queue codifies that constraint explicitly in the Flutter layer so
  /// that any unexpected concurrent SSE delivery (e.g. from overlapping
  /// keep-alive reconnects) cannot trigger simultaneous accessibility
  /// commands that would race against each other.
  ///
  /// Each new android tool invocation is chained onto the previous one:
  ///   `_androidToolQueue = prev.then((_) => _handleAndroidTool(...))`
  /// Errors in one step are absorbed so the queue never permanently stalls.
  Future<void> _androidToolQueue = Future<void>.value();

  /// Serial execution queue for desktop tool calls (mirrors android queue).
  ///
  /// Desktop tools (file system / terminal) are dispatched by the cloud agent
  /// via SSE `tool_call` events.  The agent suspends on an `asyncio.Future`
  /// until the client POSTs the result back.  Serialising locally prevents
  /// file-system race conditions (e.g. write then immediate read) and ensures
  /// terminal commands execute in the order the agent requested.
  Future<void> _desktopToolQueue = Future<void>.value();

  bool _startupConversationSyncStarted = false;

  static const _uuid = Uuid();

  @override
  ChatState build() {
    WidgetsBinding.instance.addObserver(this);
    ref.onDispose(() {
      WidgetsBinding.instance.removeObserver(this);
      _pipSubscription?.cancel();
      _overlayAuthSubscription?.cancel();
    });
    // Subscribe to native PiP mode changes.
    // Cancel any previous subscription before creating a new one to prevent
    // duplicate listeners if build() is called more than once (e.g. hot-reload
    // or provider refresh in tests).
    _pipSubscription?.cancel();
    _pipSubscription = PipService.onPipModeChanged.listen((isInPip) {
      state = state.copyWith(isInPipMode: isInPip);
    });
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
    if (!_startupConversationSyncStarted) {
      _startupConversationSyncStarted = true;
      Future.microtask(() => _syncPersistedConversations());
    }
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
  ConversationSyncRepository get _conversationSyncRepo =>
      ref.read(conversationSyncRepositoryProvider);
  QuotaRepository get _quotaRepo => ref.read(quotaRepositoryProvider);

  Future<void> _syncPersistedConversations() async {
    if (!await _isLoggedIn()) return;
    try {
      await _conversationSyncRepo.syncAll(_convRepo.loadAll());
    } catch (error) {
      debugPrint('[ConversationSync] startup sync failed: $error');
    }
  }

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
    debugPrint('[ChatNotifier] lifecycle: $appState');
    if (appState == AppLifecycleState.paused) {
      _isAppInForeground = false;
      _onAppBackgrounded();
    } else if (appState == AppLifecycleState.hidden) {
      // Desktop platforms (macOS/Windows/Linux) enter 'hidden' when the user
      // switches to another app. Mobile enters 'paused' instead. Mark as
      // background so task-completion notifications can fire.
      _isAppInForeground = false;
    } else if (appState == AppLifecycleState.resumed) {
      _isAppInForeground = true;
      _cancelledByBackground = false;
      _suppressBackgroundCancel = false;
      // The user may have just enabled the service in system settings;
      // clear the hint so the SnackBar does not re-appear unexpectedly.
      if (state.accessibilityServiceNeeded) {
        state = state.copyWith(clearAccessibilityHint: true);
      }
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
      debugPrint(
        '[ChatNotifier] App backgrounded by client tool — keeping stream alive',
      );
      // Don't cancel the token (let the stream survive as long as Android
      // allows), but still mark as background-cancelled so error handlers
      // suppress any eventual connection-killed error.
      _cancelledByBackground = true;
      return;
    }
    if (_cancelToken != null && !_cancelToken!.isCancelled) {
      debugPrint(
        '[ChatNotifier] App backgrounded — cancelling active stream gracefully',
      );
      _cancelledByBackground = true;
      _cancelToken!.cancel('app_backgrounded');
    }
  }

  // ---------------------------------------------------------------------------
  // Official model selection
  // ---------------------------------------------------------------------------

  /// Persist the user's preferred official (platform) model preference.
  /// This is only used when the user has no own API key configured.
  Future<void> selectOfficialModel(
    String modelId, {
    bool supportsVision = false,
  }) async {
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setString(AppConstants.officialModelKey, modelId);
    await prefs.setBool(
      AppConstants.officialModelSupportsVisionKey,
      supportsVision,
    );
    state = state.copyWith(
      officialModel: modelId,
      officialModelSupportsVision: supportsVision,
    );
  }

  // ---------------------------------------------------------------------------
  // Config selection (per-conversation key override)
  // ---------------------------------------------------------------------------

  /// Select a remote PC device to route desktop__* tools for this conversation.
  /// Pass null to clear the selection and run tools locally (if desktop is connected).
  /// The selection is persisted to SharedPreferences keyed by conversation ID.
  Future<void> selectTargetDevice(String? deviceId) async {
    final convId = state.activeConversationId;
    if (convId != null) {
      final prefs = ref.read(sharedPreferencesProvider);
      final key = 'conv_${convId}_targetDeviceId';
      if (deviceId != null) {
        await prefs.setString(key, deviceId);
      } else {
        await prefs.remove(key);
      }
    } else {
      // No active conversation: state is updated in-memory but cannot be
      // persisted yet because there is no conversation key to write to.
      // The selection will be lost across app restarts unless a conversation
      // is started.  In practice the device selector is only reachable while
      // a conversation is open, so this path should not be hit in production.
      assert(
        false,
        'selectTargetDevice called with no active conversation — selection will not persist',
      );
    }
    state = deviceId != null
        ? state.copyWith(targetDeviceId: deviceId)
        : state.copyWith(clearTargetDeviceId: true);
  }

  /// Bind a saved Agent Workspace to the active conversation.  Pass `null`
  /// to clear.  This:
  ///
  /// 1. Persists the binding on the conversation (so reload restores it).
  /// 2. Updates [ChatState.activeWorkspaceId] so the AppBar badge refreshes.
  /// 3. Pushes the workspace's `rootPaths` into [DesktopToolExecutor] so
  ///    desktop__ tool calls executed during this conversation can reach
  ///    the user-granted directories.
  /// 4. Touches the workspace's `lastUsedAt` so the picker can surface
  ///    recently used items first.
  ///
  /// Workspaces should normally be selected when starting a conversation —
  /// the UI is expected to confirm with the user before rebinding mid-thread
  /// because part of the workspace context (output_path, image search dirs,
  /// preferred skills) only takes effect on the next request.
  Future<void> bindWorkspaceToConversation(String? workspaceId) async {
    final convId = state.activeConversationId;
    if (convId == null) {
      // No conversation yet — we still update state so the next started
      // conversation picks it up.
      if (workspaceId == null) {
        DesktopToolExecutor.setWorkspaceRoots(const <String>[]);
        state = state.copyWith(clearActiveWorkspace: true);
      } else {
        final notifier = ref.read(workspaceNotifierProvider.notifier);
        await notifier.setActive(workspaceId);
        state = state.copyWith(activeWorkspaceId: workspaceId);
      }
      return;
    }

    if (workspaceId == null) {
      DesktopToolExecutor.setWorkspaceRoots(const <String>[]);
      state = state.copyWith(clearActiveWorkspace: true);
    } else {
      final notifier = ref.read(workspaceNotifierProvider.notifier);
      await notifier.setActive(workspaceId);
      state = state.copyWith(activeWorkspaceId: workspaceId);
    }

    // Persist on the conversation entry.
    final convRepo = ref.read(conversationRepositoryProvider);
    Conversation? updatedConv;
    final updated = state.conversations
        .map((c) {
          if (c.id == convId) {
            updatedConv = c.copyWith(
              workspaceId: workspaceId,
              clearWorkspaceId: workspaceId == null,
            );
            return updatedConv!;
          }
          return c;
        })
        .toList(growable: false);
    state = state.copyWith(conversations: updated);
    if (updatedConv != null) {
      await convRepo.save(updatedConv!);
    }
  }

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

  Future<void> sendMessage(
    String text, {
    List<ChatAttachment> attachments = const [],
  }) {
    return _submitUserTurn(prompt: text, attachments: attachments);
  }

  bool get hasResumablePlan {
    if (state.isSending || state.isResuming) return false;
    // Impose a cooldown after an SSE error so the backend has time to release
    // the per-thread execution lock before we allow a new resume attempt.
    if (_lastErrorTimestamp != null &&
        DateTime.now().difference(_lastErrorTimestamp!) < _autoResumeCooldown) {
      return false;
    }
    for (int i = state.messages.length - 1; i >= 0; i--) {
      final message = state.messages[i];
      if (!message.isAssistant) continue;
      return message.planSteps.any(
        (step) =>
            step.status == PlanStepStatus.pending ||
            step.status == PlanStepStatus.running ||
            step.status == PlanStepStatus.evaluating ||
            step.status == PlanStepStatus.interrupted,
      );
    }
    return false;
  }

  Future<void> resumePendingPlan() async {
    if (state.activeConversationId == null ||
        state.isSending ||
        state.isResuming) {
      return;
    }

    // If the previous stream's CancelToken has not been cleared yet, the
    // underlying SSE connection may still be draining / the backend may still
    // hold the thread lock.  Skip this attempt — the auto-resume timer will
    // try again after the cooldown.
    if (_cancelToken != null) {
      debugPrint(
        '[ChatNotifier] resumePendingPlan skipped: previous cancelToken '
        'still active',
      );
      return;
    }

    _autoResumeTimer?.cancel();
    _autoResumeTimer = null;

    final assistantIndex = state.messages.lastIndexWhere(
      (message) =>
          message.isAssistant &&
          message.planSteps.any(
            (step) =>
                step.status == PlanStepStatus.pending ||
                step.status == PlanStepStatus.running ||
                step.status == PlanStepStatus.evaluating ||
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
          step.status == PlanStepStatus.evaluating ||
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
      '[ChatNotifier] resume plan payload built: steps=${steps.length} stepIndex=${payload['"'
          "'plan_step_index'"
          '"']}',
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
      regenerate: true,
    );
  }

  Future<void> _submitUserTurn({
    required String prompt,
    List<ChatMessage>? baseMessages,
    String? messageId,
    DateTime? createdAt,
    List<ChatAttachment> attachments = const [],
    bool regenerate = false,
  }) async {
    final trimmedPrompt = prompt.trim();
    if ((trimmedPrompt.isEmpty && attachments.isEmpty) || state.isSending) {
      return;
    }

    // Raise the isSending flag **before** the first await so a second
    // concurrent sendMessage call that arrives while _isLoggedIn() is in
    // flight sees isSending=true and exits early.  Without this, both calls
    // could both see isSending=false (the flag was set too late, after the
    // first await), generate different UUIDs, and create duplicate sessions.
    state = state.copyWith(isSending: true, error: null);

    // A new user message resets the auto-resume machinery — the user is
    // actively driving the conversation, so any pending retry is stale.
    _autoResumeTimer?.cancel();
    _autoResumeTimer = null;
    _autoResumeAttempts = 0;

    debugPrint(
      '[ChatNotifier] submitUserTurn called, text_len=${trimmedPrompt.length}, attachments=${attachments.length}',
    );

    final isLoggedIn = await _isLoggedIn();
    debugPrint(
      '[ChatNotifier] isLoggedIn=$isLoggedIn, anonymousCount=${state.anonymousMessageCount}',
    );

    if (!isLoggedIn && state.isAnonymousLimitReached) {
      debugPrint('[ChatNotifier] Anonymous limit reached');
      state = state.copyWith(
        error: 'anonymous_limit_reached',
        isSending: false,
      );
      return;
    }

    // Ensure we have a stable UUID for LangGraph thread_id before building state.
    // Loaded conversations already carry their persisted UUID; new conversations
    // get one now so the very first turn has a stable thread_id for interrupts.
    final conversationId = state.activeConversationId ?? _uuid.v4();

    final previousAnonymousCount = state.anonymousMessageCount;
    final now = DateTime.now();
    // Consume any pending followup id so the new bubble is tagged as
    // auto-sent.  See _handleSupplementFollowup.
    final followupOriginId = _pendingSupplementFollowupId;
    _pendingSupplementFollowupId = null;
    final userMessage = ChatMessage(
      id: messageId ?? now.microsecondsSinceEpoch.toString(),
      role: MessageRole.user,
      content: trimmedPrompt,
      createdAt: createdAt ?? now,
      attachments: attachments,
      supplementAutoSent: followupOriginId != null,
      supplementId: followupOriginId,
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

    // Optimistically update messages and conversation ID (isSending was already
    // set to true synchronously before the first await, see above).
    int newCount = state.anonymousMessageCount + (isLoggedIn ? 0 : 1);
    state = state.copyWith(
      messages: nextMessages,
      activeConversationId: conversationId,
      anonymousMessageCount: newCount,
      clearWarning: true,
      clearLastUsage: true,
      clearInterrupt: true,
    );

    // Persist selectedConfigId for the newly-assigned conversationId so the
    // model badge survives provider re-fetches and conversation reloads.
    if (state.selectedConfigId != null) {
      final prefs = ref.read(sharedPreferencesProvider);
      await prefs.setString(
        'conv_${conversationId}_configId',
        state.selectedConfigId!,
      );
    }

    // Persist the count server-side for anonymous users
    if (!isLoggedIn) {
      try {
        final serverCount = await _quotaRepo.incrementAnonymousCount(
          currentCount: previousAnonymousCount,
        );
        state = state.copyWith(anonymousMessageCount: serverCount);
      } catch (_) {
        // Rollback the optimistic local increment if the server call fails.
        state = state.copyWith(anonymousMessageCount: previousAnonymousCount);
        rethrow;
      }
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
      regenerate: regenerate,
    );
  }

  // ---------------------------------------------------------------------------
  // Conversation management
  // ---------------------------------------------------------------------------

  /// Cancels the current AI generation request if one is active.
  void cancelGeneration() {
    if ((state.isSending || state.isResuming) && _cancelToken != null) {
      _cancelToken?.cancel('User aborted');
      _cancelToken = null;
      state = state.copyWith(isSending: false, isResuming: false);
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
      agentLearnedItems: const [],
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
                step.status == PlanStepStatus.evaluating ||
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
    final savedConfigId = ref
        .read(sharedPreferencesProvider)
        .getString('conv_${conversation.id}_configId');
    state = state.copyWith(
      messages: normalizedMessages,
      activeConversationId: conversation.id,
      error: null,
      activeWorkspaceId: conversation.workspaceId,
      clearActiveWorkspace: conversation.workspaceId == null,
      agentLearnedItems: const [],
      selectedConfigId: savedConfigId,
      clearSelectedConfigId: savedConfigId == null,
    );
    // Push the conversation's workspace rootPaths into DesktopToolExecutor
    // so any desktop__ tool calls in this thread can reach user-granted dirs.
    if (conversation.workspaceId != null) {
      final wsState = ref.read(workspaceNotifierProvider);
      Workspace? ws;
      for (final w in wsState.workspaces) {
        if (w.id == conversation.workspaceId) {
          ws = w;
          break;
        }
      }
      DesktopToolExecutor.setWorkspaceRoots(ws?.rootPaths ?? const <String>[]);
    } else {
      DesktopToolExecutor.setWorkspaceRoots(const <String>[]);
    }
  }

  /// Delete a persisted conversation.
  Future<void> deleteConversation(String conversationId) async {
    await _convRepo.delete(conversationId);
    if (await _isLoggedIn()) {
      unawaited(
        _conversationSyncRepo.deleteConversation(conversationId).catchError((
          error,
        ) {
          debugPrint(
            '[ConversationSync] delete failed for $conversationId: $error',
          );
        }),
      );
    }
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

  RemoteDevice? _selectedRemoteDeviceSnapshot() {
    final target = state.targetDeviceId;
    if (target == null || target.isEmpty) return null;
    final devices = ref.read(connectedRemoteDevicesProvider).valueOrNull;
    if (devices == null || devices.isEmpty) return null;
    for (final device in devices) {
      if (device.deviceId == target) return device;
    }
    return null;
  }

  Map<String, dynamic> _buildExecutionEnvironmentPayload({
    required bool accessibilityConnected,
    required bool desktopConnected,
  }) {
    final remote = _selectedRemoteDeviceSnapshot();
    return buildExecutionEnvironmentPayload(
      accessibilityConnected: accessibilityConnected,
      desktopConnected: desktopConnected,
      targetDeviceId: state.targetDeviceId,
      targetPlatform: remote?.platform,
      targetPlatformVersion: remote?.platformVersion,
      targetDisplayName: remote?.displayName,
    );
  }

  Future<void> _streamResponse({
    required String prompt,
    required String threadId,
    required List<Map<String, String>> history,
    required String messageId,
    String initialContent = '',
    List<ChatAttachment> attachments = const [],
    String? configId,
    bool regenerate = false,
  }) async {
    // Reset the background-cancel flag at the start of every new stream so
    // that a background cancellation from a PREVIOUS turn does not accidentally
    // suppress error handling for THIS turn.  The flag is normally cleared by
    // didChangeAppLifecycleState(resumed), but if the user re-sends a message
    // while the app is still technically paused (quick foreground), the resumed
    // callback may not have fired yet, leaving a stale true value.
    _cancelledByBackground = false;
    _lastErrorTimestamp = null;
    _autoResumeTimer?.cancel();
    _autoResumeTimer = null;
    _turnElapsedWatch = Stopwatch()..start();

    String accumulated = initialContent;
    String thinkingAccumulated = '';
    // Create a local token for this call and assign it to the shared field
    // so that cancelGeneration() can cancel the correct stream.  Using a local
    // variable (rather than reading _cancelToken later) prevents a race where
    // a subsequent stream overwrites the shared field before the finally block
    // clears it.
    final cancelToken = CancelToken();
    _cancelToken = cancelToken;

    // Reset per-turn overlay tracking.
    _overlayActivatedThisTurn = false;

    final throttleWatch = Stopwatch()..start();
    int lastUpdate = 0;
    UsageInfo? pendingUsage;

    // Read the custom system prompt once per streaming call.
    final systemPrompt = ref.read(systemPromptProvider);

    // Query accessibility status so the agent can filter android__ tools
    // when the service is unavailable (avoids wasted tool rounds).
    final accessibilityConnected =
        await AndroidAccessibilityService.isEnabled();

    // Query desktop executor availability so the agent can filter desktop__
    // tools when the platform does not support them.
    final desktopConnected = DesktopToolExecutor.isSupported;

    final executionEnvironmentPayload = _buildExecutionEnvironmentPayload(
      accessibilityConnected: accessibilityConnected,
      desktopConnected: desktopConnected,
    );

    // Resolve the active workspace (if any) and push its rootPaths into
    // DesktopToolExecutor so desktop__ tools executed during this turn can
    // reach the user-granted directories.  See chat_agent constraint #12.
    Map<String, dynamic>? workspacePayload;
    if (state.activeWorkspaceId != null) {
      final wsState = ref.read(workspaceNotifierProvider);
      final ws = wsState.workspaces
          .where((w) => w.id == state.activeWorkspaceId)
          .cast<Workspace?>()
          .firstWhere((w) => true, orElse: () => null);
      if (ws != null) {
        DesktopToolExecutor.setWorkspaceRoots(ws.rootPaths);
        workspacePayload = ws.toRequestPayload();
      } else {
        DesktopToolExecutor.setWorkspaceRoots(const <String>[]);
      }
    } else {
      DesktopToolExecutor.setWorkspaceRoots(const <String>[]);
    }

    try {
      // Keep screen on during potentially long-running agent operations.
      unawaited(WakelockPlus.enable());
      final encodedAttachments = _encodeAttachments(attachments);
      final stream = _repo.streamChat(
        prompt: prompt,
        threadId: threadId,
        history: history,
        attachments: encodedAttachments,
        model: state.officialModel,
        systemPrompt: systemPrompt.isNotEmpty ? systemPrompt : null,
        cancelToken: cancelToken,
        configId: configId,
        accessibilityConnected: accessibilityConnected,
        desktopConnected: desktopConnected,
        targetDeviceId: state.targetDeviceId,
        regenerate: regenerate,
        workspace: workspacePayload,
        executionEnvironment: executionEnvironmentPayload,
      );
      // Buffer for tool-call argument deltas — flushed on the same throttle
      // cadence as text deltas to avoid excessive state rebuilds.
      final toolArgBuffers = <String, StringBuffer>{};

      await for (final event in stream) {
        switch (event) {
          case ThinkingDeltaEvent(:final content):
            thinkingAccumulated += content;
            // Throttle thinking updates same as text deltas.
            if (throttleWatch.elapsedMilliseconds - lastUpdate > 64) {
              _updateAssistantThinking(messageId, thinkingAccumulated);
              lastUpdate = throttleWatch.elapsedMilliseconds;
            }

          case TextDeltaEvent(:final content):
            accumulated += content;
            // Mirror agent output to the floating overlay so the user can
            // follow the reasoning while another app is in the foreground.
            FloatingOverlayService.updateOutput(content);
            // Throttle UI state updates to ~16 fps (64 ms).
            if (throttleWatch.elapsedMilliseconds - lastUpdate > 64) {
              // Flush any buffered tool-call arg deltas.
              for (final entry in toolArgBuffers.entries) {
                _appendToolCallArgs(
                  messageId,
                  entry.key,
                  entry.value.toString(),
                );
                entry.value.clear();
              }
              _updateAssistantMessage(
                messageId,
                accumulated,
                isStreaming: true,
              );
              lastUpdate = throttleWatch.elapsedMilliseconds;
            }

          case ToolCallStartEvent(:final toolCallId, :final toolName):
            _addToolCall(
              messageId,
              ToolCallItem(
                toolCallId: toolCallId,
                toolName: toolName,
                args: '',
                textOffset: accumulated.length,
              ),
            );

          case ToolCallDeltaEvent(:final toolCallId, :final argsDelta):
            (toolArgBuffers[toolCallId] ??= StringBuffer()).write(argsDelta);
            if (throttleWatch.elapsedMilliseconds - lastUpdate > 64) {
              for (final entry in toolArgBuffers.entries) {
                final buffered = entry.value.toString();
                if (buffered.isNotEmpty) {
                  _appendToolCallArgs(messageId, entry.key, buffered);
                  entry.value.clear();
                }
              }
              lastUpdate = throttleWatch.elapsedMilliseconds;
            }

          case ToolCallEvent(:final toolCallId, :final toolName, :final args):
            // Flush any remaining buffered deltas for this tool call.
            final remaining = toolArgBuffers.remove(toolCallId);
            if (remaining != null && remaining.isNotEmpty) {
              _appendToolCallArgs(messageId, toolCallId, remaining.toString());
            }
            // Intercept client-executed tools and run the native action
            // without blocking the SSE stream.  See [_isClientExecutedTool].
            if (_isClientExecutedTool(toolName)) {
              _handleClientTool(toolName, args);
            }
            // If the tool call was already created via ToolCallStartEvent,
            // update it with the final complete args; otherwise add a new one.
            if (state.messages.isEmpty) break;
            final existingMsg = state.messages.lastWhere(
              (m) => m.id == messageId,
              orElse: () => state.messages.last,
            );
            final alreadyExists = existingMsg.toolCalls.any(
              (tc) => tc.toolCallId == toolCallId,
            );
            if (alreadyExists) {
              // Args already accumulated via deltas — no update needed.
            } else {
              _addToolCall(
                messageId,
                ToolCallItem(
                  toolCallId: toolCallId,
                  toolName: toolName,
                  args: args,
                  textOffset: accumulated.length,
                ),
              );
            }

          case SilentToolCallEvent(:final toolName, :final args):
            // Internal client-tool dispatch (e.g. generate_image's local
            // image save).  Execute via the standard client-tool router
            // but do NOT add a tool card to the assistant message — the
            // surrounding (model-issued) tool call is the only UI surface.
            if (_isClientExecutedTool(toolName)) {
              _handleClientTool(toolName, args);
            } else {
              debugPrint(
                '[ChatNotifier] silent_tool_call for non-client tool: '
                '$toolName — ignored',
              );
            }

          case SubagentProgressEvent(
            :final toolCallId,
            :final phase,
            :final tool,
            :final preview,
            :final iter,
            :final elapsedMs,
            :final ok,
            :final hits,
          ):
            // Live progress from inside a research sub-agent (constraint
            // #113).  The toolCallId points at the parent
            // ``spawn_research_subagent`` tool card; the helper silently
            // no-ops if that card cannot be located, which can happen
            // legitimately on stale packets after the call has finished.
            _appendSubagentProgress(
              messageId,
              toolCallId,
              SubagentProgressItem(
                phase: phase,
                tool: tool,
                preview: preview,
                iter: iter,
                elapsedMs: elapsedMs,
                ok: ok,
                hits: hits,
              ),
            );

          case ToolResultEvent(:final toolCallId, :final result):
            _updateToolCallResult(messageId, toolCallId, result);

          case CitationsEvent(:final sources):
            _updateMessageCitations(messageId, sources);

          case RelatedImagesEvent(:final images):
            _updateMessageRelatedImages(messageId, images);

          case RelatedVideosEvent(:final videos):
            _updateMessageRelatedVideos(messageId, videos);

          case GeneratedImageEvent():
            _appendGeneratedImage(messageId, event);

          case FileEditAppliedEvent(:final toolCallId, :final backupId):
            _attachFileEditBackupId(messageId, toolCallId, backupId);

          case SupplementAcknowledgedEvent(:final supplementId):
            _markSupplementAcknowledged(supplementId);

          case SupplementFollowupQueuedEvent(:final supplementId, :final text):
            _handleSupplementFollowup(supplementId, text);

          case SupplementRejectedEvent(:final reason, :final message):
            _surfaceSupplementRejected(reason, message);

          case AgentLearnedEvent(
            :final category,
            :final summary,
            :final memKey,
            :final memoryType,
          ):
            _surfaceAgentLearned(category, summary, memKey, memoryType);

          case SkillActivatedEvent(:final skillName):
            _addActivatedSkill(messageId, skillName);

          case PlanUpdateEvent(:final steps):
            _updatePlanSteps(messageId, steps);

          case WorkflowStepEvent(
            :final step,
            :final status,
            :final durationMs,
            :final cached,
            :final items,
          ):
            _updateWorkflowStep(
              messageId,
              step,
              status,
              durationMs,
              cached,
              items,
            );

          case RemoteToolStatusEvent(
            :final toolCallId,
            :final toolName,
            :final status,
            :final ok,
          ):
            _updateRemoteToolStatus(
              messageId,
              toolCallId,
              toolName,
              status,
              ok,
            );

          case AutoApprovedEvent(
            :final toolName,
            :final decision,
            :final source,
          ):
            // Auto-approval cascade (constraint #86) decided this tool
            // call without an interrupt.  Persist it on the assistant
            // message so the tool card can render a durable audit chip.
            debugPrint(
              '[ChatNotifier] auto-approved tool=$toolName decision=$decision source=$source',
            );
            _appendAutoApproval(messageId, event.toItem());

          case UsageEvent(
            :final totalTokens,
            :final requestTokens,
            :final responseTokens,
            :final contextWindow,
            :final isIntermediate,
            :final contextPercentage,
            :final toolRound,
            :final lastRequestInputTokens,
            :final thinkingTokens,
          ):
            if (isIntermediate) {
              // Mid-turn progress — update real-time indicators without
              // overwriting lastUsageTotalTokens (which is 0 here).
              state = state.copyWith(
                lastRequestTokens: requestTokens,
                contextWindow: contextWindow ?? state.contextWindow,
                contextPercentage: contextPercentage,
                currentToolRound: toolRound,
              );
            } else {
              pendingUsage = UsageInfo(
                totalTokens: totalTokens,
                requestTokens: requestTokens,
                responseTokens: responseTokens,
                contextWindow: contextWindow,
                lastRequestInputTokens: lastRequestInputTokens,
                thinkingTokens: thinkingTokens,
              );
              state = state.copyWith(
                lastUsageTotalTokens: totalTokens,
                lastRequestTokens: requestTokens,
                lastResponseTokens: responseTokens,
                // Persist contextWindow for the lifetime of the conversation;
                // only update if server sends a non-null value.
                contextWindow: contextWindow ?? state.contextWindow,
                // Clear intermediate indicators on final usage.
                clearContextPercentage: true,
                clearCurrentToolRound: true,
              );
            }

          case WarnEvent(:final message):
            debugPrint('[ChatNotifier] SSE warning event: $message');
            state = state.copyWith(warning: message);

          case ErrorEvent(:final message, :final code):
            debugPrint(
              '[ChatNotifier] SSE error event: $message (code: ${code ?? '<none>'})',
            );
            _markPlanInterrupted(messageId);
            _updateAssistantMessage(
              messageId,
              accumulated,
              isStreaming: false,
              usage: pendingUsage,
              totalDurationMs: _turnElapsedWatch?.elapsedMilliseconds,
            );
            state = state.copyWith(error: message);
            // Cancel the underlying Dio request so that the backend detects
            // client disconnect and releases the per-thread execution lock.
            // Without this, the repository continues draining the SSE buffer
            // while the UI already shows "stopped", and a subsequent resume
            // request is rejected with "该对话当前正在执行中".
            _lastErrorTimestamp = DateTime.now();
            if (!cancelToken.isCancelled) {
              cancelToken.cancel('sse_error');
            }
            // Schedule an automatic resume attempt if the plan has remaining
            // steps.  The 3-second delay allows the backend to finish its
            // cleanup (thread lock release, checkpoint write).
            //
            // EXCEPT: code='content_filter' means the upstream model
            // refused to answer for safety reasons (Alibaba
            // DataInspectionFailed / OpenAI content_policy_violation /
            // Azure ResponsibleAIPolicyViolation, …).  Re-sending the
            // exact same prompt would trip the same filter — auto-resume
            // would just loop forever.  Surface the message and let the
            // user revise the prompt instead.
            //
            // model_not_found means the configured model name is wrong
            // (e.g. corporate gateway returns 502 for unknown model) —
            // retrying is equally pointless; user must fix settings.
            if (code == 'content_filter' || code == 'model_not_found') {
              debugPrint('[ChatNotifier] $code — suppressing auto-resume');
            } else {
              _scheduleAutoResume();
            }
            return;

          case InterruptEvent(
            :final interruptType,
            :final threadId,
            :final toolName,
            :final description,
            :final riskLevel,
            :final form,
          ):
            debugPrint(
              '[ChatNotifier] SSE interrupt: type=$interruptType thread=$threadId',
            );
            _updateAssistantMessage(messageId, accumulated, isStreaming: false);
            final interruptData = InterruptData(
              interruptType: interruptType,
              threadId: threadId,
              toolName: toolName,
              description: description,
              riskLevel: riskLevel,
              form: form,
            );
            state = state.copyWith(pendingInterrupt: interruptData);

            // While the user is in another app controlling it via accessibility,
            // show the authorization request on the floating overlay so they
            // don't need to switch back to this app to approve it.
            if (_overlayActivatedThisTurn &&
                interruptType == 'tool_authorization' &&
                toolName != null) {
              await FloatingOverlayService.showAuthRequest(
                toolName: toolName,
                description: description ?? '',
                riskLevel: riskLevel ?? 'medium',
              );
              // Subscribe to overlay button taps; auto-calls respondToInterrupt.
              _handleOverlayAuthResponse();
            }
            // Stream ends here; resume will be handled by respondToInterrupt()
            return;
        }
      }
      debugPrint('[ChatNotifier] Stream completed, len=${accumulated.length}');
      // Successful completion — reset auto-resume counter so future errors
      // in the same plan session get a fresh set of retry attempts.
      _autoResumeAttempts = 0;
      if (thinkingAccumulated.isNotEmpty) {
        _updateAssistantThinking(messageId, thinkingAccumulated);
      }
      _updateAssistantMessage(
        messageId,
        accumulated,
        isStreaming: false,
        usage: pendingUsage,
        totalDurationMs: _turnElapsedWatch?.elapsedMilliseconds,
      );
      await _persistCurrentConversation();
    } on DioException catch (e) {
      if (CancelToken.isCancel(e) ||
          _cancelledByBackground ||
          _suppressBackgroundCancel) {
        // Stream was cancelled cleanly (user stop, app backgrounded, or
        // Android killed the connection after a client tool opened another
        // app) — save partial content without showing an error.
        debugPrint(
          '[ChatNotifier] Stream interrupted (cancelled=${CancelToken.isCancel(e)} bg=$_cancelledByBackground suppress=$_suppressBackgroundCancel)',
        );
        _markPlanInterrupted(messageId);
      } else {
        debugPrint('[ChatNotifier] Stream error: $e');
        state = state.copyWith(error: e.message ?? 'Network error');
      }
      if (thinkingAccumulated.isNotEmpty) {
        _updateAssistantThinking(messageId, thinkingAccumulated);
      }
      _updateAssistantMessage(
        messageId,
        accumulated,
        isStreaming: false,
        totalDurationMs: _turnElapsedWatch?.elapsedMilliseconds,
      );
      await _persistCurrentConversation();
    } catch (e) {
      if (_cancelledByBackground || _suppressBackgroundCancel) {
        debugPrint(
          '[ChatNotifier] Stream error suppressed (app backgrounded): $e',
        );
        _markPlanInterrupted(messageId);
      } else {
        debugPrint('[ChatNotifier] Stream error: $e');
        state = state.copyWith(error: e.toString());
      }
      if (thinkingAccumulated.isNotEmpty) {
        _updateAssistantThinking(messageId, thinkingAccumulated);
      }
      _updateAssistantMessage(
        messageId,
        accumulated,
        isStreaming: false,
        totalDurationMs: _turnElapsedWatch?.elapsedMilliseconds,
      );
      await _persistCurrentConversation();
    } finally {
      await _tearDownStreamTurn(
        cancelToken,
        messageId,
        clearStateFlag: () => state = state.copyWith(isSending: false),
      );
    }
  }

  // ---------------------------------------------------------------------------
  // Interrupt / resume
  // ---------------------------------------------------------------------------

  /// Called when the user responds to an agent interrupt (tool auth or
  /// clarification form).  Streams the resume response as a continuation of the
  /// existing assistant message that was paused by the interrupt.
  Future<void> respondToInterrupt(Map<String, dynamic> response) async {
    // Cancel any pending overlay auth subscription — this method is the single
    // authoritative handler; the subscription is redundant from this point.
    _overlayAuthSubscription?.cancel();
    _overlayAuthSubscription = null;

    final interrupt = state.pendingInterrupt;
    if (interrupt == null) return;

    // Find the last assistant message — the one that was paused by the
    // interrupt — and continue streaming into it (instead of creating a
    // separate message which would appear as two distinct assistant turns).
    final lastAssistantIndex = state.messages.lastIndexWhere(
      (m) => m.isAssistant,
    );
    if (lastAssistantIndex == -1) {
      // Edge case: the interrupt exists but there is no assistant message to
      // resume into (e.g. the conversation was cleared between the interrupt
      // being raised and the user responding).  Clear the interrupt so the UI
      // does not remain frozen with no way to recover.
      state = state.copyWith(clearInterrupt: true);
      return;
    }
    final existingMsg = state.messages[lastAssistantIndex];
    final assistantId = existingMsg.id;

    // Resume from where the previous stream left off.
    String accumulated = existingMsg.content;
    String thinkingAccumulated = existingMsg.thinkingContent ?? '';
    _updateAssistantMessage(assistantId, accumulated, isStreaming: true);
    UsageInfo? pendingUsage;

    state = state.copyWith(
      clearInterrupt: true,
      isResuming: true,
      clearWarning: true,
      clearLastUsage: true,
    );

    _cancelToken = CancelToken();
    final cancelToken = _cancelToken!;
    _turnElapsedWatch = Stopwatch()..start();
    final throttleWatch = Stopwatch()..start();
    int lastUpdate = 0;

    final accessibilityConnected =
        await AndroidAccessibilityService.isEnabled();
    final desktopConnected = DesktopToolExecutor.isSupported;

    Map<String, dynamic>? workspacePayload;
    if (state.activeWorkspaceId != null) {
      final wsState = ref.read(workspaceNotifierProvider);
      final ws = wsState.workspaces
          .where((w) => w.id == state.activeWorkspaceId)
          .cast<Workspace?>()
          .firstWhere((w) => true, orElse: () => null);
      if (ws != null) {
        DesktopToolExecutor.setWorkspaceRoots(ws.rootPaths);
        workspacePayload = ws.toRequestPayload();
      } else {
        DesktopToolExecutor.setWorkspaceRoots(const <String>[]);
      }
    } else {
      DesktopToolExecutor.setWorkspaceRoots(const <String>[]);
    }

    final executionEnvironmentPayload = _buildExecutionEnvironmentPayload(
      accessibilityConnected: accessibilityConnected,
      desktopConnected: desktopConnected,
    );

    try {
      unawaited(WakelockPlus.enable());
      final stream = _repo.resumeChat(
        threadId: interrupt.threadId,
        response: response,
        cancelToken: cancelToken,
        accessibilityConnected: accessibilityConnected,
        desktopConnected: desktopConnected,
        targetDeviceId: state.targetDeviceId,
        workspace: workspacePayload,
        executionEnvironment: executionEnvironmentPayload,
      );

      final toolArgBuffers = <String, StringBuffer>{};

      await for (final event in stream) {
        switch (event) {
          case ThinkingDeltaEvent(:final content):
            thinkingAccumulated += content;
            if (throttleWatch.elapsedMilliseconds - lastUpdate > 64) {
              _updateAssistantThinking(assistantId, thinkingAccumulated);
              lastUpdate = throttleWatch.elapsedMilliseconds;
            }

          case TextDeltaEvent(:final content):
            accumulated += content;
            FloatingOverlayService.updateOutput(content);
            if (throttleWatch.elapsedMilliseconds - lastUpdate > 64) {
              for (final entry in toolArgBuffers.entries) {
                final buffered = entry.value.toString();
                if (buffered.isNotEmpty) {
                  _appendToolCallArgs(assistantId, entry.key, buffered);
                  entry.value.clear();
                }
              }
              _updateAssistantMessage(
                assistantId,
                accumulated,
                isStreaming: true,
              );
              lastUpdate = throttleWatch.elapsedMilliseconds;
            }

          case ToolCallStartEvent(:final toolCallId, :final toolName):
            _addToolCall(
              assistantId,
              ToolCallItem(
                toolCallId: toolCallId,
                toolName: toolName,
                args: '',
                textOffset: accumulated.length,
              ),
            );

          case ToolCallDeltaEvent(:final toolCallId, :final argsDelta):
            (toolArgBuffers[toolCallId] ??= StringBuffer()).write(argsDelta);
            if (throttleWatch.elapsedMilliseconds - lastUpdate > 64) {
              for (final entry in toolArgBuffers.entries) {
                final buffered = entry.value.toString();
                if (buffered.isNotEmpty) {
                  _appendToolCallArgs(assistantId, entry.key, buffered);
                  entry.value.clear();
                }
              }
              lastUpdate = throttleWatch.elapsedMilliseconds;
            }

          case ToolCallEvent(:final toolCallId, :final toolName, :final args):
            final remaining = toolArgBuffers.remove(toolCallId);
            if (remaining != null && remaining.isNotEmpty) {
              _appendToolCallArgs(
                assistantId,
                toolCallId,
                remaining.toString(),
              );
            }
            if (_isClientExecutedTool(toolName)) {
              _handleClientTool(toolName, args);
            }
            if (state.messages.isEmpty) break;
            final existingMsg = state.messages.lastWhere(
              (m) => m.id == assistantId,
              orElse: () => state.messages.last,
            );
            final alreadyExists = existingMsg.toolCalls.any(
              (tc) => tc.toolCallId == toolCallId,
            );
            if (alreadyExists) {
              // Args already accumulated via deltas — no update needed.
            } else {
              _addToolCall(
                assistantId,
                ToolCallItem(
                  toolCallId: toolCallId,
                  toolName: toolName,
                  args: args,
                  textOffset: accumulated.length,
                ),
              );
            }

          case SilentToolCallEvent(:final toolName, :final args):
            // Internal client-tool dispatch — see the matching case in the
            // primary SSE loop above for full rationale.
            if (_isClientExecutedTool(toolName)) {
              _handleClientTool(toolName, args);
            } else {
              debugPrint(
                '[ChatNotifier] silent_tool_call for non-client tool: '
                '$toolName — ignored',
              );
            }

          case SubagentProgressEvent(
            :final toolCallId,
            :final phase,
            :final tool,
            :final preview,
            :final iter,
            :final elapsedMs,
            :final ok,
            :final hits,
          ):
            // Live sub-agent progress on the resume path (constraint #113).
            // Same routing as the primary SSE loop above.
            _appendSubagentProgress(
              assistantId,
              toolCallId,
              SubagentProgressItem(
                phase: phase,
                tool: tool,
                preview: preview,
                iter: iter,
                elapsedMs: elapsedMs,
                ok: ok,
                hits: hits,
              ),
            );

          case ToolResultEvent(:final toolCallId, :final result):
            _updateToolCallResult(assistantId, toolCallId, result);

          case CitationsEvent(:final sources):
            _updateMessageCitations(assistantId, sources);

          case RelatedImagesEvent(:final images):
            _updateMessageRelatedImages(assistantId, images);

          case RelatedVideosEvent(:final videos):
            _updateMessageRelatedVideos(assistantId, videos);

          case GeneratedImageEvent():
            _appendGeneratedImage(assistantId, event);

          case FileEditAppliedEvent(:final toolCallId, :final backupId):
            _attachFileEditBackupId(assistantId, toolCallId, backupId);

          case SupplementAcknowledgedEvent(:final supplementId):
            _markSupplementAcknowledged(supplementId);

          case SupplementFollowupQueuedEvent(:final supplementId, :final text):
            _handleSupplementFollowup(supplementId, text);

          case SupplementRejectedEvent(:final reason, :final message):
            _surfaceSupplementRejected(reason, message);

          case AgentLearnedEvent(
            :final category,
            :final summary,
            :final memKey,
            :final memoryType,
          ):
            _surfaceAgentLearned(category, summary, memKey, memoryType);

          case SkillActivatedEvent(:final skillName):
            _addActivatedSkill(assistantId, skillName);

          case PlanUpdateEvent(:final steps):
            _updatePlanSteps(assistantId, steps);

          case WorkflowStepEvent(
            :final step,
            :final status,
            :final durationMs,
            :final cached,
            :final items,
          ):
            _updateWorkflowStep(
              assistantId,
              step,
              status,
              durationMs,
              cached,
              items,
            );

          case RemoteToolStatusEvent(
            :final toolCallId,
            :final toolName,
            :final status,
            :final ok,
          ):
            _updateRemoteToolStatus(
              assistantId,
              toolCallId,
              toolName,
              status,
              ok,
            );

          case AutoApprovedEvent(
            :final toolName,
            :final decision,
            :final source,
          ):
            debugPrint(
              '[ChatNotifier] resume auto-approved tool=$toolName decision=$decision source=$source',
            );
            _appendAutoApproval(assistantId, event.toItem());

          case UsageEvent(
            :final totalTokens,
            :final requestTokens,
            :final responseTokens,
            :final contextWindow,
            :final isIntermediate,
            :final contextPercentage,
            :final toolRound,
            :final lastRequestInputTokens,
            :final thinkingTokens,
          ):
            if (isIntermediate) {
              state = state.copyWith(
                lastRequestTokens: requestTokens,
                contextWindow: contextWindow ?? state.contextWindow,
                contextPercentage: contextPercentage,
                currentToolRound: toolRound,
              );
            } else {
              pendingUsage = UsageInfo(
                totalTokens: totalTokens,
                requestTokens: requestTokens,
                responseTokens: responseTokens,
                contextWindow: contextWindow,
                lastRequestInputTokens: lastRequestInputTokens,
                thinkingTokens: thinkingTokens,
              );
              state = state.copyWith(
                lastUsageTotalTokens: totalTokens,
                lastRequestTokens: requestTokens,
                lastResponseTokens: responseTokens,
                contextWindow: contextWindow ?? state.contextWindow,
                clearContextPercentage: true,
                clearCurrentToolRound: true,
              );
            }

          case WarnEvent(:final message):
            state = state.copyWith(warning: message);

          case ErrorEvent(:final message, :final code):
            _markPlanInterrupted(assistantId);
            _updateAssistantMessage(
              assistantId,
              accumulated,
              isStreaming: false,
              usage: pendingUsage,
              totalDurationMs: _turnElapsedWatch?.elapsedMilliseconds,
            );
            state = state.copyWith(error: message);
            // Same disconnect + auto-resume logic as _streamResponse.
            _lastErrorTimestamp = DateTime.now();
            if (!cancelToken.isCancelled) {
              cancelToken.cancel('sse_error');
            }
            // content_filter / model_not_found must NOT auto-resume —
            // see _streamResponse.
            if (code == 'content_filter' || code == 'model_not_found') {
              debugPrint(
                '[ChatNotifier] $code on resume — suppressing auto-resume',
              );
            } else {
              _scheduleAutoResume();
            }
            return;

          case InterruptEvent(
            :final interruptType,
            :final threadId,
            :final toolName,
            :final description,
            :final riskLevel,
            :final form,
          ):
            _updateAssistantMessage(
              assistantId,
              accumulated,
              isStreaming: false,
            );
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
            // Mirror _streamResponse: if overlay is active, show auth panel.
            if (_overlayActivatedThisTurn &&
                interruptType == 'tool_authorization' &&
                toolName != null) {
              await FloatingOverlayService.showAuthRequest(
                toolName: toolName,
                description: description ?? '',
                riskLevel: riskLevel ?? 'medium',
              );
              _handleOverlayAuthResponse();
            }
            return;
        }
      }
      if (thinkingAccumulated.isNotEmpty) {
        _updateAssistantThinking(assistantId, thinkingAccumulated);
      }
      _updateAssistantMessage(
        assistantId,
        accumulated,
        isStreaming: false,
        usage: pendingUsage,
        totalDurationMs: _turnElapsedWatch?.elapsedMilliseconds,
      );
      await _persistCurrentConversation();
    } on DioException catch (e) {
      if (CancelToken.isCancel(e) ||
          _cancelledByBackground ||
          _suppressBackgroundCancel) {
        debugPrint(
          '[ChatNotifier] Resume interrupted (cancelled=${CancelToken.isCancel(e)} bg=$_cancelledByBackground suppress=$_suppressBackgroundCancel)',
        );
        _markPlanInterrupted(assistantId);
      } else {
        state = state.copyWith(error: e.message ?? 'Network error');
      }
      if (thinkingAccumulated.isNotEmpty) {
        _updateAssistantThinking(assistantId, thinkingAccumulated);
      }
      _updateAssistantMessage(
        assistantId,
        accumulated,
        isStreaming: false,
        totalDurationMs: _turnElapsedWatch?.elapsedMilliseconds,
      );
      await _persistCurrentConversation();
    } catch (e) {
      if (thinkingAccumulated.isNotEmpty) {
        _updateAssistantThinking(assistantId, thinkingAccumulated);
      }
      _updateAssistantMessage(
        assistantId,
        accumulated,
        isStreaming: false,
        totalDurationMs: _turnElapsedWatch?.elapsedMilliseconds,
      );
      if (!_cancelledByBackground && !_suppressBackgroundCancel) {
        state = state.copyWith(error: e.toString());
      } else {
        _markPlanInterrupted(assistantId);
      }
      await _persistCurrentConversation();
    } finally {
      await _tearDownStreamTurn(
        cancelToken,
        assistantId,
        clearStateFlag: () => state = state.copyWith(isResuming: false),
      );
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

  // ---------------------------------------------------------------------------
  // Shared stream turn teardown
  // ---------------------------------------------------------------------------

  /// Common cleanup executed in the `finally` block of both [sendMessage] and
  /// [respondToInterrupt].  Both methods perform identical teardown; the only
  /// difference is which state flag they clear at the end, which is delegated
  /// to [clearStateFlag].
  ///
  /// Responsibilities (in order):
  /// 1. Release the cancel token if it still belongs to this call.
  /// 2. Capture and reset the "cancelled by background" sentinel.
  /// 3. Determine whether a pending interrupt means the turn is PAUSED.
  /// 4. Finalize any pending tool-call bubbles (only when truly done).
  /// 5. Show the overlay completion panel or hide the overlay service.
  /// 6. Release the screen wake lock.
  /// 7. Invoke [clearStateFlag] to flip `isSending`/`isResuming` to `false`.
  Future<void> _tearDownStreamTurn(
    CancelToken cancelToken,
    String messageId, {
    required void Function() clearStateFlag,
  }) async {
    // Only clear _cancelToken if it still holds the token we created for this
    // call — a concurrent stream start could have already replaced it.
    if (identical(_cancelToken, cancelToken)) _cancelToken = null;
    // Stop the turn-level stopwatch so subsequent reads return the final value.
    _turnElapsedWatch?.stop();
    // Capture before reset so the overlay completion logic below can use it.
    final wasCancelled = _cancelledByBackground;
    _cancelledByBackground = false;
    // A pending interrupt means the turn is PAUSED, not done — respondToInterrupt
    // will continue it.  Preserve the overlay tracking flag across that boundary
    // so that respondToInterrupt's finally block can show the completion status.
    final hasPendingInterrupt = state.pendingInterrupt != null;
    final overlayWasActive = _overlayActivatedThisTurn;
    if (!hasPendingInterrupt) _overlayActivatedThisTurn = false;
    _suppressBackgroundCancel = false;

    // Only finalize pending tool calls when the turn is truly done — a pending
    // interrupt means the tool result will arrive after auth resolves.
    if (!hasPendingInterrupt) {
      _finalizePendingToolCalls(messageId);
    }

    // If the overlay was active and an interrupt is pending, [showAuthRequest]
    // was already called inside the InterruptEvent case; leave it showing.
    // For all other turn endings (success / error / network cancel), show the
    // completion panel so the user sees the outcome while in another app.
    if (overlayWasActive && !hasPendingInterrupt) {
      final isError = state.error != null;
      final (status, summary) = isError
          ? ('error', '执行出错，请返回App查看')
          : wasCancelled
          ? ('interrupted', '任务已中断')
          : ('completed', '任务执行完成');
      await FloatingOverlayService.showCompletion(
        status: status,
        summary: summary,
      );
    } else if (!overlayWasActive && !hasPendingInterrupt) {
      // Overlay was never shown this turn — ensure service is stopped.
      FloatingOverlayService.hideOverlay();
    }
    // When hasPendingInterrupt: overlay is showing auth panel; its lifecycle
    // is managed by the auth flow in respondToInterrupt.

    // OS-level notification when the app is in the background and the turn is
    // truly done (not just paused for interrupt).
    // Also notify on desktop when foreground but task took >30s (user may have
    // switched focus within the same window manager workspace).
    final turnElapsed = _turnElapsedWatch?.elapsed ?? Duration.zero;
    final isDesktopOs = Platform.isMacOS || Platform.isWindows || Platform.isLinux;
    final shouldNotify = !hasPendingInterrupt &&
        (!_isAppInForeground ||
            (isDesktopOs && turnElapsed > const Duration(seconds: 30)));

    if (shouldNotify) {
      try {
        final notifService = ref.read(taskNotificationServiceProvider);
        if (state.error != null) {
          debugPrint('[ChatNotifier] sending task-failed notification (fg=$_isAppInForeground, elapsed=${turnElapsed.inSeconds}s)');
          await notifService.showTaskFailed();
        } else if (!wasCancelled) {
          debugPrint('[ChatNotifier] sending task-completed notification (fg=$_isAppInForeground, elapsed=${turnElapsed.inSeconds}s)');
          await notifService.showTaskCompleted();
        }
      } catch (e) {
        debugPrint('[ChatNotifier] task notification failed: $e');
      }
    } else {
      debugPrint('[ChatNotifier] task notification skipped: foreground=$_isAppInForeground, pendingInterrupt=$hasPendingInterrupt, elapsed=${turnElapsed.inSeconds}s');
    }

    // Release screen wake lock — allow screen to dim again.
    WakelockPlus.disable().catchError((Object e) {
      debugPrint('[ChatNotifier] WakelockPlus.disable failed: $e');
    });

    clearStateFlag();
  }

  // ---------------------------------------------------------------------------
  // Conversation persistence
  // ---------------------------------------------------------------------------

  /// Save current messages to local storage.
  Future<void> _persistCurrentConversation() async {
    final messages = state.messages.where((m) => !m.isStreaming).toList();
    if (messages.isEmpty) return;

    final firstUserMsg = messages.firstWhere(
      (m) => m.isUser,
      orElse: () => messages.first,
    );
    final title = firstUserMsg.content.length > 40
        ? '${firstUserMsg.content.substring(0, 40)}…'
        : firstUserMsg.content;

    final id =
        state.activeConversationId ??
        DateTime.now().microsecondsSinceEpoch.toString();

    final conversation = Conversation(
      id: id,
      title: title,
      messages: messages,
      createdAt: messages.first.createdAt,
      updatedAt: DateTime.now(),
      workspaceId: state.activeWorkspaceId,
    );

    await _convRepo.save(conversation);
    if (await _isLoggedIn()) {
      unawaited(
        _conversationSyncRepo.syncConversation(conversation).catchError((
          error,
        ) {
          debugPrint(
            '[ConversationSync] sync failed for ${conversation.id}: ${_describeSyncError(error)}',
          );
        }),
      );
    }
    state = state.copyWith(
      conversations: _convRepo.loadAll(),
      activeConversationId: id,
    );
  }

  String _describeSyncError(Object error) {
    if (error is DioException) {
      return 'status=${error.response?.statusCode} message=${error.message} body=${error.response?.data}';
    }
    return error.toString();
  }

  List<Map<String, String>> _buildHistory(List<ChatMessage> messages) {
    final priorMessages = messages.length > 2
        ? messages.sublist(0, messages.length - 2)
        : <ChatMessage>[];
    return priorMessages
        .map(
          (m) => {
            'role': m.isUser ? 'user' : 'assistant',
            'content': m.content,
          },
        )
        .toList();
  }

  void _updateAssistantMessage(
    String messageId,
    String content, {
    required bool isStreaming,
    UsageInfo? usage,
    int? totalDurationMs,
  }) {
    final messages = state.messages;
    final index = messages.lastIndexWhere((m) => m.id == messageId);
    if (index == -1) return;
    final updated = List<ChatMessage>.of(messages);
    updated[index] = messages[index].copyWith(
      content: content,
      isStreaming: isStreaming,
      usage: usage,
      totalDurationMs: totalDurationMs,
    );
    state = state.copyWith(messages: updated);
  }

  /// Updates the accumulated thinking/reasoning content on the assistant message.
  /// Called on each ThinkingDeltaEvent (throttled) and once on stream completion.
  void _updateAssistantThinking(String messageId, String thinkingContent) {
    if (thinkingContent.isEmpty) return;
    final messages = state.messages;
    final index = messages.lastIndexWhere((m) => m.id == messageId);
    if (index == -1) return;
    final updated = List<ChatMessage>.of(messages);
    updated[index] = messages[index].copyWith(thinkingContent: thinkingContent);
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

  void _updateToolCallResult(
    String messageId,
    String toolCallId,
    String result,
  ) {
    final messages = state.messages;
    final msgIndex = messages.lastIndexWhere((m) => m.id == messageId);
    if (msgIndex == -1) return;
    final msg = messages[msgIndex];
    final tcIndex = msg.toolCalls.indexWhere(
      (tc) => tc.toolCallId == toolCallId,
    );
    if (tcIndex == -1) return;
    final updatedCalls = List<ToolCallItem>.of(msg.toolCalls);
    updatedCalls[tcIndex] = msg.toolCalls[tcIndex].withResult(result);
    final updated = List<ChatMessage>.of(messages);
    updated[msgIndex] = msg.copyWith(toolCalls: updatedCalls);
    state = state.copyWith(messages: updated);
  }

  void _appendToolCallArgs(
    String messageId,
    String toolCallId,
    String argsDelta,
  ) {
    final messages = state.messages;
    final msgIndex = messages.lastIndexWhere((m) => m.id == messageId);
    if (msgIndex == -1) return;
    final msg = messages[msgIndex];
    final tcIndex = msg.toolCalls.indexWhere(
      (tc) => tc.toolCallId == toolCallId,
    );
    if (tcIndex == -1) return;
    final updatedCalls = List<ToolCallItem>.of(msg.toolCalls);
    updatedCalls[tcIndex] = msg.toolCalls[tcIndex].appendArgs(argsDelta);
    final updated = List<ChatMessage>.of(messages);
    updated[msgIndex] = msg.copyWith(toolCalls: updatedCalls);
    state = state.copyWith(messages: updated);
  }

  /// Append a single sub-agent progress row to the parent
  /// ``spawn_research_subagent`` tool card (constraint #113).
  ///
  /// Silently no-ops when the parent tool call cannot be located, which
  /// happens legitimately if the SSE stream raced ahead of the
  /// orchestrator's ``FunctionToolCallEvent`` (rare) or if a stale
  /// progress packet arrives after the tool already produced its result
  /// (we deliberately keep the card stable once finalized).
  void _appendSubagentProgress(
    String messageId,
    String toolCallId,
    SubagentProgressItem item,
  ) {
    final messages = state.messages;
    final msgIndex = messages.lastIndexWhere((m) => m.id == messageId);
    if (msgIndex == -1) return;
    final msg = messages[msgIndex];
    final tcIndex = msg.toolCalls.indexWhere(
      (tc) => tc.toolCallId == toolCallId,
    );
    if (tcIndex == -1) return;
    final updatedCalls = List<ToolCallItem>.of(msg.toolCalls);
    updatedCalls[tcIndex] = msg.toolCalls[tcIndex].appendProgress(item);
    final updated = List<ChatMessage>.of(messages);
    updated[msgIndex] = msg.copyWith(toolCalls: updatedCalls);
    state = state.copyWith(messages: updated);
  }

  void _appendAutoApproval(String messageId, AutoApprovalItem item) {
    if (item.toolName.isEmpty || item.decision.isEmpty) return;
    final messages = state.messages;
    final msgIndex = messages.lastIndexWhere((m) => m.id == messageId);
    if (msgIndex == -1) return;
    final msg = messages[msgIndex];
    final duplicate = msg.autoApprovals.any(
      (existing) =>
          existing.toolName == item.toolName &&
          existing.decision == item.decision &&
          existing.source == item.source &&
          existing.ts == item.ts,
    );
    if (duplicate) return;
    final updated = List<ChatMessage>.of(messages);
    updated[msgIndex] = msg.copyWith(
      autoApprovals: [...msg.autoApprovals, item],
    );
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

  /// Merges related image items onto the target message, de-duplicating by
  /// [imageUrl].  Called when a ``related_images`` SSE event arrives.
  void _updateMessageRelatedImages(
    String messageId,
    List<RelatedImageItem> images,
  ) {
    final messages = state.messages;
    final index = messages.lastIndexWhere((m) => m.id == messageId);
    if (index == -1) return;
    final msg = messages[index];
    final existing = msg.relatedImages;
    final merged = [
      ...existing,
      ...images.where(
        (img) =>
            img.imageUrl.isNotEmpty &&
            !existing.any((e) => e.imageUrl == img.imageUrl),
      ),
    ];
    final updated = List<ChatMessage>.of(messages);
    updated[index] = msg.copyWith(relatedImages: merged);
    state = state.copyWith(messages: updated);
  }

  /// Merges related video items onto the target message, de-duplicating by
  /// [url].  Called when a ``related_videos`` SSE event arrives.
  void _updateMessageRelatedVideos(
    String messageId,
    List<RelatedVideoItem> videos,
  ) {
    final messages = state.messages;
    final index = messages.lastIndexWhere((m) => m.id == messageId);
    if (index == -1) return;
    final msg = messages[index];
    final existing = msg.relatedVideos;
    final merged = [
      ...existing,
      ...videos.where(
        (vid) => vid.url.isNotEmpty && !existing.any((e) => e.url == vid.url),
      ),
    ];
    final updated = List<ChatMessage>.of(messages);
    updated[index] = msg.copyWith(relatedVideos: merged);
    state = state.copyWith(messages: updated);
  }

  // ──────────────────────────────────────────────────────────────────────
  // In-flight user supplement (constraint #49 / Flutter constraint #19).
  //
  // The user can type clarifying text into the input bar while the agent
  // is still streaming a previous turn.  Two delivery modes:
  //   • steer    — POST /api/v1/chat/{thread_id}/supplement, server
  //                injects a `[USER_SUPPLEMENT]` ModelRequest into the
  //                running Agent.iter() between CallToolsNode iterations.
  //                Acknowledged via `supplement_acknowledged` SSE.
  //   • enqueue  — same POST, but the supplement is held until the
  //                current SSE stream ends, then surfaced via
  //                `supplement_followup_queued` SSE so the client can
  //                auto-send it as a fresh user turn.
  //
  // V1 surfaces five state mutations on the user-bubble:
  //   isSupplement = true                     → `↩ 补充` chip
  //   supplementAcknowledged = true           → `✓ 已采纳` chip (steer)
  //   supplementAutoSent = true               → `↩ 自动续发` badge
  // ──────────────────────────────────────────────────────────────────────

  /// Submits an in-flight supplement to the running stream.  Caller is
  /// responsible for: (a) creating the optimistic user-bubble with
  /// `isSupplement: true`, `supplementMode: <mode>`, and a temporary
  /// `supplementId` placeholder; (b) replacing that placeholder with the
  /// server-issued id once this call returns a `SupplementQueued` result.
  ///
  /// Returns the typed [SupplementResult]; UI surfacing (toast / snackbar)
  /// is handled by the caller via [ref.notify].
  Future<SupplementResult> sendSupplement({
    required String threadId,
    required String text,
    String mode = 'steer',
  }) async {
    final repo = ref.read(supplementRepositoryProvider);
    return repo.sendSupplement(threadId: threadId, text: text, mode: mode);
  }

  /// Renders an optimistic user-bubble carrying the server-issued
  /// supplement metadata.  Called by the UI immediately after a
  /// successful [sendSupplement] returns `SupplementQueued` so the
  /// user sees their text appear in the conversation while the agent
  /// continues streaming the prior turn.  The bubble's `↩ 补充` chip
  /// will gain a `✓ 已采纳` chip when the matching
  /// `supplement_acknowledged` SSE event arrives.
  void renderSupplementBubble({
    required String text,
    required String supplementId,
    required String mode,
  }) {
    final now = DateTime.now();
    final bubble = ChatMessage(
      id: 'supplement_${now.microsecondsSinceEpoch}',
      role: MessageRole.user,
      content: text,
      createdAt: now,
      isSupplement: true,
      supplementId: supplementId,
      supplementMode: mode,
    );
    state = state.copyWith(messages: [...state.messages, bubble]);
    // Persist optimistically so a backgrounding event doesn't lose it.
    if (state.activeConversationId != null) {
      unawaited(_persistCurrentConversation());
    }
  }

  /// Marks the user bubble whose [ChatMessage.supplementId] matches the
  /// server-acknowledged id.  The [mode] / [injectedAtRound] are not
  /// surfaced separately on the bubble — the chip is binary "已采纳".
  void _markSupplementAcknowledged(String supplementId) {
    if (supplementId.isEmpty) return;
    final messages = state.messages;
    final index = messages.indexWhere(
      (m) => m.supplementId == supplementId && !m.supplementAcknowledged,
    );
    if (index == -1) return;
    final updated = List<ChatMessage>.of(messages);
    updated[index] = messages[index].copyWith(supplementAcknowledged: true);
    state = state.copyWith(messages: updated);
  }

  /// Server flushed a queued enqueue-mode supplement after the running
  /// stream ended.  We *do not* mutate the original `mode='enqueue'`
  /// bubble (its `↩ 补充` chip stays); instead we mark it
  /// `supplementAutoSent` for visual continuity, and call [sendMessage]
  /// to start a fresh turn carrying the same text.  The newly-created
  /// bubble carries `isSupplement: false` (it is a normal user turn now)
  /// but `supplementAutoSent: true` so the UI can render an `↩ 自动续发`
  /// badge linking it back to the original enqueue request.
  void _handleSupplementFollowup(String supplementId, String text) {
    if (supplementId.isEmpty || text.isEmpty) return;
    // Mark the original `mode='enqueue'` bubble (if still present) so the
    // user sees the chip transition from "queued" to "sent".
    final messages = state.messages;
    final originIdx = messages.indexWhere(
      (m) => m.supplementId == supplementId,
    );
    if (originIdx != -1 && !messages[originIdx].supplementAutoSent) {
      final updated = List<ChatMessage>.of(messages);
      updated[originIdx] = messages[originIdx].copyWith(
        supplementAutoSent: true,
      );
      state = state.copyWith(messages: updated);
    }
    // Fire the followup as a fresh turn.  We tag the new user bubble via
    // _pendingSupplementFollowupId so sendMessage can stamp
    // `supplementAutoSent: true` on it after creation.
    _pendingSupplementFollowupId = supplementId;
    // Best-effort: any failure inside sendMessage is already user-surfaced
    // by its own error path.  We do not await here so the SSE loop can
    // continue draining other events.
    unawaited(sendMessage(text));
  }

  /// Surfaces a server-side rejection (`supplement_rejected` SSE) as a
  /// user-visible warning.  V1 shows a generic message; the [reason] can
  /// be one of `validation_failed | rate_limited | queue_full |
  /// no_active_stream | internal_error` — the caller may localise based
  /// on this in a future iteration.
  void _surfaceSupplementRejected(String reason, String? message) {
    final text = (message != null && message.isNotEmpty)
        ? message
        : 'Supplement rejected: $reason';
    ref.notify.warning(text);
  }

  /// Accumulates an agent self-learning event into the in-memory panel list.
  /// Called for each [AgentLearnedEvent] received during streaming or resume.
  void _surfaceAgentLearned(
    String category,
    String summary,
    String? memKey,
    String? memoryType,
  ) {
    // Extract skill name from summary for skill_patch / skill_suggestion.
    String? skillName;
    if (category == 'skill_patch' || category == 'skill_suggestion') {
      // Summary often starts with "Skill '<name>': ..." or similar.
      final match = RegExp(r"""['"]([^'"]+)['"]""").firstMatch(summary);
      skillName = match?.group(1);
    }

    final item = AgentLearnedItem(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      category: category,
      summary: summary,
      skillName: skillName,
      memKey: memKey,
      memoryType: memoryType,
    );
    state = state.copyWith(
      agentLearnedItems: [...state.agentLearnedItems, item],
    );
  }

  /// Calls the memory undo endpoint to revert a recently-learned memory,
  /// then marks the item as undone in the panel.
  Future<void> undoAgentLearnedItem(String itemId) async {
    final item = state.agentLearnedItems
        .where((e) => e.id == itemId)
        .firstOrNull;
    if (item == null || item.memKey == null) return;

    final locale = ref.read(localeProvider);
    final l10n = lookupAppLocalizations(locale);
    try {
      final ok = await ref
          .read(chatRepositoryProvider)
          .undoMemory(memKey: item.memKey!, memoryType: item.memoryType);
      if (ok) {
        state = state.copyWith(
          agentLearnedItems: state.agentLearnedItems
              .map((e) => e.id == itemId ? e.copyWith(undone: true) : e)
              .toList(),
        );
        ref.notify.success(l10n.agentLearnedUndoSuccess);
      } else {
        ref.notify.error(l10n.agentLearnedUndoFailed);
      }
    } catch (_) {
      ref.notify.error(l10n.agentLearnedUndoFailed);
    }
  }

  /// Set by [_handleSupplementFollowup] right before it dispatches a
  /// freshly-enqueued supplement as a fresh user turn.  Consumed by
  /// [sendMessage]'s user-bubble creation path so the new bubble can
  /// carry `supplementAutoSent: true`.  Single-shot — cleared after
  /// each use.
  String? _pendingSupplementFollowupId;

  /// target message, de-duplicating by [GeneratedImageItem.imageUrl].
  ///
  /// Mirrors the ``related_images`` merge pattern: a turn may legitimately
  /// emit several events (model called ``generate_image`` more than once),
  /// and re-entry paths (plan-loop continuation, HITL resume, draft
  /// continuation) may re-surface a cache-hit for an image already in the
  /// list — both must end up with at most one entry per URL.
  void _appendGeneratedImage(String messageId, GeneratedImageEvent event) {
    if (event.imageUrl.isEmpty) return;
    final messages = state.messages;
    final index = messages.lastIndexWhere((m) => m.id == messageId);
    if (index == -1) return;
    final msg = messages[index];
    final existing = msg.generatedImages;
    if (existing.any((e) => e.imageUrl == event.imageUrl)) return;
    final merged = [
      ...existing,
      GeneratedImageItem(
        imageUrl: event.imageUrl,
        prompt: event.prompt,
        model: event.model,
        aspectRatio: event.aspectRatio,
        cached: event.cached,
      ),
    ];
    final updated = List<ChatMessage>.of(messages);
    updated[index] = msg.copyWith(generatedImages: merged);
    state = state.copyWith(messages: updated);
  }

  // ── File edit backup / revert ────────────────────────────────────────

  /// Attach a [backupId] from a ``file_edit_applied`` SSE event to the
  /// matching [ToolCallItem] so the UI can render a Revert button.
  void _attachFileEditBackupId(
    String messageId,
    String toolCallId,
    String backupId,
  ) {
    final messages = state.messages;
    final msgIdx = messages.lastIndexWhere((m) => m.id == messageId);
    if (msgIdx == -1) return;
    final msg = messages[msgIdx];
    final tcIdx = msg.toolCalls.indexWhere((tc) => tc.toolCallId == toolCallId);
    if (tcIdx == -1) return;
    final tc = msg.toolCalls[tcIdx];
    if (tc.backupId != null) return; // already attached
    final updatedCalls = List<ToolCallItem>.of(msg.toolCalls);
    updatedCalls[tcIdx] = tc.withBackupId(backupId);
    final updated = List<ChatMessage>.of(messages);
    updated[msgIdx] = msg.copyWith(toolCalls: updatedCalls);
    state = state.copyWith(messages: updated);
    _persistCurrentConversation();
  }

  /// Called from the UI "Revert" button on a ``codebase__edit_file`` tool
  /// card.  Dispatches ``revert_edit`` to [DesktopToolExecutor] and marks
  /// the tool call as reverted.
  Future<bool> revertFileEdit(
    String messageId,
    String toolCallId,
    String backupId,
  ) async {
    try {
      final result = await DesktopToolExecutor.executeCommand('revert_edit', {
        'backup_id': backupId,
      });
      final ok = result['ok'] == true;
      if (!ok) return false;
    } catch (_) {
      return false;
    }

    // Mark the tool call as reverted.
    final messages = state.messages;
    final msgIdx = messages.lastIndexWhere((m) => m.id == messageId);
    if (msgIdx == -1) return true;
    final msg = messages[msgIdx];
    final tcIdx = msg.toolCalls.indexWhere((tc) => tc.toolCallId == toolCallId);
    if (tcIdx == -1) return true;
    final updatedCalls = List<ToolCallItem>.of(msg.toolCalls);
    updatedCalls[tcIdx] = msg.toolCalls[tcIdx].asReverted();
    final updated = List<ChatMessage>.of(messages);
    updated[msgIdx] = msg.copyWith(toolCalls: updatedCalls);
    state = state.copyWith(messages: updated);
    _persistCurrentConversation();
    return true;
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

  /// Merge a single ``workflow_step`` SSE event into the message's
  /// [ChatMessage.workflowSteps] list.  ``started`` creates a new entry;
  /// ``completed`` replaces the matching entry with its finished version.
  ///
  /// [items] carries the optional sanitised payload attached to the
  /// ``completed`` event of supporting steps (currently
  /// ``memory_retrieval``).  Always the latest non-empty list wins so a
  /// later ``completed`` event can populate the bottom-sheet payload
  /// even if the prior ``started`` event arrived without one.
  void _updateWorkflowStep(
    String messageId,
    String step,
    String status,
    int? durationMs,
    bool cached,
    List<RetrievedMemoryItem> items,
  ) {
    final messages = state.messages;
    final index = messages.lastIndexWhere((m) => m.id == messageId);
    if (index == -1) return;

    final current = List<WorkflowStep>.of(messages[index].workflowSteps);
    final existing = current.indexWhere((s) => s.step == step);

    if (status == 'completed' && existing != -1) {
      // Replace the in-progress entry with the completed one.
      current[existing] = current[existing].complete(
        durationMs: durationMs,
        cached: cached,
        items: items.isNotEmpty ? items : null,
      );
    } else if (existing == -1) {
      // New step — add it.
      current.add(
        WorkflowStep(
          step: step,
          status: status,
          durationMs: durationMs,
          cached: cached,
          items: items,
        ),
      );
    } else if (items.isNotEmpty) {
      // Late ``items`` payload arriving on a duplicate ``started`` (rare
      // — server contract sends them only on ``completed``) — still
      // upgrade the entry rather than dropping the data.
      current[existing] = WorkflowStep(
        step: current[existing].step,
        status: current[existing].status,
        durationMs: current[existing].durationMs,
        cached: current[existing].cached,
        items: items,
      );
    }

    final updated = List<ChatMessage>.of(messages);
    updated[index] = messages[index].copyWith(workflowSteps: current);
    state = state.copyWith(messages: updated);
  }

  /// Merges a ``remote_tool_status`` SSE event into the message's
  /// [ChatMessage.remoteToolStatuses] list.  ``started`` adds a new entry;
  /// ``completed`` replaces the matching entry by [toolCallId].
  void _updateRemoteToolStatus(
    String messageId,
    String toolCallId,
    String toolName,
    String status,
    bool? ok,
  ) {
    final messages = state.messages;
    final index = messages.lastIndexWhere((m) => m.id == messageId);
    if (index == -1) return;

    final current = List<RemoteToolStatus>.of(
      messages[index].remoteToolStatuses,
    );
    final existing = current.indexWhere((s) => s.toolCallId == toolCallId);

    if (status == 'completed' && existing != -1) {
      current[existing] = current[existing].complete(ok: ok ?? true);
    } else if (existing == -1) {
      current.add(
        RemoteToolStatus(
          toolCallId: toolCallId,
          toolName: toolName,
          status: status,
          ok: ok,
        ),
      );
    }

    final updated = List<ChatMessage>.of(messages);
    updated[index] = messages[index].copyWith(remoteToolStatuses: current);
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
      if (step.status == PlanStepStatus.running ||
          step.status == PlanStepStatus.evaluating) {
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

  // ── Auto-resume after transient SSE errors ──────────────────────────────

  /// Cooldown period between an SSE error and the next resume attempt.
  ///
  /// The backend needs time to:
  /// 1. Detect that the client disconnected (TCP half-close detection ~100ms).
  /// 2. Run `stream_from_graph`'s finally block to release the thread lock.
  /// 3. Flush the LangGraph checkpoint with the updated plan state.
  ///
  /// 3 seconds covers the worst-case latency with comfortable margin.
  static const _autoResumeCooldown = Duration(seconds: 3);

  /// Maximum number of consecutive auto-resume attempts before giving up
  /// and requiring the user to manually tap "继续执行".
  static const _maxAutoResumeAttempts = 2;

  /// Counter for consecutive auto-resume attempts within the current plan
  /// execution session.  Reset to 0 when a new user message is sent or
  /// the plan completes successfully (any turn that ends without error).
  int _autoResumeAttempts = 0;

  /// Schedules an auto-resume of the current plan if remaining steps exist.
  ///
  /// Guard conditions:
  /// - The plan must have remaining executable steps (pending/interrupted).
  /// - The auto-resume attempt count must be below [_maxAutoResumeAttempts].
  /// - The app must be in the foreground (backgrounded apps should not
  ///   silently retry — the user cannot observe the retry outcome).
  ///
  /// If conditions are met, a [Timer] fires after [_autoResumeCooldown] and
  /// calls [resumePendingPlan].  The timer is cancelled if the user starts a
  /// new message or manually resumes before it fires.
  ///
  /// **Non-plan rate-limit recovery** (Phase 4 of the ModelRetry/429 cascade
  /// fix): when no plan exists but the error is a rate-limit (模型服务请求频率受限),
  /// the last user message is re-sent as a fresh turn after a longer cooldown.
  /// This is limited to 1 attempt to avoid infinite loops.
  void _scheduleAutoResume() {
    _autoResumeTimer?.cancel();
    _autoResumeTimer = null;

    if (_autoResumeAttempts >= _maxAutoResumeAttempts) {
      debugPrint(
        '[ChatNotifier] auto-resume skipped: max attempts reached '
        '($_autoResumeAttempts/$_maxAutoResumeAttempts)',
      );
      return;
    }
    if (!_isAppInForeground) {
      debugPrint('[ChatNotifier] auto-resume skipped: app is in background');
      return;
    }

    _autoResumeAttempts++;

    // ── Non-plan rate-limit recovery ─────────────────────────────
    // When the error is a rate-limit and there's no plan to resume, try
    // re-sending the user's original message as a new turn once.
    if (!hasResumablePlan && _isRateLimitError(state.error)) {
      if (_autoResumeAttempts > 1) {
        debugPrint(
          '[ChatNotifier] rate-limit re-send skipped: already attempted',
        );
        return;
      }
      final lastUserText = _findLastUserMessageText();
      if (lastUserText == null || lastUserText.isEmpty) {
        debugPrint(
          '[ChatNotifier] rate-limit re-send skipped: no user message found',
        );
        return;
      }
      debugPrint(
        '[ChatNotifier] scheduling rate-limit re-send in '
        '${_rateLimitResendCooldown.inSeconds}s',
      );
      _autoResumeTimer = Timer(_rateLimitResendCooldown, () {
        _autoResumeTimer = null;
        if (state.isSending || state.isResuming) return;
        debugPrint('[ChatNotifier] rate-limit re-send firing');
        sendMessage(lastUserText);
      });
      return;
    }

    debugPrint(
      '[ChatNotifier] scheduling auto-resume in '
      '${_autoResumeCooldown.inSeconds}s '
      '(attempt $_autoResumeAttempts/$_maxAutoResumeAttempts)',
    );
    _autoResumeTimer = Timer(_autoResumeCooldown, () {
      _autoResumeTimer = null;
      if (!hasResumablePlan) {
        debugPrint('[ChatNotifier] auto-resume cancelled: no resumable plan');
        return;
      }
      debugPrint('[ChatNotifier] auto-resume firing');
      resumePendingPlan();
    });
  }

  /// Cooldown before re-sending a user message after rate-limit error.
  /// Longer than [_autoResumeCooldown] to give the upstream time to recover.
  static const _rateLimitResendCooldown = Duration(seconds: 10);

  /// Whether the given error string indicates a rate-limit (429) response.
  static bool _isRateLimitError(String? error) {
    if (error == null) return false;
    return error.contains('频率受限') || error.contains('rate limit');
  }

  /// Finds the text of the last user message in the conversation.
  String? _findLastUserMessageText() {
    for (int i = state.messages.length - 1; i >= 0; i--) {
      final msg = state.messages[i];
      if (msg.isUser && msg.content.isNotEmpty) {
        return msg.content;
      }
    }
    return null;
  }

  List<ChatMessage> _normalizeInterruptedPlans(List<ChatMessage> messages) {
    return messages.map((message) {
      if (!message.isAssistant || message.planSteps.isEmpty) return message;

      var changed = false;
      final normalizedSteps = message.planSteps.map((step) {
        if (step.status == PlanStepStatus.running ||
            step.status == PlanStepStatus.evaluating) {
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

  /// Called by the chat page after displaying the accessibility hint SnackBar.
  void clearAccessibilityHint() {
    state = state.copyWith(clearAccessibilityHint: true);
  }

  // ---------------------------------------------------------------------------
  // Tool-call finalization
  // ---------------------------------------------------------------------------

  /// Marks any tool calls without a result as "[terminated]" so the UI can
  /// show a "已终止" indicator instead of an infinite spinner.
  ///
  /// Called in the finally blocks of [_streamResponse] and [respondToInterrupt]
  /// before marking the message as done.
  void _finalizePendingToolCalls(String messageId) {
    final messages = state.messages;
    final msgIndex = messages.lastIndexWhere((m) => m.id == messageId);
    if (msgIndex == -1) return;
    final msg = messages[msgIndex];
    if (msg.toolCalls.every((tc) => tc.hasResult)) return;
    final updatedCalls = msg.toolCalls.map((tc) {
      if (tc.hasResult) return tc;
      return tc.withResult('[terminated]');
    }).toList();
    final updated = List<ChatMessage>.of(messages);
    updated[msgIndex] = msg.copyWith(toolCalls: updatedCalls);
    state = state.copyWith(messages: updated);
  }

  // ---------------------------------------------------------------------------
  // Overlay auth response handling
  // ---------------------------------------------------------------------------

  /// Subscribes to [FloatingOverlayService.onOverlayEvent] and automatically
  /// calls [respondToInterrupt] when the user taps Approve or Deny on the
  /// overlay auth panel.
  ///
  /// The subscription is cancelled when [respondToInterrupt] is called
  /// (either from the overlay or from the main-app auth card), ensuring
  /// exactly-once delivery regardless of which UI the user responds from.
  void _handleOverlayAuthResponse() {
    _overlayAuthSubscription?.cancel();
    _overlayAuthSubscription = FloatingOverlayService.onOverlayEvent.listen(
      (event) {
        if (event['type'] == 'auth_response') {
          final approved = event['approved'] as bool? ?? false;
          // Cancel before calling respondToInterrupt to prevent re-entrancy:
          // respondToInterrupt also cancels this subscription at its start.
          _overlayAuthSubscription?.cancel();
          _overlayAuthSubscription = null;
          // Guard: only respond if the interrupt is still pending (not already
          // handled by the main-app card while the user switched back).
          if (state.pendingInterrupt != null) {
            respondToInterrupt({'approved': approved});
          }
        }
      },
      onError: (Object e) {
        debugPrint('[OverlayAuth] EventChannel error: $e');
        // Clean up the subscription on error; a new one will be set up on the
        // next interrupt so the auth flow can recover cleanly.
        _overlayAuthSubscription?.cancel();
        _overlayAuthSubscription = null;
      },
    );
  }

  // ---------------------------------------------------------------------------
  // Client-side tool execution
  //
  // Some tools are executed natively by the Flutter client rather than (only)
  // by the server.  The server still emits a tool_call SSE event so the UI
  // renders the tool-call card, but the client simultaneously performs the
  // matching native action — no user tap required.
  //
  // Tool namespace    Execution category
  // ─────────────────────────────────────────────────────────────────
  //   client__        Fire-and-forget URL / deep-link launchers.
  //                   No result is sent back to the agent.
  //   android__       Bidirectional AccessibilityService commands.
  //                   Result is POSTed back to /api/v1/chat/client-tool-result
  //                   so the suspended Python Future can resolve.
  // ---------------------------------------------------------------------------

  /// Returns true when [toolName] identifies a tool that this client must
  /// execute natively, as opposed to pure server-side tools that are only
  /// displayed in the chat UI.
  ///
  /// Centralising the prefix check here means the two SSE stream loops never
  /// need to know about individual namespaces — only this method does.  Adding
  /// a future platform (e.g. `ios__`) requires a single line change here.
  static bool _isClientExecutedTool(String toolName) =>
      toolName.startsWith('client__') ||
      toolName.startsWith('android__') ||
      toolName.startsWith('desktop__') ||
      toolName.startsWith('codebase__') || // Developer Agent code tools
      toolName.startsWith('workspace__') || // Active-Workspace file tools
      toolName.startsWith('lm_'); // local MCP tools (routed to PC worker)

  /// Routes a client-executed tool to its native handler.
  /// Called fire-and-forget from the SSE stream loop; errors are logged.
  Future<void> _handleClientTool(String toolName, String args) async {
    try {
      final decoded = jsonDecode(args) as Map<String, dynamic>;
      if (toolName == 'client__launch_url') {
        // Raise the flag *before* launching so the OS-level paused lifecycle
        // event (fired when the user switches to the target app) does not
        // kill the ongoing SSE stream.  Cleared on next resume.
        _suppressBackgroundCancel = true;
        // Show the overlay BEFORE launching the external app so it is
        // visible immediately when the app goes to the background.
        final supported = await FloatingOverlayService.isOverlaySupported();
        if (supported) {
          await FloatingOverlayService.showOverlay();
          FloatingOverlayService.updateStatus('正在打开外部应用…');
        }
        _handleLaunchUrl(decoded);
        // Fall back to PiP if the overlay permission has not been granted.
        if (!supported) {
          PipService.enterPipMode();
        }
      } else if (toolName.startsWith('android__')) {
        // Serial queue: capture current tail before advancing it so the new
        // closure waits for exactly the call that preceded it.
        final prev = _androidToolQueue;
        _androidToolQueue = Future(() async {
          try {
            await prev;
          } catch (_) {} // absorb previous error; queue must continue
          await _handleAndroidTool(toolName, decoded);
        });
      } else if (toolName.startsWith('desktop__')) {
        // Desktop tools follow the same serial-queue pattern as Android tools:
        // the cloud agent suspends (asyncio.Future) until the client POSTs the
        // result back to /api/v1/chat/client-tool-result.
        final prev = _desktopToolQueue;
        _desktopToolQueue = Future(() async {
          try {
            await prev;
          } catch (_) {}
          await _handleDesktopTool(toolName, decoded);
        });
      } else if (toolName.startsWith('codebase__')) {
        // Codebase tools (Developer Agent Phase 2) follow the same dispatch
        // pattern as desktop tools — they are executed by the desktop executor
        // and the result is POSTed back to the Python agent.
        final prev = _desktopToolQueue;
        _desktopToolQueue = Future(() async {
          try {
            await prev;
          } catch (_) {}
          await _handleCodebaseTool(toolName, decoded);
        });
      } else if (toolName.startsWith('workspace__')) {
        // Surface-agnostic Workspace file tools.  Resolve the target
        // ``WorkspaceFileService`` from the active workspace and execute via
        // ``dart:io`` (Android sandbox) or ``DesktopToolExecutor`` (desktop /
        // remote PC).  Reuse the desktop serial queue so workspace ops on a
        // PC surface don't interleave with desktop__ ops sharing the same
        // executor.
        final prev = _desktopToolQueue;
        _desktopToolQueue = Future(() async {
          try {
            await prev;
          } catch (_) {}
          await _handleWorkspaceTool(toolName, decoded);
        });
      } else if (toolName.startsWith('lm_')) {
        // Local MCP tools are handled by the PC desktop worker service via
        // its own SSE channel (mcp_tool_request event).  The Python server
        // never sends a tool_call SSE for lm_ tools to the mobile client, so
        // this branch is only reached when the mobile client is the desktop
        // worker itself.  Reuse the desktop serial queue for ordering.
        final prev = _desktopToolQueue;
        _desktopToolQueue = Future(() async {
          try {
            await prev;
          } catch (_) {}
          await _handleLocalMcpTool(toolName, decoded);
        });
      }
    } catch (e) {
      debugPrint('[ClientTool] Failed to handle $toolName: $e');
    }
  }

  /// Execute an Android accessibility command and return the result to Python.
  ///
  /// The method is async but called fire-and-forget.  On completion it POSTs
  /// the result to ``/api/v1/chat/client-tool-result`` so the suspended Python
  /// tool function can resume.
  ///
  /// If the accessibility service is not enabled, the method still posts a
  /// structured error so the LLM can inform the user.
  Future<void> _handleAndroidTool(
    String toolName,
    Map<String, dynamic> args,
  ) async {
    final threadId = state.activeConversationId;
    if (threadId == null) {
      debugPrint('[AndroidTool] No active thread_id — cannot post result');
      return;
    }

    // Executing an android__ command means the agent is actively controlling
    // another app via AccessibilityService.  Prevent the background lifecycle
    // handler from killing the SSE stream while the command is in flight.
    _suppressBackgroundCancel = true;

    // Derive the accessibility command from the SSE tool name.
    // android__tap → "tap", android__get_screen_text → "get_screen_text"
    final command = toolName.replaceFirst('android__', '');

    // Show the floating overlay so the user can follow what the agent is doing
    // while another app is in the foreground.  Two conditions must both be met:
    //   1. Overlay permission is granted.
    //   2. The app is already in the background (!_isAppInForeground), OR the
    //      command is 'launch_app' which is about to take the app to the
    //      background — we must show the overlay BEFORE calling executeCommand
    //      so it is visible the instant the other app appears.
    //
    // When the user is actively looking at our chat UI (_isAppInForeground ==
    // true) and the agent runs any other android__ tool (e.g. get_screen_text,
    // screenshot), the overlay must NOT appear — it would float on top of the
    // chat page, which is jarring and confusing.
    final overlayLabel = _commandLabel(command);
    final overlaySupported = await FloatingOverlayService.isOverlaySupported();
    final shouldShowOverlay =
        overlaySupported && (!_isAppInForeground || command == 'launch_app');
    if (shouldShowOverlay) {
      await FloatingOverlayService.showOverlay();
      FloatingOverlayService.updateStatus(overlayLabel);
      // Mark that the overlay is active this turn so that the finally block
      // and any subsequent InterruptEvent handlers can show overlay UI.
      _overlayActivatedThisTurn = true;
    } else if (command == 'launch_app' && !overlaySupported) {
      // PiP fallback only for launch_app (other commands stay in our app).
      PipService.enterPipMode();
    }

    Map<String, dynamic> result;
    try {
      result = await AndroidAccessibilityService.executeCommand(command, args)
          .timeout(
            const Duration(seconds: 30),
            onTimeout: () {
              debugPrint('[AndroidTool] $command timed out after 30s');
              return {'ok': false, 'data': null, 'error': 'tool_timeout'};
            },
          );
    } catch (e) {
      result = {'ok': false, 'data': null, 'error': e.toString()};
      debugPrint('[AndroidTool] executeCommand($command) threw: $e');
    }

    // POST the result back to the Python agent, regardless of success/failure.
    try {
      final repo = ref.read(clientResultRepositoryProvider);
      await repo.submitClientToolResult(threadId: threadId, result: result);
      debugPrint('[AndroidTool] $command → ok=${result['ok']} posted to agent');
    } catch (e) {
      // Non-fatal: the Python-side Future will time out and the LLM will
      // receive a ModelRetry instead of a hard crash.
      debugPrint('[AndroidTool] Failed to post result for $command: $e');
    }

    // Surface a native prompt when the service is not enabled so the user
    // has a one-tap path to fix the problem without reading the LLM reply.
    if (result['error'] == 'accessibility_not_enabled') {
      state = state.copyWith(accessibilityServiceNeeded: true);
    }
  }

  /// Returns a human-readable Chinese label for an android__ command name.
  static String _commandLabel(String command) {
    return switch (command) {
      'tap' => '正在点击…',
      'swipe' => '正在滑动…',
      'type_text' => '正在输入文字…',
      'press_key' => '正在按键…',
      'get_screen_text' => '正在读取屏幕…',
      'find_and_tap' => '正在查找并点击…',
      'launch_app' => '正在启动应用…',
      'screenshot' => '正在截图分析…',
      _ => '执行中：$command',
    };
  }

  // ── Desktop tool dispatch ──────────────────────────────────────────────

  /// Executes a ``desktop__`` tool locally and POSTs the result back to the
  /// cloud agent, which is blocking on an ``asyncio.Future`` keyed by
  /// ``thread_id``.
  ///
  /// The flow mirrors [_handleAndroidTool] exactly:
  ///   1. Extract the sub-command from the SSE tool name
  ///      (``desktop__read_file`` → ``read_file``).
  ///   2. Delegate to [DesktopToolExecutor.executeCommand] which performs the
  ///      operation using ``dart:io`` and returns a result map.
  ///   3. POST the result to ``/api/v1/chat/client-tool-result`` so the
  ///      Python ``asyncio.Future`` resolves and the LLM receives the output.
  Future<void> _handleDesktopTool(
    String toolName,
    Map<String, dynamic> args,
  ) async {
    final threadId = state.activeConversationId;
    if (threadId == null) {
      debugPrint('[DesktopTool] No active thread_id — cannot post result');
      return;
    }

    final command = toolName.replaceFirst('desktop__', '');
    debugPrint('[DesktopTool] Dispatching: $command');

    Map<String, dynamic> result;
    try {
      result = await DesktopToolExecutor.executeCommand(command, args);
    } catch (e) {
      result = {'ok': false, 'data': null, 'error': e.toString()};
      debugPrint('[DesktopTool] executeCommand($command) threw: $e');
    }

    // POST the result back to the Python agent.
    try {
      final repo = ref.read(clientResultRepositoryProvider);
      await repo.submitClientToolResult(threadId: threadId, result: result);
      debugPrint('[DesktopTool] $command → ok=${result['ok']} posted to agent');
    } catch (e) {
      debugPrint('[DesktopTool] Failed to post result for $command: $e');
    }
  }

  /// Handles a codebase__ tool call by stripping the prefix and dispatching
  /// to [DesktopToolExecutor].
  ///
  /// Codebase tools (Developer Agent Phase 2) are code search & editing
  /// primitives executed on the connected desktop.  They share the same
  /// result-posting pattern as desktop__ tools.
  Future<void> _handleCodebaseTool(
    String toolName,
    Map<String, dynamic> args,
  ) async {
    final threadId = state.activeConversationId;
    if (threadId == null) {
      debugPrint('[CodebaseTool] No active thread_id — cannot post result');
      return;
    }

    final command = toolName.replaceFirst('codebase__', '');
    debugPrint('[CodebaseTool] Dispatching: $command');

    Map<String, dynamic> result;
    try {
      result = await DesktopToolExecutor.executeCommand(command, args);
    } catch (e) {
      result = {'ok': false, 'data': null, 'error': e.toString()};
      debugPrint('[CodebaseTool] executeCommand($command) threw: $e');
    }

    // POST the result back to the Python agent.
    try {
      final repo = ref.read(clientResultRepositoryProvider);
      await repo.submitClientToolResult(threadId: threadId, result: result);
      debugPrint(
        '[CodebaseTool] $command → ok=${result['ok']} posted to agent',
      );
    } catch (e) {
      debugPrint('[CodebaseTool] Failed to post result for $command: $e');
    }
  }

  /// Handles a `workspace__*` tool call against the **active workspace** the
  /// user picked for this conversation.
  ///
  /// Resolves the appropriate [WorkspaceFileService] (Android sandbox / desktop
  /// filesystem) from [workspaceFileServiceProvider] and translates the
  /// command + raw path arguments to the service's typed methods.  Paths in
  /// the agent's request are interpreted relative to the workspace's first
  /// declared root when not absolute, then validated by the service.  The
  /// result envelope mirrors `DesktopToolExecutor.executeCommand` so the
  /// Python agent's existing `_check_result` logic works unchanged.
  ///
  /// Errors collapse to `{ok: false, error: "..."}` — the Python tool body
  /// raises ``ModelRetry`` on non-ok results, so the model can reason about
  /// the failure and either retry or surface it to the user.
  Future<void> _handleWorkspaceTool(
    String toolName,
    Map<String, dynamic> args,
  ) async {
    final threadId = state.activeConversationId;
    if (threadId == null) {
      debugPrint('[WorkspaceTool] No active thread_id — cannot post result');
      return;
    }
    final command = toolName.replaceFirst('workspace__', '');
    debugPrint('[WorkspaceTool] Dispatching: $command');

    Map<String, dynamic> result;
    try {
      result = await _executeWorkspaceCommand(command, args);
    } catch (e) {
      result = {'ok': false, 'data': null, 'error': e.toString()};
      debugPrint('[WorkspaceTool] $command threw: $e');
    }

    try {
      final repo = ref.read(clientResultRepositoryProvider);
      await repo.submitClientToolResult(threadId: threadId, result: result);
      debugPrint('[WorkspaceTool] $command → ok=${result['ok']} posted');
    } catch (e) {
      debugPrint('[WorkspaceTool] Failed to post result for $command: $e');
    }
  }

  /// Resolves the active workspace + service and runs [command] against it.
  ///
  /// Pure business logic — kept separate from the SSE result-posting glue in
  /// [_handleWorkspaceTool] so it can be unit-tested with a mock service.
  Future<Map<String, dynamic>> _executeWorkspaceCommand(
    String command,
    Map<String, dynamic> args,
  ) async {
    final activeId = state.activeWorkspaceId;
    if (activeId == null) {
      return {
        'ok': false,
        'data': null,
        'error': 'workspace_not_found',
      };
    }
    final wsState = ref.read(workspaceNotifierProvider);
    Workspace? ws;
    for (final candidate in wsState.workspaces) {
      if (candidate.id == activeId) {
        ws = candidate;
        break;
      }
    }
    if (ws == null) {
      return {'ok': false, 'data': null, 'error': 'workspace_not_found'};
    }

    final service = ref.read(workspaceFileServiceProvider(ws));
    if (!service.supportsBrowsing) {
      return {
        'ok': false,
        'data': null,
        'error': 'workspace browsing is not supported on this surface',
      };
    }

    final root = ws.rootPaths.isNotEmpty ? ws.rootPaths.first : '';
    String resolvePath(String? rawPath) {
      final raw = (rawPath ?? '').trim();
      if (raw.isEmpty) return root;
      if (raw.startsWith('/') || raw.contains(':\\')) return raw;
      if (root.isEmpty) return raw;
      return raw.startsWith(root.endsWith('/') ? '' : '/')
          ? '$root$raw'
          : '$root/$raw';
    }

    try {
      switch (command) {
        case 'list_files':
          final entries =
              await service.list(resolvePath(args['path'] as String?));
          return {
            'ok': true,
            'data': entries
                .map((e) => {
                      'name': e.name,
                      'path': e.path,
                      'is_dir': e.isDirectory,
                      if (e.sizeBytes != null) 'size': e.sizeBytes,
                      if (e.modified != null)
                        'modified': e.modified!.toIso8601String(),
                    })
                .toList(growable: false),
            'error': null,
          };
        case 'read_file':
          final path = resolvePath(args['path'] as String?);
          final maxBytes = (args['max_bytes'] as num?)?.toInt() ?? 200000;
          final text = await service.readFile(path, maxBytes: maxBytes);
          return {'ok': true, 'data': text, 'error': null};
        case 'write_file':
          final path = resolvePath(args['path'] as String?);
          final content = (args['content'] as String?) ?? '';
          final createParents = args['create_parents'] as bool? ?? true;
          await service.writeFile(
            path,
            content,
            createParents: createParents,
          );
          return {
            'ok': true,
            'data': 'wrote ${content.length} chars',
            'error': null,
          };
        case 'create_directory':
          final path = resolvePath(args['path'] as String?);
          final parent = _dirOf(path);
          final name = path
              .substring(parent.length)
              .replaceAll(RegExp(r'^[\\/]+'), '');
          if (name.isEmpty) {
            return {'ok': false, 'data': null, 'error': 'empty directory name'};
          }
          await service.createDirectory(parent, name);
          return {'ok': true, 'data': 'created', 'error': null};
        case 'move_file':
          final src = resolvePath(args['source'] as String?);
          final dst = resolvePath(args['destination'] as String?);
          final dstParent = _dirOf(dst);
          final newName = dst
              .substring(dstParent.length)
              .replaceAll(RegExp(r'^[\\/]+'), '');
          if (_dirOf(src) == dstParent) {
            await service.rename(src, newName);
          } else if (ws.platformKind.isAndroid) {
            // Android service exposes only same-folder rename.  Cross-folder
            // moves are realised as copy + delete inside the sandbox; both
            // legs are validated by the service's internal _validate guard.
            await service.importFiles(dstParent, <String>[src]);
            await service.delete(src);
          } else {
            await service.rename(src, newName);
          }
          return {'ok': true, 'data': 'moved', 'error': null};
        case 'delete_file':
          final path = resolvePath(args['path'] as String?);
          final recursive = args['recursive'] as bool? ?? false;
          await service.delete(path, recursive: recursive);
          return {'ok': true, 'data': 'deleted', 'error': null};
        case 'file_info':
          final path = resolvePath(args['path'] as String?);
          final entry = await service.info(path);
          if (entry == null) {
            return {
              'ok': true,
              'data': {'path': path, 'exists': false},
              'error': null,
            };
          }
          return {
            'ok': true,
            'data': {
              'path': entry.path,
              'exists': true,
              'is_dir': entry.isDirectory,
              if (entry.sizeBytes != null) 'size': entry.sizeBytes,
              if (entry.modified != null)
                'modified': entry.modified!.toIso8601String(),
            },
            'error': null,
          };
        default:
          return {
            'ok': false,
            'data': null,
            'error': 'unknown workspace command: $command',
          };
      }
    } on WorkspaceFileException catch (e) {
      return {'ok': false, 'data': null, 'error': e.message};
    } on Object catch (e) {
      return {'ok': false, 'data': null, 'error': e.toString()};
    }
  }

  static String _dirOf(String path) {
    final idx = path.lastIndexOf(RegExp(r'[\\/]'));
    if (idx <= 0) return path;
    return path.substring(0, idx);
  }


  /// Handles a local MCP `lm_*` tool call when the chat notifier is running
  /// on the same desktop PC as the worker service.
  ///
  /// In normal operation the Python server sends `mcp_tool_request` events
  /// directly over the DesktopWorkerService SSE channel, so this handler is
  /// only triggered if the mobile client somehow receives a `tool_call` for an
  /// `lm_` tool (e.g. during development or fallback paths).
  Future<void> _handleLocalMcpTool(
    String lmToolName,
    Map<String, dynamic> args,
  ) async {
    final threadId = state.activeConversationId;
    if (threadId == null) {
      debugPrint('[LocalMcpTool] No active thread_id — cannot post result');
      return;
    }

    debugPrint('[LocalMcpTool] Routing via DesktopWorkerService: $lmToolName');

    // The actual execution is done by DesktopWorkerService._runMcpAndReport,
    // which is triggered by the mcp_tool_request SSE event.  If we are here
    // it means the event was received on the chat SSE stream instead — just
    // delegate to the worker service's execution logic through LocalMcpManager.
    Map<String, dynamic> result;
    try {
      // Parse lm_{id6}_{toolName} back to server / tool.
      final prefix = lmToolName.startsWith('lm_')
          ? lmToolName.substring(3)
          : lmToolName;
      final underscoreIdx = prefix.indexOf('_');
      if (underscoreIdx < 0) throw StateError('Invalid lm_ tool: $lmToolName');
      final serverIdShort = prefix.substring(0, underscoreIdx);
      final originalToolName = prefix.substring(underscoreIdx + 1);

      final manager = ref.read(localMcpManagerProvider);
      final allTools = manager.getAvailableTools();
      final match = allTools.firstWhere(
        (t) =>
            t.serverId.substring(
                  0,
                  serverIdShort.length.clamp(0, t.serverId.length),
                ) ==
                serverIdShort &&
            t.toolName == originalToolName,
        orElse: () => throw StateError('MCP tool not found: $lmToolName'),
      );

      final rawResult = await manager.callTool(
        match.serverId,
        match.toolName,
        args,
      );
      result = {'ok': true, 'data': rawResult, 'error': null};
    } catch (e) {
      result = {'ok': false, 'data': null, 'error': e.toString()};
      debugPrint('[LocalMcpTool] $lmToolName threw: $e');
    }

    try {
      final repo = ref.read(clientResultRepositoryProvider);
      await repo.submitClientToolResult(threadId: threadId, result: result);
      debugPrint('[LocalMcpTool] $lmToolName → ok=${result['ok']} posted');
    } catch (e) {
      debugPrint('[LocalMcpTool] Failed to post result: $e');
    }
  }

  /// Returns a human-readable Chinese label for a desktop__ command name.
  static String _commandLabelDesktop(String command) {
    return switch (command) {
      'read_file' => '正在读取文件…',
      'write_file' => '正在写入文件…',
      'list_files' => '正在列出文件…',
      'search_files' => '正在搜索文件…',
      'create_directory' => '正在创建目录…',
      'move_file' => '正在移动文件…',
      'delete_file' => '正在删除文件…',
      'file_info' => '正在获取文件信息…',
      'run_command' => '正在执行命令…',
      'run_script' => '正在执行脚本…',
      _ => '桌面操作：$command',
    };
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
  ///
  /// Only URLs whose scheme is in [_allowedLaunchSchemes] are launched.
  /// Any other scheme (e.g. `javascript:`, `data:`, `file:`) is silently
  /// rejected to prevent a malicious LLM response from triggering dangerous
  /// device actions via URL-scheme exploitation.
  Future<void> _handleLaunchUrl(Map<String, dynamic> args) async {
    final iosUrl = (args['ios_url'] as String?) ?? '';
    final androidUrl = (args['android_url'] as String?) ?? iosUrl;
    final fallbackUrl = args['fallback_url'] as String?;
    final label = (args['label'] as String?) ?? iosUrl;

    final rawUrl = (Platform.isIOS || Platform.isMacOS) ? iosUrl : androidUrl;
    if (rawUrl.isEmpty) {
      debugPrint('[ClientTool] launch_url: no url provided');
      return;
    }

    Future<bool> tryLaunch(String raw) async {
      final uri = Uri.tryParse(raw);
      if (uri == null) return false;
      // Allowlist check: reject schemes that are not on the safe list.
      // This prevents prompt-injected `javascript:`, `data:`, or `file:` URLs
      // from executing on the device.
      if (!_allowedLaunchSchemes.contains(uri.scheme.toLowerCase())) {
        debugPrint(
          '[ClientTool] launch_url: rejected scheme "${uri.scheme}" for $raw',
        );
        return false;
      }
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
    List<ChatAttachment> attachments,
  ) {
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
