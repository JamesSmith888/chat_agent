import 'dart:async';
import 'dart:io';
import 'dart:math' show min;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/gestures.dart'
    show PointerScrollEvent, PointerSignalEvent;
import 'package:flutter/rendering.dart' show ScrollDirection;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mime/mime.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/locale/locale_provider.dart';
import '../../../../core/notifications/app_notifier.dart';
import '../../../../core/responsive/breakpoints.dart';
import '../../../../core/theme/app_animation.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/services/tool_display_registry.dart';
import '../../../../core/widgets/app_markdown.dart';
import '../../../../core/widgets/markdown_image.dart';
import '../../../auth/data/auth_repository.dart';
import '../../../apiconfig/data/apiconfig_repository.dart';
import '../../../apiconfig/data/model_list_repository.dart';
import '../../../apiconfig/domain/model_info.dart';
import '../../../apiconfig/domain/user_api_config.dart';
import '../widgets/generated_images_gallery.dart';
import '../../../apiconfig/presentation/apiconfig_notifier.dart';
import '../../../apiconfig/presentation/widgets/capability_badges.dart';
import '../../data/supplement_repository.dart';
import '../../domain/chat_message.dart';
import '../chat_notifier.dart';
import '../../../workspace/presentation/workspace_notifier.dart';
import '../../../workspace/presentation/workspace_picker_sheet.dart';
import '../../../skills/domain/user_skill.dart';
import '../../../skills/presentation/skill_notifier.dart';
import '../widgets/clarification_form.dart';
import '../widgets/suggestion_chips_bar.dart';
import '../widgets/tool_auth_card.dart';
import '../widgets/conversation_sidebar.dart';
import '../widgets/file_artifact_strip.dart';
import '../../../subscriptions/presentation/subscription_notifier.dart';
import '../../../../core/services/android_accessibility_service.dart';
import '../../../../core/services/clipboard_image_reader.dart';
import '../../../../core/services/desktop_tool_executor.dart';
import '../../../../core/services/floating_overlay_service.dart';
import '../../../../core/services/worker_activity.dart';
import '../../../../core/services/worker_activity_notifier.dart';
import '../../../remote_devices/data/device_auth_repository.dart';
import '../../../remote_devices/data/remote_device_repository.dart';
import '../../../remote_devices/domain/remote_device.dart';
import '../../../remote_devices/presentation/widgets/remote_agent_observer_panel.dart';
// ---------------------------------------------------------------------------
// Page
// ---------------------------------------------------------------------------

class ChatPage extends ConsumerStatefulWidget {
  const ChatPage({super.key});

  @override
  ConsumerState<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends ConsumerState<ChatPage> {
  final _inputController = TextEditingController();
  final _scrollController = ScrollController();
  final _focusNode = FocusNode();
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  String? _editingMessageId;
  final List<ChatAttachment> _pendingAttachments = [];
  bool _bannerDismissed = false;

  /// Smart auto-scroll: follows LLM output unless the user scrolled up.
  bool _autoScroll = true;
  static const double _autoScrollThreshold = 80.0;

  /// Timestamp of the most recent user-initiated scroll gesture. Used to
  /// debounce [_checkReEnableAutoScroll] so a momentum settle that lands
  /// near the bottom right after the user takes control does not
  /// immediately re-engage auto-follow against their intent.
  DateTime? _lastUserScrollAt;
  static const Duration _userScrollDebounce = AppDuration.slow;

  /// ID of the assistant message whose plan bar the user has dismissed.
  /// Reset whenever the active conversation changes so the bar shows again
  /// for new conversations.
  String? _dismissedPlanMessageId;
  String? _lastSeenConversationId;

  /// Retry counter for transient active-config fetch failures (e.g., server
  /// not yet ready immediately after `flutter run --profile`).
  int _activeConfigRetries = 0;

  // ---------- Voice input ----------
  SpeechToText? _speech;
  bool _isListening = false;
  // Tracks whether the engine has transitioned to the active 'listening' state.
  // On Android the platform first fires 'notListening' before 'listening', so
  // we must ignore early terminal statuses to avoid a false reset.
  bool _listenSessionActive = false;

  @override
  void initState() {
    super.initState();
  }

  /// Re-enables [_autoScroll] when the scroll position is within
  /// [_autoScrollThreshold] of the bottom.
  ///
  /// Safe to call at any time — no-ops when already enabled or when the
  /// position is far from the bottom.
  void _checkReEnableAutoScroll() {
    if (_autoScroll || !_scrollController.hasClients) return;
    // Debounce: ignore re-enable attempts that fire too soon after the
    // user actively grabbed control (typical 200–500 ms momentum settle).
    final last = _lastUserScrollAt;
    if (last != null && DateTime.now().difference(last) < _userScrollDebounce) {
      return;
    }
    final pos = _scrollController.position;
    if ((pos.maxScrollExtent - pos.pixels) < _autoScrollThreshold) {
      debugPrint(
        '[AutoScroll] RE-ENABLED (near bottom, '
        'gap=${(pos.maxScrollExtent - pos.pixels).toStringAsFixed(1)})',
      );
      setState(() => _autoScroll = true);
    }
  }

  /// Called when a desktop pointer-signal (mouse wheel / trackpad scroll)
  /// is detected over the message list area.
  void _onPointerSignal(PointerSignalEvent event) {
    if (event is PointerScrollEvent) {
      _lastUserScrollAt = DateTime.now();
      if (_autoScroll) {
        debugPrint('[AutoScroll] DISABLED by PointerScrollEvent');
        setState(() => _autoScroll = false);
      }
      // After the framework processes the scroll, re-enable if the
      // viewport is still at the bottom (e.g. user scrolled down while
      // already at the bottom edge).
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _checkReEnableAutoScroll();
      });
    }
  }

  @override
  void dispose() {
    // cancel() immediately stops the listen session and releases the native
    // microphone handle / platform speech-recognition resources.  stop() only
    // ends the session gracefully (and is a no-op when not listening).
    _speech?.cancel();
    _inputController.dispose();
    _scrollController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  // ---------- Voice input ----------

  Future<void> _toggleVoiceInput() async {
    final l10n = AppLocalizations.of(context)!;

    // Tapping while active: stop the current session immediately.
    if (_isListening) {
      await _speech?.stop();
      if (mounted) {
        setState(() {
          _isListening = false;
          _listenSessionActive = false;
        });
      }
      return;
    }

    // Optimistic state update — gives immediate visual feedback while the
    // async initialisation and permission request happen in the background.
    setState(() => _isListening = true);

    try {
      // Lazy init: only on first use (avoids premature permission prompts).
      // If a previous init failed, _speech is left null so we retry here.
      if (_speech == null) {
        final instance = SpeechToText();
        final available = await instance.initialize(
          onError: (_) {
            if (mounted) {
              setState(() {
                _isListening = false;
                _listenSessionActive = false;
              });
            }
          },
          onStatus: (status) {
            if (!mounted) return;
            if (status == SpeechToText.listeningStatus) {
              // Engine confirmed active — gate is now open for terminal statuses.
              setState(() => _listenSessionActive = true);
            } else if (_listenSessionActive &&
                (status == SpeechToText.doneStatus ||
                    status == SpeechToText.notListeningStatus)) {
              // Only reset once we know a real session was established.
              // This filters out the spurious 'notListening' Android fires
              // during startup, before the engine transitions to 'listening'.
              setState(() {
                _isListening = false;
                _listenSessionActive = false;
              });
            }
          },
        );
        if (!mounted) return;
        if (!available) {
          // Permissions denied or STT not available — inform user and clean up.
          // Don't cache the failed instance: next tap will retry init so the
          // user can grant microphone permission in Settings and try again.
          ref.notify.warning(l10n.voiceInputNotAvailable);
          setState(() => _isListening = false);
          return;
        }
        _speech = instance;
      }

      // Reset the session gate before each new listen call.
      _listenSessionActive = false;

      await _speech!.listen(
        onResult: (result) {
          if (!mounted) return;
          _inputController.text = result.recognizedWords;
          if (result.finalResult) {
            _inputController.selection = TextSelection.fromPosition(
              TextPosition(offset: _inputController.text.length),
            );
            setState(() {
              _isListening = false;
              _listenSessionActive = false;
            });
          }
        },
        localeId: _resolveLocaleId(),
        listenFor: const Duration(seconds: 30),
        pauseFor: const Duration(seconds: 3),
        listenOptions: SpeechListenOptions(cancelOnError: true),
      );
      // Note: do NOT check _speech.isListening here. isListening is driven by
      // the platform status callbacks which are dispatched asynchronously after
      // listen() returns. Checking it immediately always returns false and
      // would incorrectly cancel the session that is still starting up.
    } catch (_) {
      if (mounted) {
        setState(() {
          _isListening = false;
          _listenSessionActive = false;
        });
        ref.notify.error(l10n.voiceInputError);
      }
    }
  }

  /// Maps the current app locale to a BCP 47 locale ID for the STT engine.
  String? _resolveLocaleId() {
    final langCode = ref.read(localeProvider).languageCode;
    return switch (langCode) {
      'zh' => 'zh_CN',
      'en' => 'en_US',
      _ => null,
    };
  }

  void _addAttachments(List<ChatAttachment> attachments) {
    var skipped = 0;
    setState(() {
      for (final a in attachments) {
        if (_pendingAttachments.length >=
            ChatAttachmentLimits.maxAttachmentCount) {
          skipped += 1;
          continue;
        }
        _pendingAttachments.add(a);
      }
    });
    if (skipped > 0 && mounted) {
      ref.notify.warning(AppLocalizations.of(context)!.attachmentCountExceeded);
    }
  }

  void _removeAttachment(ChatAttachment attachment) {
    setState(
      () => _pendingAttachments.removeWhere((a) => a.id == attachment.id),
    );
  }

  Future<void> _sendMessage() async {
    final chatState = ref.read(chatProvider);
    if (chatState.isSending) return;

    final text = _inputController.text.trim();
    final attachments = List<ChatAttachment>.from(_pendingAttachments);

    if (text.isEmpty && attachments.isEmpty) return;

    final editingMessageId = _editingMessageId;
    _inputController.clear();
    if (_pendingAttachments.isNotEmpty)
      setState(() => _pendingAttachments.clear());

    if (_editingMessageId != null) {
      setState(() => _editingMessageId = null);
      await ref
          .read(chatProvider.notifier)
          .editUserMessageAndResend(messageId: editingMessageId!, text: text);
    } else {
      await ref
          .read(chatProvider.notifier)
          .sendMessage(text, attachments: attachments);
    }

    setState(() => _autoScroll = true);
    _scrollToBottom();
  }

  /// Sends an in-flight supplement to the running stream (constraint #19).
  /// Called from [_InputBar] when the user composes text WHILE the agent
  /// is streaming a previous turn.
  ///
  /// [mode] is `"steer"` (default — server injects mid-turn) or
  /// `"enqueue"` (server holds until current stream ends, then auto-sends
  /// as a fresh turn).
  ///
  /// On success we render an optimistic user-bubble carrying
  /// `isSupplement: true`, the server-issued `supplementId`, and the
  /// chosen `supplementMode`; the bubble's `↩ 补充` chip will gain an
  /// additional `✓ 已采纳` chip when the matching
  /// `supplement_acknowledged` SSE event arrives.
  Future<void> _sendSupplement(String mode) async {
    final chatState = ref.read(chatProvider);
    final threadId = chatState.activeConversationId;
    if (threadId == null) return;
    final text = _inputController.text.trim();
    if (text.isEmpty) return;
    if (!(chatState.isSending || chatState.isResuming)) {
      // Stream ended between keystroke and send tap — fall through to a
      // normal new turn so the user's text is not silently dropped.
      await _sendMessage();
      return;
    }

    final l10n = AppLocalizations.of(context)!;
    _inputController.clear();

    final notifier = ref.read(chatProvider.notifier);
    final result = await notifier.sendSupplement(
      threadId: threadId,
      text: text,
      mode: mode,
    );

    switch (result) {
      case SupplementQueued(:final supplementId, :final mode):
        // Render optimistic user-bubble carrying the server-issued id so
        // the matching supplement_acknowledged SSE event can flip the
        // ✓ 已采纳 chip.  We render via the same sendMessage code path
        // but stamp supplement metadata directly afterwards via a
        // dedicated helper on the notifier (renderSupplementBubble).
        notifier.renderSupplementBubble(
          text: text,
          supplementId: supplementId,
          mode: mode,
        );
        ref.notify.info(
          mode == 'steer'
              ? l10n.supplementAckedSteered
              : l10n.supplementAckedEnqueued,
        );
      case SupplementInactive():
        // Race: stream ended just before our POST landed — promote to
        // a normal new turn so the user's text is preserved.
        _inputController.text = text;
        await _sendMessage();
      case SupplementRejected(:final code, :final message):
        // Restore text so the user can edit & retry.
        _inputController.text = text;
        switch (code) {
          case 'queue_full':
            ref.notify.warning(l10n.supplementRejectedQueueFull);
          case 'rate_limited':
            ref.notify.warning(l10n.supplementRejectedRateLimited);
          case 'text_too_long':
            ref.notify.warning(l10n.supplementRejectedTextTooLong);
          default:
            ref.notify.warning(message);
        }
      case SupplementNetworkError(:final message):
        _inputController.text = text;
        ref.notify.error(message);
    }

    setState(() => _autoScroll = true);
    _scrollToBottom();
  }

  Future<void> _showAttachmentPicker(
    BuildContext context, {
    required bool canPickImages,
  }) async {
    final l10n = AppLocalizations.of(context)!;
    await showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => _AttachmentPickerSheet(
        l10n: l10n,
        canPickImages: canPickImages,
        onPicked: (attachments) {
          Navigator.of(ctx).pop();
          _addAttachments(attachments);
        },
      ),
    );
  }

  void _startEditingMessage(ChatMessage message) {
    setState(() => _editingMessageId = message.id);
    _inputController
      ..text = message.content
      ..selection = TextSelection.collapsed(offset: message.content.length);
    _focusNode.requestFocus();
  }

  void _cancelEditingMessage() {
    setState(() {
      _editingMessageId = null;
      _pendingAttachments.clear();
    });
    _inputController.clear();
  }

  Future<void> _copyToClipboard(String text, {bool showSnackBar = true}) async {
    final l10n = AppLocalizations.of(context)!;
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted || !showSnackBar) return;
    ref.notify.success(
      l10n.chatMessageCopied,
      duration: const Duration(seconds: 2),
    );
  }

  Future<void> _handleUserMessageAction(
    ChatMessage message,
    _UserMessageAction action,
  ) async {
    switch (action) {
      case _UserMessageAction.copy:
        await _copyToClipboard(message.content, showSnackBar: false);
      case _UserMessageAction.edit:
        _startEditingMessage(message);
    }
  }

  Future<void> _handleAssistantMessageAction(
    ChatMessage message,
    _AssistantMessageAction action,
  ) async {
    switch (action) {
      case _AssistantMessageAction.copyPlainText:
        await _copyToClipboard(_markdownToPlainText(message.content));
      case _AssistantMessageAction.copyPlainTextQuiet:
        await _copyToClipboard(
          _markdownToPlainText(message.content),
          showSnackBar: false,
        );
      case _AssistantMessageAction.copyMarkdown:
        await _copyToClipboard(message.content);
      case _AssistantMessageAction.regenerate:
        await ref
            .read(chatProvider.notifier)
            .regenerateAssistantResponse(message.id);
        setState(() => _autoScroll = true);
        _scrollToBottom();
    }
  }

  bool _scrollScheduled = false;

  void _scrollToBottom({bool force = false}) {
    if (!_autoScroll && !force) {
      // Uncomment next line for verbose tracing:
      // debugPrint('[AutoScroll] _scrollToBottom SKIPPED (autoScroll=$_autoScroll, force=$force)');
      return;
    }
    if (_scrollScheduled && !force) return;
    _scrollScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollScheduled = false;
      // Re-check: the user may have scrolled away between the moment this
      // callback was scheduled and when it actually executes.
      if (!_autoScroll && !force) {
        debugPrint(
          '[AutoScroll] _scrollToBottom callback ABORTED '
          '(autoScroll changed to false)',
        );
        return;
      }
      if (!_scrollController.hasClients) return;
      final pos = _scrollController.position;
      // jumpTo avoids 300 ms animation that fights user scrolling.
      if ((pos.maxScrollExtent - pos.pixels) > 0.5) {
        _scrollController.jumpTo(pos.maxScrollExtent);
      }
    });
  }

  void _showAnonymousLimitDialog(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.chatAnonymousLimitTitle),
        content: Text(l10n.chatAnonymousLimitBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              context.push(AppConstants.loginPath);
            },
            child: Text(l10n.chatAnonymousLimitAction),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final chatState = ref.watch(chatProvider);
    final hasToken = ref.watch(_hasTokenProvider);
    final isLoggedIn = hasToken;
    final activeConfig = ref.watch(_activeApiConfigProvider);
    final allConfigs = ref.watch(_allApiConfigsProvider);
    final unreadCount = ref.watch(inboxUnreadCountProvider);

    // Auto-retry active-config fetch on transient errors (e.g., Java server
    // not yet ready immediately after a cold `flutter run --profile` launch).
    // Exponential back-off: 2 s → 4 s → 6 s; stops after 3 attempts.
    ref.listen<AsyncValue<UserApiConfig?>>(_activeApiConfigProvider, (
      prev,
      next,
    ) {
      if (next.hasError && isLoggedIn && _activeConfigRetries < 3) {
        _activeConfigRetries++;
        Future.delayed(Duration(seconds: _activeConfigRetries * 2), () {
          if (!mounted) return;
          ref.invalidate(_activeApiConfigProvider);
          ref.invalidate(_allApiConfigsProvider);
        });
      } else if (next.hasValue) {
        _activeConfigRetries = 0;
      }
    });

    // Resolve the effective config: use the per-conversation override if set,
    // otherwise fall back to the globally active config.
    final selectedConfigId = chatState.selectedConfigId;
    UserApiConfig? effectiveConfig = activeConfig.valueOrNull;
    if (selectedConfigId != null) {
      final overrideConfig = allConfigs.valueOrNull
          ?.where((c) => c.id == selectedConfigId)
          .firstOrNull;
      if (overrideConfig != null) effectiveConfig = overrideConfig;
    }

    ref.listen(chatProvider, (prev, next) {
      if (prev?.activeConversationId != next.activeConversationId) {
        _autoScroll = true;
        // Hide any floating overlay that may have been left visible from an
        // android__ tool executing in the previous conversation.
        FloatingOverlayService.hideOverlay();
      }
      if (next.messages.isNotEmpty) _scrollToBottom();
      if (next.error != null && next.error != prev?.error) {
        if (next.error == 'anonymous_limit_reached') {
          _showAnonymousLimitDialog(context);
        } else {
          ref.notify.error(next.error!);
        }
        ref.read(chatProvider.notifier).clearError();
      }
      if (next.warning != null && next.warning != prev?.warning) {
        ref.notify.warning(next.warning!);
        ref.read(chatProvider.notifier).clearWarning();
      }
      // When an android__ tool fails because the Accessibility Service is not
      // enabled, surface a targeted prompt with a one-tap "Enable" shortcut.
      // The hint auto-clears when the user returns from system settings.
      if (next.accessibilityServiceNeeded &&
          !(prev?.accessibilityServiceNeeded ?? false)) {
        ref.notify.warning(
          l10n.androidAccessibilityHint,
          duration: const Duration(seconds: 8),
          action: NotificationAction(
            label: l10n.androidAccessibilityHintAction,
            onPressed: AndroidAccessibilityService.openSettings,
          ),
        );
        ref.read(chatProvider.notifier).clearAccessibilityHint();
      }
    });

    // ── PiP compact view ──────────────────────────────────────────────────
    // In PiP mode the window is ~240×135 dp — render only a minimal status.
    if (chatState.isInPipMode) {
      return _PipCompactView(isSending: chatState.isSending, l10n: l10n);
    }

    final isDisabled = !isLoggedIn && chatState.isAnonymousLimitReached;
    final canResumePlan = ref.read(chatProvider.notifier).hasResumablePlan;

    // Hard-block the input bar TextField only for cases where typing makes
    // no sense: anonymous quota exhausted, or a HITL interrupt is awaiting
    // the user's button-based response. During plain streaming/resuming we
    // deliberately KEEP the TextField enabled so the user can compose an
    // in-flight supplement (constraint #19); the supplement send button
    // (`_SupplementButton`) handles dispatch via `_sendSupplement`.
    final isInputBlocked = isDisabled || chatState.pendingInterrupt != null;

    // Image gen capability — used to unlock attachment button even when
    // the active LLM model does not support vision (e.g. MiniMax M2.7).
    final imageGenCap = ref.watch(_imageGenCapabilityProvider).valueOrNull;
    final imageGenAvailable = imageGenCap?.available ?? false;

    final modelSupportsVision = effectiveConfig != null
        ? effectiveConfig.supportsVision
        : chatState.officialModelSupportsVision;

    final canAttachMedia = modelSupportsVision || imageGenAvailable;
    final canAttach = _editingMessageId == null;

    // Compute active plan steps for the sticky bar above the input.
    // Show for the last assistant message that has plan steps, as long as the
    // user hasn't explicitly dismissed it via the × button.
    // Persists after streaming ends so the user can review; disappears only
    // on explicit dismiss or conversation switch.
    if (chatState.activeConversationId != _lastSeenConversationId) {
      _dismissedPlanMessageId = null;
      _lastSeenConversationId = chatState.activeConversationId;
    }
    String? activePlanMessageId;
    List<PlanStep>? activePlanSteps;
    for (int i = chatState.messages.length - 1; i >= 0; i--) {
      final m = chatState.messages[i];
      if (m.isAssistant && m.planSteps.isNotEmpty) {
        if (m.id != _dismissedPlanMessageId) {
          activePlanMessageId = m.id;
          activePlanSteps = m.planSteps;
        }
        break;
      }
    }

    // ── Responsive layout ─────────────────────────────────────────────────
    // On expanded screens (≥1200 dp) the conversation history panel is shown
    // as a permanent sidebar rather than a modal drawer.
    final isWide = isDesktop(context);

    // Build the history panel once; used as sidebar on desktop, drawer on mobile.
    final historyPanel = ConversationSidebar(
      isPanel: isWide,
      conversations: chatState.conversations,
      activeId: chatState.activeConversationId,
      unreadCount: unreadCount,
      l10n: l10n,
      activityBadge: DesktopToolExecutor.isSupported
          ? const _WorkerActivityBadge()
          : null,
      onNewConversation: () {
        _cancelEditingMessage();
        ref.read(chatProvider.notifier).newConversation();
        if (!isWide) _scaffoldKey.currentState?.closeDrawer();
      },
      onSelect: (conv) {
        _cancelEditingMessage();
        ref.read(chatProvider.notifier).loadConversation(conv);
        if (!isWide) _scaffoldKey.currentState?.closeDrawer();
      },
      onDelete: (id) {
        if (id == chatState.activeConversationId) {
          _cancelEditingMessage();
        }
        ref.read(chatProvider.notifier).deleteConversation(id);
      },
      onInboxTap: () {
        if (!isWide) _scaffoldKey.currentState?.closeDrawer();
        context.push(AppConstants.notificationInboxPath);
      },
      onSettingsTap: () {
        if (!isWide) _scaffoldKey.currentState?.closeDrawer();
        context.push(AppConstants.settingsPath).then((_) {
          ref.invalidate(_activeApiConfigProvider);
          ref.invalidate(_allApiConfigsProvider);
        });
      },
    );

    // Main chat content (scroll list + input bar, stacked with floating overlays).
    final chatStack = Stack(
      children: [
        SafeArea(
          bottom: false, // ListView adds bottom padding via SafeArea internally
          child: Column(
            children: [
              Expanded(
                child: Listener(
                  onPointerSignal: _onPointerSignal,
                  child: NotificationListener<ScrollNotification>(
                    onNotification: (notification) {
                      // --- disable on ANY user-initiated scroll (touch / wheel) ---
                      // ScrollDirection.forward = finger swipes down (looking at
                      // history above); ScrollDirection.reverse = finger swipes
                      // up (looking at content below). Either direction signals
                      // the user is taking control and we must stop forcing the
                      // viewport to the tail.
                      if (notification is UserScrollNotification &&
                          notification.direction != ScrollDirection.idle) {
                        _lastUserScrollAt = DateTime.now();
                        if (_autoScroll) {
                          debugPrint(
                            '[AutoScroll] DISABLED by '
                            'UserScrollNotification.${notification.direction.name}',
                          );
                          setState(() => _autoScroll = false);
                        }
                      }
                      // --- re-enable when a user scroll settles near bottom ---
                      // ScrollEndNotification is NOT fired by jumpTo, so this
                      // only triggers from real user scroll gestures (touch
                      // flings, trackpad momentum, mouse wheel). The debounce
                      // inside _checkReEnableAutoScroll prevents a momentum
                      // settle from immediately re-engaging follow.
                      if (notification is ScrollEndNotification &&
                          !_autoScroll) {
                        _checkReEnableAutoScroll();
                      }
                      return false;
                    },
                    child: chatState.messages.isEmpty
                        ? _WelcomeView(l10n: l10n)
                        : _MessageList(
                            messages: chatState.messages,
                            scrollController: _scrollController,
                            onUserAction: _handleUserMessageAction,
                            onAssistantAction: _handleAssistantMessageAction,
                            lastUsageTotalTokens:
                                chatState.lastUsageTotalTokens,
                            lastRequestTokens: chatState.lastRequestTokens,
                            lastResponseTokens: chatState.lastResponseTokens,
                            pendingInterrupt: chatState.pendingInterrupt,
                            isResuming: chatState.isResuming,
                          ),
                  ),
                ),
              ),
              // Sticky plan bar — centered, aligned with the message column
              // and input pill via the shared kChatContentMaxWidth token.
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: kChatContentMaxWidth,
                  ),
                  child: AnimatedSize(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOut,
                    child: activePlanSteps != null
                        ? _StickyPlanBar(
                            l10n: l10n,
                            steps: activePlanSteps,
                            showResumeAction: canResumePlan,
                            onResume: () => ref
                                .read(chatProvider.notifier)
                                .resumePendingPlan(),
                            onDismiss: () => setState(
                              () =>
                                  _dismissedPlanMessageId = activePlanMessageId,
                            ),
                          )
                        : const SizedBox.shrink(),
                  ),
                ),
              ),
              // Suggestion chips — shown only when conversation is empty
              // and idle (not sending, not in an interrupt).
              if (chatState.messages.isEmpty &&
                  !chatState.isInputBlocked &&
                  chatState.aiSuggestionsEnabled &&
                  chatState.suggestions.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: kChatContentMaxWidth,
                      ),
                      child: SuggestionChipsBar(
                        suggestions: chatState.suggestions,
                        onSelected: (text) {
                          _inputController.text = text;
                          _sendMessage();
                        },
                      ),
                    ),
                  ),
                ),
              // Image-generation discoverability is provided by the low-key
              // palette icon in the top bar (`_ImageGenIndicator`). We no
              // longer render a separate suggestion chip on the empty state
              // to keep the home screen uncluttered.
              // Agent self-learning panel — inline collapsible list of
              // memory/skill events accumulated during the current conversation.
              if (chatState.agentLearnedItems.isNotEmpty)
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: kChatContentMaxWidth,
                    ),
                    child: _AgentLearningPanel(
                      items: chatState.agentLearnedItems,
                      onUndo: (itemId) => ref
                          .read(chatProvider.notifier)
                          .undoAgentLearnedItem(itemId),
                      l10n: l10n,
                    ),
                  ),
                ),
              _InputBar(
                controller: _inputController,
                focusNode: _focusNode,
                isSending: chatState.isSending || chatState.isResuming,
                isDisabled: isInputBlocked,
                onSend: _sendMessage,
                onStop: () =>
                    ref.read(chatProvider.notifier).cancelGeneration(),
                isEditing: _editingMessageId != null,
                onCancelEdit: _cancelEditingMessage,
                l10n: l10n,
                canAttach: canAttach,
                pendingAttachments: _pendingAttachments,
                canPasteImages: canAttachMedia,
                onPickAttachments: () => _showAttachmentPicker(
                  context,
                  canPickImages: canAttachMedia,
                ),
                onRemoveAttachment: _removeAttachment,
                onPasteAttachments: _addAttachments,
                onPasteWarning: ref.notify.warning,
                isListening: _isListening,
                onVoiceToggle: _toggleVoiceInput,
                onSendSupplement: _sendSupplement,
                contextPercentage: chatState.contextPercentage,
                contextWindow: chatState.contextWindow,
                requestTokens: chatState.lastRequestTokens,
                currentToolRound: chatState.currentToolRound,
              ),
            ],
          ),
        ),
        // Scroll-to-bottom FAB — visible while the user has scrolled up.
        if (!_autoScroll && chatState.messages.isNotEmpty)
          Positioned(
            right: 16,
            bottom: 80,
            child: FloatingActionButton.small(
              heroTag: 'scrollToBottom',
              onPressed: () {
                setState(() => _autoScroll = true);
                _scrollToBottom(force: true);
              },
              tooltip: l10n.chatScrollToBottom,
              child: const Icon(Icons.keyboard_arrow_down_rounded),
            ),
          ),
        // Floating top buttons and banner.
        // On desktop the hamburger is hidden; the sidebar is always visible.
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: SafeArea(
            bottom: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8.0,
                    vertical: 4.0,
                  ),
                  child: Row(
                    children: [
                      if (!isWide) ...[
                        IconButton.filledTonal(
                          icon: const Icon(Icons.menu_rounded),
                          onPressed: () =>
                              _scaffoldKey.currentState?.openDrawer(),
                          tooltip: l10n.chatHistory,
                          style: IconButton.styleFrom(
                            backgroundColor: Theme.of(
                              context,
                            ).colorScheme.surface.withValues(alpha: 0.8),
                            elevation: 0,
                          ),
                        ),
                        const SizedBox(width: 8),
                      ],
                      Expanded(
                        child: _ModelSelectorBadge(
                          activeConfig: effectiveConfig,
                          isConfigLoaded: activeConfig.hasValue,
                          allConfigs: allConfigs.valueOrNull ?? const [],
                          isLoggedIn: isLoggedIn,
                          l10n: l10n,
                        ),
                      ),
                      if (isLoggedIn) _ImageGenIndicator(l10n: l10n),
                      if (isLoggedIn) _DeviceSelectorChip(l10n: l10n),
                      _WorkspaceBadge(l10n: l10n),
                      IconButton.filledTonal(
                        icon: const Icon(Icons.add_rounded),
                        onPressed: () {
                          _cancelEditingMessage();
                          ref.read(chatProvider.notifier).newConversation();
                        },
                        tooltip: l10n.chatNewConversation,
                        style: IconButton.styleFrom(
                          backgroundColor: Theme.of(
                            context,
                          ).colorScheme.surface.withValues(alpha: 0.8),
                          elevation: 0,
                        ),
                      ),
                    ],
                  ),
                ),
                // Anonymous quota banner (only when not logged in and has remaining)
                if (!isLoggedIn &&
                    !chatState.isAnonymousLimitReached &&
                    !_bannerDismissed)
                  _AnonymousBanner(
                    remaining: chatState.anonymousRemaining,
                    l10n: l10n,
                    onDismiss: () => setState(() => _bannerDismissed = true),
                  ),
                // PC worker activity strip — visible on desktop when remote
                // tool executions are in flight.
                if (DesktopToolExecutor.isSupported)
                  _WorkerActivityStrip(l10n: l10n),
                // Remote observer strip — shows Agent output forwarded from
                // the mobile controller targeting this PC.
                if (DesktopToolExecutor.isSupported)
                  const RemoteObserverStrip(),
              ],
            ),
          ),
        ),
      ],
    );

    return Scaffold(
      key: _scaffoldKey,
      drawer: isWide ? null : historyPanel,
      body: isWide
          ? Row(
              children: [
                historyPanel,
                // No explicit divider: the side panel uses a lower tonal
                // surface (surfaceContainerLow) plus its own hairline border
                // to separate from the chat area, avoiding the harsh 1px
                // seam that the default VerticalDivider produced on top of
                // two identically-coloured surfaces.
                Expanded(child: chatStack),
              ],
            )
          : chatStack,
    );
  }
}

// Re-export the global auth state provider under a local alias for readability.
final _hasTokenProvider = authHasTokenProvider;

/// Lightweight provider that fetches the user's active API config.
/// Returns null if not logged in or no active config is set.
///
/// Intentionally **not** autoDispose: Riverpod preserves the previous
/// [AsyncData] value as stale data during a re-fetch, so [_ModelSelectorBadge]
/// never flashes back to "official mode" while a settings-return reload is
/// in progress.
final _activeApiConfigProvider = FutureProvider<UserApiConfig?>((ref) async {
  final hasToken = ref.watch(authHasTokenProvider);
  if (!hasToken) return null;
  return ref.watch(apiConfigRepositoryProvider).getActive();
});

/// Loads ALL API configs for the current user.
/// Used by [_ModelSelectorBadge] to show the config-switcher when more than
/// one config exists.
///
/// Intentionally **not** autoDispose — same stale-value rationale as
/// [_activeApiConfigProvider].
final _allApiConfigsProvider = FutureProvider<List<UserApiConfig>>((ref) async {
  final hasToken = ref.watch(authHasTokenProvider);
  if (!hasToken) return const [];
  return ref.watch(apiConfigRepositoryProvider).list();
});

/// Whether AI image generation is available for the current user.
/// Re-fetches when [_activeApiConfigProvider] changes (e.g. user switches
/// API config or saves a new key).
final _imageGenCapabilityProvider =
    FutureProvider<({bool available, String? provider, String? model})>((
      ref,
    ) async {
      final hasToken = ref.watch(authHasTokenProvider);
      if (!hasToken) {
        return (available: false, provider: null, model: null);
      }
      // Depend on the active config so we re-fetch when it changes.
      await ref.watch(_activeApiConfigProvider.future);
      return ref.watch(modelListRepositoryProvider).checkImageGenCapability();
    });

// ---------------------------------------------------------------------------
// Anonymous quota banner
// ---------------------------------------------------------------------------

class _AnonymousBanner extends StatelessWidget {
  const _AnonymousBanner({
    required this.remaining,
    required this.l10n,
    required this.onDismiss,
  });

  final int remaining;
  final AppLocalizations l10n;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final theme = Theme.of(context);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.only(left: 12, right: 4, top: 2, bottom: 2),
      decoration: BoxDecoration(
        color: colorScheme.primaryContainer.withValues(alpha: 0.5),
        border: Border(
          bottom: BorderSide(color: colorScheme.outlineVariant, width: 0.5),
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.info_outline_rounded,
            size: 14,
            color: colorScheme.primary,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              l10n.chatAnonymousBannerRemaining(remaining),
              style: theme.textTheme.labelSmall?.copyWith(
                color: colorScheme.onPrimaryContainer,
              ),
            ),
          ),
          TextButton(
            onPressed: () => context.push(AppConstants.loginPath),
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              textStyle: theme.textTheme.labelSmall,
            ),
            child: Text(l10n.loginTitle),
          ),
          IconButton(
            onPressed: onDismiss,
            icon: const Icon(Icons.close_rounded),
            iconSize: 16,
            color: colorScheme.onPrimaryContainer.withValues(alpha: 0.6),
            style: IconButton.styleFrom(
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              padding: const EdgeInsets.all(4),
              minimumSize: const Size(28, 28),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// PiP compact view
// ---------------------------------------------------------------------------

/// Minimal view rendered when the app is in Picture-in-Picture mode.
///
/// The PiP window is very small (~240×135 dp), so only a status icon and a
/// one-line label are shown.  The widget is intentionally a plain [Scaffold]
/// so it replaces the full chat UI entirely — no input bars, drawers, etc.
class _PipCompactView extends StatelessWidget {
  const _PipCompactView({required this.isSending, required this.l10n});

  final bool isSending;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: colorScheme.surface,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isSending)
              SizedBox(
                width: 32,
                height: 32,
                child: CircularProgressIndicator(
                  strokeWidth: 3,
                  color: colorScheme.primary,
                ),
              )
            else
              Icon(
                Icons.check_circle_rounded,
                size: 32,
                color: colorScheme.primary,
              ),
            const SizedBox(height: 8),
            Text(
              isSending ? l10n.pipAgentRunning : l10n.pipAgentDone,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: colorScheme.onSurface),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Model Selector Badge
// ---------------------------------------------------------------------------

class _ModelSelectorBadge extends ConsumerStatefulWidget {
  const _ModelSelectorBadge({
    required this.activeConfig,
    required this.isConfigLoaded,
    required this.allConfigs,
    required this.isLoggedIn,
    required this.l10n,
  });

  final UserApiConfig? activeConfig;

  /// True when [_activeApiConfigProvider] has settled to [AsyncData] — i.e.
  /// the HTTP fetch has completed (the value itself may still be null when the
  /// user has no active config).  False while the provider is in
  /// [AsyncLoading] or [AsyncError] state.
  ///
  /// Prevents the badge from prematurely entering "official mode" during the
  /// window where [authHasTokenProvider] has resolved but the config request
  /// is still in-flight.
  final bool isConfigLoaded;

  /// All API configs owned by the user. Used to show the key switcher when
  /// more than one config exists.
  final List<UserApiConfig> allConfigs;
  final bool isLoggedIn;
  final AppLocalizations l10n;

  @override
  ConsumerState<_ModelSelectorBadge> createState() =>
      _ModelSelectorBadgeState();
}

class _ModelSelectorBadgeState extends ConsumerState<_ModelSelectorBadge> {
  List<ModelInfo> _models = [];
  bool _isSaving = false;
  // Optimistic local override so the badge never disappears during save.
  String? _localModel;

  bool get _isOfficialMode => widget.activeConfig == null;

  @override
  void initState() {
    super.initState();
    // Guard: wait for BOTH login confirmation AND the config HTTP response
    // before loading any model list.  Without the isConfigLoaded guard, when
    // authHasTokenProvider resolves first (fast: secure-storage read) but the
    // config request is still in-flight, activeConfig==null and the badge
    // would incorrectly enter "official mode" for users with a custom API key.
    if (!widget.isLoggedIn || !widget.isConfigLoaded) return;
    if (_isOfficialMode) {
      _loadPlatformModels();
    } else {
      _loadModels(
        widget.activeConfig!.provider,
        widget.activeConfig!.baseUrl,
        widget.activeConfig!.id,
      );
    }
  }

  @override
  void didUpdateWidget(_ModelSelectorBadge old) {
    super.didUpdateWidget(old);
    if (!widget.isLoggedIn) return;

    final config = widget.activeConfig;
    final oldConfig = old.activeConfig;

    // ── Priority 1: Config just became loaded (initial fetch settled, or
    //   error-recovery completed).  Trigger model loading now that we know
    //   whether the user has a custom config.
    if (widget.isConfigLoaded && !old.isConfigLoaded) {
      _models = [];
      // Preserve _localModel during active streaming — token refresh can
      // transiently flip isConfigLoaded false→true, resetting the badge to
      // the raw config model name mid-task.
      if (!ref.read(chatProvider).isSending) {
        _localModel = null;
      }
      if (config == null) {
        _loadPlatformModels();
      } else {
        _loadModels(config.provider, config.baseUrl, config.id);
      }
      return;
    }

    // ── Guard: config not yet determined — defer all decisions until the
    //   provider settles.  This covers the isLoggedIn-true-but-config-loading
    //   window that previously caused the premature "official mode" flash.
    if (!widget.isConfigLoaded) return;

    // ── Priority 2: Login state just became true (config already loaded).
    if (!old.isLoggedIn) {
      _models = [];
      _localModel = null;
      if (config == null) {
        _loadPlatformModels();
      } else {
        _loadModels(config.provider, config.baseUrl, config.id);
      }
      return;
    }

    // ── Priority 3: Switched between official and own-key mode.
    if ((config == null) != (oldConfig == null)) {
      _models = [];
      _localModel = null;
      if (config == null) {
        _loadPlatformModels();
      } else {
        _loadModels(config.provider, config.baseUrl, config.id);
      }
      return;
    }

    // ── Priority 4: Own-key mode — provider or baseUrl changed.
    if (config != null &&
        (oldConfig == null ||
            oldConfig.provider != config.provider ||
            oldConfig.baseUrl != config.baseUrl)) {
      _models = [];
      _localModel = null;
      _loadModels(config.provider, config.baseUrl, config.id);
    }
  }

  Future<void> _loadPlatformModels() async {
    try {
      final models = await ref
          .read(modelListRepositoryProvider)
          .listModels(provider: 'platform');
      if (mounted) setState(() => _models = models);
    } catch (_) {
      // silent fail
    }
  }

  Future<void> _loadModels(
    String provider,
    String? baseUrl,
    String? configId,
  ) async {
    try {
      final models = await ref
          .read(modelListRepositoryProvider)
          .listModels(provider: provider, baseUrl: baseUrl, configId: configId);
      if (mounted) setState(() => _models = models);
    } catch (_) {
      // silent fail
    }
  }

  Future<void> _changeModel(
    String modelId, {
    bool? supportsVision,
    int? contextWindow,
  }) async {
    if (_isSaving) return;
    final currentModel =
        _localModel ??
        (_isOfficialMode
            ? ref.read(chatProvider).officialModel
            : widget.activeConfig?.model);
    if (modelId == currentModel) return;

    setState(() {
      _localModel = modelId;
      _isSaving = true;
    });

    try {
      final selectedInfo = _models.firstWhere(
        (m) => m.id == modelId,
        orElse: () => ModelInfo(
          id: modelId,
          displayName: modelId,
          supportsVision: supportsVision ?? true,
        ),
      );

      if (_isOfficialMode) {
        // Official mode: persist locally via ChatNotifier
        await ref
            .read(chatProvider.notifier)
            .selectOfficialModel(
              modelId,
              supportsVision: selectedInfo.supportsVision,
            );
      } else {
        // Own-key mode: update the model on this specific config by ID.
        // This does NOT change the active flag or affect other configs.
        final config = widget.activeConfig!;
        final error = await ref
            .read(apiConfigNotifierProvider.notifier)
            .update(
              id: config.id,
              model: modelId,
              supportsVision: selectedInfo.supportsVision,
              contextWindow: selectedInfo.contextWindow,
            );
        if (error != null && mounted) {
          setState(() => _localModel = null);
          ref.notify.error(error);
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _localModel = null);
        ref.notify.error(e.toString());
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.isLoggedIn) return const SizedBox.shrink();

    final chatState = ref.watch(chatProvider);
    final colorScheme = Theme.of(context).colorScheme;
    final bg = colorScheme.secondaryContainer.withValues(alpha: 0.85);
    final fg = colorScheme.onSecondaryContainer;

    final String displayModel;
    if (_isOfficialMode) {
      displayModel =
          _localModel ??
          chatState.officialModel ??
          widget.l10n.chatApiConfigDefault;
    } else {
      displayModel = _localModel ?? widget.activeConfig!.model;
    }

    // Official mode becomes interactive once models are fetched; own-key mode
    // is always interactive (models are fetched inside the sheet on demand).
    final bool canOpen =
        !_isSaving && (_isOfficialMode ? _models.isNotEmpty : true);

    final chip = Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (!_isOfficialMode) ...[
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: _providerColor(widget.activeConfig!.provider),
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 5),
          ],
          Flexible(
            child: Text(
              displayModel,
              style: Theme.of(
                context,
              ).textTheme.labelSmall?.copyWith(color: fg, height: 1),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 3),
          if (_isSaving)
            SizedBox(
              width: 10,
              height: 10,
              child: CircularProgressIndicator(strokeWidth: 1.5, color: fg),
            )
          else if (canOpen)
            Icon(Icons.expand_more_rounded, size: 14, color: fg),
        ],
      ),
    );

    if (!canOpen) {
      return Align(alignment: Alignment.centerLeft, child: chip);
    }

    return Align(
      alignment: Alignment.centerLeft,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => _showModelSheet(context),
        child: chip,
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Model picker sheet (shared by official and own-key modes)
  // ---------------------------------------------------------------------------

  /// Opens the unified model picker sheet.
  ///
  /// In *official mode* (no active API config) the sheet lists platform models
  /// without config-switcher chips, and calls [ChatNotifier.selectOfficialModel].
  /// In *own-key mode* it also shows config-switcher chips and updates the
  /// remote config via [ApiConfigNotifier.update].
  Future<void> _showModelSheet(BuildContext context) async {
    final chatState = ref.read(chatProvider);
    final currentModel =
        _localModel ??
        (_isOfficialMode
            ? chatState.officialModel
            : widget.activeConfig?.model);

    final result =
        await showModalBottomSheet<
          ({
            String? configId,
            String? modelId,
            bool? supportsVision,
            int? contextWindow,
          })
        >(
          context: context,
          isScrollControlled: true,
          useSafeArea: true,
          backgroundColor: Colors.transparent,
          builder: (ctx) => _ModelPickerSheet(
            configs: _isOfficialMode ? const [] : widget.allConfigs,
            selectedConfigId: _isOfficialMode ? null : widget.activeConfig?.id,
            selectedModel: currentModel,
            l10n: widget.l10n,
          ),
        );

    if (result == null || !mounted) return;

    final String? newConfigId = result.configId;
    final String? newModelId = result.modelId;

    if (_isOfficialMode) {
      // Official mode: update local model preference only.
      if (newModelId != null) {
        await _changeModel(newModelId, supportsVision: result.supportsVision);
      }
      return;
    }

    // Own-key mode: optionally switch config, then update model.
    final String? oldConfigId = widget.activeConfig?.id;
    final configChanged = newConfigId != null && newConfigId != oldConfigId;

    if (configChanged) {
      setState(() {
        _models = [];
        _localModel = newModelId; // optimistic
      });
      await ref.read(chatProvider.notifier).selectConfig(newConfigId);
    }

    if (newModelId == null || !mounted) return;

    final currentModelAfterSwitch = configChanged
        ? null
        : (_localModel ?? widget.activeConfig?.model);
    if (newModelId == currentModelAfterSwitch) return;

    final targetId = newConfigId ?? oldConfigId;
    if (targetId == null) return;

    setState(() {
      _localModel = newModelId;
      _isSaving = true;
    });
    try {
      final error = await ref
          .read(apiConfigNotifierProvider.notifier)
          .update(
            id: targetId,
            model: newModelId,
            supportsVision: result.supportsVision,
            contextWindow: result.contextWindow,
          );
      if (error != null && mounted) {
        setState(() => _localModel = null);
        ref.notify.error(error);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _localModel = null);
        ref.notify.error(e.toString());
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  static Color _providerColor(String provider) => AppColors.provider(provider);
}

/// Threshold above which the model picker adds a search bar and
/// auto-expands to full screen (mirrors [ApiConfigSettingsPage]).
const int _kModelPickerSearchThreshold = 8;

/// Unified bottom sheet for selecting the active AI model.
///
/// Works for both *official/platform mode* ([configs] is empty) and
/// *own-key mode* ([configs] has items with a [selectedConfigId]).
///
/// Behaviour:
/// - Shows a drag handle when the sheet is not full-screen; hides it when
///   the sheet reaches the top of the viewport.
/// - When the fetched model list exceeds [_kModelPickerSearchThreshold], the
///   sheet auto-animates to full screen and reveals a search bar.
/// - Config-switcher chips are shown only when the user has more than one
///   saved API key.
class _ModelPickerSheet extends ConsumerStatefulWidget {
  const _ModelPickerSheet({
    required this.configs,
    required this.selectedConfigId,
    required this.selectedModel,
    required this.l10n,
  });

  final List<UserApiConfig> configs;
  final String? selectedConfigId;
  final String? selectedModel;
  final AppLocalizations l10n;

  @override
  ConsumerState<_ModelPickerSheet> createState() => _ModelPickerSheetState();
}

class _ModelPickerSheetState extends ConsumerState<_ModelPickerSheet> {
  final _dsController = DraggableScrollableController();
  final _searchCtrl = TextEditingController();
  final _isFullScreen = ValueNotifier<bool>(false);

  late String? _configId;
  String? _model;
  List<ModelInfo> _models = [];
  bool _loadingModels = false;

  bool get _isOfficialMode => widget.configs.isEmpty;

  UserApiConfig? get _selectedConfig =>
      widget.configs.where((c) => c.id == _configId).firstOrNull;

  List<ModelInfo> get _filteredModels {
    final q = _searchCtrl.text.trim().toLowerCase();
    if (q.isEmpty) return _models;
    return _models
        .where(
          (m) =>
              m.id.toLowerCase().contains(q) ||
              m.displayName.toLowerCase().contains(q) ||
              (m.upstreamId?.toLowerCase().contains(q) ?? false),
        )
        .toList();
  }

  @override
  void initState() {
    super.initState();
    _configId = widget.selectedConfigId;
    _model = widget.selectedModel;
    _searchCtrl.addListener(() => setState(() {}));
    _dsController.addListener(_onSizeChange);
    _fetchModels();
  }

  @override
  void dispose() {
    _dsController.removeListener(_onSizeChange);
    _dsController.dispose();
    _searchCtrl.dispose();
    _isFullScreen.dispose();
    super.dispose();
  }

  void _onSizeChange() {
    if (!_dsController.isAttached) return;
    final full = _dsController.size >= 0.99;
    if (full != _isFullScreen.value) _isFullScreen.value = full;
  }

  Future<void> _fetchModels() async {
    if (!mounted) return;
    setState(() {
      _loadingModels = true;
      _models = [];
    });
    try {
      final config = _isOfficialMode ? null : _selectedConfig;
      final models = await ref
          .read(modelListRepositoryProvider)
          .listModels(
            provider: config?.provider ?? 'platform',
            baseUrl: config?.baseUrl,
            configId: config?.id,
          );
      if (!mounted) return;
      setState(() {
        _models = models;
        _loadingModels = false;
      });
      // Auto-expand to full screen when there are many models.
      if (models.length > _kModelPickerSearchThreshold &&
          _dsController.isAttached) {
        await _dsController.animateTo(
          1.0,
          duration: AppDuration.medium,
          curve: AppCurves.standard,
        );
      }
    } catch (_) {
      if (mounted) setState(() => _loadingModels = false);
    }
  }

  void _onConfigTap(String configId) {
    if (configId == _configId) return;
    setState(() {
      _configId = configId;
      _model = null;
    });
    _fetchModels();
  }

  void _onModelTap(ModelInfo m) {
    Navigator.of(context).pop<
      ({
        String? configId,
        String? modelId,
        bool? supportsVision,
        int? contextWindow,
      })
    >((
      configId: _configId,
      modelId: m.id,
      supportsVision: m.supportsVision,
      contextWindow: m.contextWindow,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final hasManyModels = _models.length > _kModelPickerSearchThreshold;
    final hasMultipleConfigs = !_isOfficialMode && widget.configs.length > 1;

    return DraggableScrollableSheet(
      controller: _dsController,
      expand: false,
      initialChildSize: 0.45,
      minChildSize: 0.3,
      maxChildSize: 1.0,
      builder: (ctx, scrollCtrl) => ValueListenableBuilder<bool>(
        valueListenable: _isFullScreen,
        builder: (_, isFullScreen, __) => Material(
          color: colorScheme.surface,
          borderRadius: isFullScreen
              ? BorderRadius.zero
              : const BorderRadius.vertical(top: Radius.circular(20)),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Drag handle — hidden at full screen ─────────────────────
              if (!isFullScreen)
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    margin: const EdgeInsets.only(top: 10, bottom: 6),
                    decoration: BoxDecoration(
                      color: colorScheme.onSurfaceVariant.withValues(
                        alpha: 0.3,
                      ),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),

              // ── Config chips (multi-key own-key mode only) ──────────────
              if (hasMultipleConfigs) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                  child: Text(
                    widget.l10n.apiconfigSwitchKey,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                SizedBox(
                  height: 38,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: widget.configs.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (_, i) {
                      final c = widget.configs[i];
                      final active = c.id == _configId;
                      final label = c.label?.isNotEmpty == true
                          ? c.label!
                          : _providerName(c.provider);
                      return FilterChip(
                        selected: active,
                        label: Text(label),
                        avatar: CircleAvatar(
                          radius: 8,
                          backgroundColor: active
                              ? colorScheme.onPrimaryContainer
                              : _providerColor(c.provider),
                          child: Text(
                            label[0].toUpperCase(),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        showCheckmark: false,
                        onSelected: (_) => _onConfigTap(c.id),
                        side: BorderSide.none,
                        backgroundColor: colorScheme.surfaceContainerHighest,
                        selectedColor: colorScheme.primaryContainer,
                        labelStyle: TextStyle(
                          color: active
                              ? colorScheme.onPrimaryContainer
                              : colorScheme.onSurfaceVariant,
                          fontWeight: active
                              ? FontWeight.w600
                              : FontWeight.w400,
                          fontSize: 12,
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 4),
                Divider(height: 1, color: colorScheme.outlineVariant),
              ],

              // ── Section header ──────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                child: Text(
                  widget.l10n.apiconfigSelectModel,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ),

              // ── Search bar — shown when models exceed threshold ──────────
              if (hasManyModels)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: TextField(
                    controller: _searchCtrl,
                    decoration: InputDecoration(
                      hintText: widget.l10n.apiconfigSearchModel,
                      prefixIcon: const Icon(Icons.search_rounded, size: 20),
                      suffixIcon: _searchCtrl.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear_rounded, size: 18),
                              onPressed: () => _searchCtrl.clear(),
                            )
                          : null,
                      border: const OutlineInputBorder(),
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                        vertical: 10,
                        horizontal: 12,
                      ),
                    ),
                  ),
                ),

              // ── Model list ──────────────────────────────────────────────
              if (_loadingModels)
                const Expanded(
                  child: Center(
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                )
              else if (_filteredModels.isEmpty)
                Expanded(
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Text(
                        _searchCtrl.text.isNotEmpty
                            ? widget.l10n.apiconfigNoMatchingModels
                            : widget.l10n.apiconfigModelHint,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                )
              else
                Expanded(
                  child: ListView.builder(
                    controller: scrollCtrl,
                    itemCount: _filteredModels.length,
                    itemBuilder: (_, i) {
                      final m = _filteredModels[i];
                      final isSelected = m.id == _model;
                      return ListTile(
                        dense: true,
                        minLeadingWidth: 24,
                        leading: SizedBox(
                          width: 20,
                          child: isSelected
                              ? Icon(
                                  Icons.check_rounded,
                                  size: 16,
                                  color: colorScheme.primary,
                                )
                              : null,
                        ),
                        title: Text(
                          m.displayName,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: isSelected
                                ? FontWeight.w600
                                : FontWeight.w400,
                          ),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (m.modelSubtitle != null)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 2),
                                child: Text(
                                  m.modelSubtitle!,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    fontSize: 11,
                                    color: colorScheme.onSurfaceVariant
                                        .withValues(alpha: 0.6),
                                  ),
                                ),
                              ),
                            CapabilityBadges(model: m, iconSize: 12),
                          ],
                        ),
                        onTap: () => _onModelTap(m),
                        onLongPress: () {
                          Clipboard.setData(ClipboardData(text: m.id));
                          ref.notify.success(
                            widget.l10n.chatMessageCopied,
                            duration: const Duration(seconds: 2),
                          );
                        },
                      );
                    },
                  ),
                ),

              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  static Color _providerColor(String provider) => AppColors.provider(provider);

  static String _providerName(String provider) => switch (provider) {
    _ => AppColors.providerLabel(provider),
  };
}

// ---------------------------------------------------------------------------
// Worker Activity Strip (PC chat area — prominent indicator)
//
// Floats at the top of the main chat area on desktop when the PC is
// executing tool calls on behalf of a remote mobile client.  Provides
// immediate, unmissable feedback so the user knows work is in progress.
// ---------------------------------------------------------------------------

class _WorkerActivityStrip extends ConsumerWidget {
  const _WorkerActivityStrip({required this.l10n});

  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activities = ref.watch(workerActivityNotifierProvider);
    final executing = activities
        .where((e) => e.status == WorkerActivityStatus.executing)
        .toList();

    if (executing.isEmpty) return const SizedBox.shrink();

    final cs = Theme.of(context).colorScheme;
    final ts = Theme.of(context).textTheme;

    final label = executing.length == 1
        ? l10n.workerExecutingTask(executing.first.displayCommand)
        : l10n.workerExecutingTasks(executing.length);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Material(
        color: cs.primaryContainer,
        borderRadius: BorderRadius.circular(10),
        elevation: 1,
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: () => _showActivityPanel(context, ref),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: [
                SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: cs.onPrimaryContainer,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    label,
                    style: ts.labelMedium?.copyWith(
                      color: cs.onPrimaryContainer,
                      fontWeight: FontWeight.w500,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: cs.onPrimaryContainer.withValues(alpha: 0.6),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showActivityPanel(BuildContext context, WidgetRef ref) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.6,
      ),
      builder: (_) => ProviderScope(
        parent: ProviderScope.containerOf(context),
        child: const _WorkerActivityPanel(),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Worker Activity Badge & Panel (PC-only)
//
// Shows a compact indicator in the sidebar when the PC is executing tool
// calls on behalf of a remote mobile client.  Tapping the badge opens a
// bottom sheet with the activity log.
// ---------------------------------------------------------------------------

class _WorkerActivityBadge extends ConsumerWidget {
  const _WorkerActivityBadge();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activities = ref.watch(workerActivityNotifierProvider);
    final activeCount = activities
        .where((e) => e.status == WorkerActivityStatus.executing)
        .length;

    return Badge(
      isLabelVisible: activeCount > 0,
      label: Text('$activeCount'),
      backgroundColor: Theme.of(context).colorScheme.primary,
      child: IconButton(
        icon: Icon(
          Icons.terminal_rounded,
          color: activeCount > 0 ? Theme.of(context).colorScheme.primary : null,
        ),
        tooltip: AppLocalizations.of(context)!.workerActivityTitle,
        onPressed: () => _showActivityPanel(context, ref),
      ),
    );
  }

  void _showActivityPanel(BuildContext context, WidgetRef ref) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.6,
      ),
      builder: (_) => ProviderScope(
        parent: ProviderScope.containerOf(context),
        child: const _WorkerActivityPanel(),
      ),
    );
  }
}

class _WorkerActivityPanel extends ConsumerWidget {
  const _WorkerActivityPanel();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activities = ref.watch(workerActivityNotifierProvider);
    final l10n = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;
    final ts = Theme.of(context).textTheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Handle bar
        Padding(
          padding: const EdgeInsets.only(top: 12, bottom: 8),
          child: Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: cs.onSurfaceVariant.withValues(alpha: 0.4),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ),
        // Title row
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              Icon(Icons.terminal_rounded, size: 20, color: cs.primary),
              const SizedBox(width: 8),
              Text(
                l10n.workerActivityTitle,
                style: ts.titleSmall?.copyWith(fontWeight: FontWeight.w600),
              ),
              const Spacer(),
              if (activities.isNotEmpty)
                TextButton(
                  onPressed: () => ref
                      .read(workerActivityNotifierProvider.notifier)
                      .clearAll(),
                  child: Text(l10n.clearAll),
                ),
            ],
          ),
        ),
        const Divider(height: 1),
        // Activity list
        if (activities.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 48),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.check_circle_outline_rounded,
                  size: 48,
                  color: cs.onSurfaceVariant.withValues(alpha: 0.3),
                ),
                const SizedBox(height: 12),
                Text(
                  l10n.workerActivityEmpty,
                  style: ts.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
                ),
              ],
            ),
          )
        else
          Flexible(
            child: ListView.separated(
              shrinkWrap: true,
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: activities.length,
              separatorBuilder: (_, __) => const Divider(height: 1, indent: 56),
              itemBuilder: (context, index) {
                final a = activities[index];
                return _WorkerActivityTile(activity: a);
              },
            ),
          ),
      ],
    );
  }
}

class _WorkerActivityTile extends StatelessWidget {
  const _WorkerActivityTile({required this.activity});

  final WorkerActivityEvent activity;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final ts = Theme.of(context).textTheme;

    final IconData icon;
    final Color iconColor;
    switch (activity.status) {
      case WorkerActivityStatus.executing:
        icon = Icons.sync_rounded;
        iconColor = cs.primary;
      case WorkerActivityStatus.completed:
        icon = Icons.check_circle_outline_rounded;
        iconColor = cs.primary;
      case WorkerActivityStatus.failed:
        icon = Icons.error_outline_rounded;
        iconColor = cs.error;
    }

    final duration = activity.durationMs;
    final durationText = duration != null
        ? '${(duration / 1000).toStringAsFixed(1)}s'
        : null;

    return ListTile(
      dense: true,
      leading: Icon(icon, size: 20, color: iconColor),
      title: Text(
        activity.displayCommand,
        style: ts.bodyMedium?.copyWith(fontWeight: FontWeight.w500),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(
        activity.argsSummary,
        style: ts.bodySmall?.copyWith(color: cs.onSurfaceVariant),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: activity.status == WorkerActivityStatus.executing
          ? SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: cs.primary,
              ),
            )
          : durationText != null
          ? Text(
              durationText,
              style: ts.labelSmall?.copyWith(color: cs.onSurfaceVariant),
            )
          : null,
    );
  }
}

// Removed AppBar

// ---------------------------------------------------------------------------
// Welcome screen (empty state)
// ---------------------------------------------------------------------------

class _WelcomeView extends StatelessWidget {
  const _WelcomeView({required this.l10n});

  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              l10n.chatWelcomeTitle,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w600,
                color: colorScheme.onSurface,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              l10n.chatWelcomeSubtitle,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _LoginPromptCard extends StatelessWidget {
  const _LoginPromptCard({required this.l10n});

  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colorScheme.outlineVariant, width: 1),
      ),
      child: Column(
        children: [
          Text(
            l10n.chatLoginPrompt,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: () => context.push(AppConstants.loginPath),
            child: Text(l10n.chatLoginButton),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Message list
// ---------------------------------------------------------------------------

enum _UserMessageAction { copy, edit }

enum _AssistantMessageAction {
  copyPlainText,
  copyPlainTextQuiet,
  copyMarkdown,
  regenerate,
}

class _MessageList extends StatelessWidget {
  const _MessageList({
    required this.messages,
    required this.scrollController,
    required this.onUserAction,
    required this.onAssistantAction,
    this.lastUsageTotalTokens,
    this.lastRequestTokens,
    this.lastResponseTokens,
    this.pendingInterrupt,
    this.isResuming = false,
  });

  final List<ChatMessage> messages;
  final ScrollController scrollController;
  final Future<void> Function(ChatMessage, _UserMessageAction) onUserAction;
  final Future<void> Function(ChatMessage, _AssistantMessageAction)
  onAssistantAction;
  final int? lastUsageTotalTokens;
  final int? lastRequestTokens;
  final int? lastResponseTokens;
  final InterruptData? pendingInterrupt;
  final bool isResuming;

  @override
  Widget build(BuildContext context) {
    // Extra items: messages + optional interrupt card + optional resuming indicator
    final interruptCard = pendingInterrupt;
    final extraCount = (interruptCard != null ? 1 : 0) + (isResuming ? 1 : 0);
    final totalCount = messages.length + extraCount;

    // Use LayoutBuilder so the ListView occupies the full available width.
    // Content is centred at ≤900 dp via symmetric horizontal padding derived
    // from the enclosing constraints.  This keeps Flutter's native desktop
    // scrollbar at the far-right edge of the screen (not at the right edge of
    // the 900 dp centre column).
    return LayoutBuilder(
      builder: (context, constraints) {
        // Chat content column width — centralised in core/responsive so the
        // sticky plan bar + input pill below stay perfectly aligned with the
        // message list. See kChatContentMaxWidth doc-comment for rationale.
        const double maxContentWidth = kChatContentMaxWidth;
        const double minSidePadding = 16.0;
        final hPad = ((constraints.maxWidth - maxContentWidth) / 2).clamp(
          minSidePadding,
          double.infinity,
        );
        return ListView.builder(
          controller: scrollController,
          padding: EdgeInsets.fromLTRB(hPad, 60, hPad, 12),
          cacheExtent: 1200,
          itemCount: totalCount,
          itemBuilder: (context, index) {
            if (index < messages.length) {
              final message = messages[index];
              final isLastAssistant =
                  index == messages.length - 1 &&
                  message.isAssistant &&
                  !message.isStreaming &&
                  interruptCard == null &&
                  !isResuming;

              // Use persisted usage from the message itself.
              // For the latest response, also accept the transient state value
              // (covers the window before persistence completes).
              UsageInfo? usage = message.usage;
              if (usage == null &&
                  isLastAssistant &&
                  lastUsageTotalTokens != null) {
                usage = UsageInfo(
                  totalTokens: lastUsageTotalTokens!,
                  requestTokens: lastRequestTokens ?? 0,
                  responseTokens: lastResponseTokens ?? 0,
                );
              }

              // Collect each assistant turn's usage up to and including this message
              // so the detail popup can display a conversation cumulative section.
              final displayUsage = message.isAssistant && !message.isStreaming
                  ? usage
                  : null;
              List<UsageInfo>? conversationUsages;
              if (displayUsage != null) {
                conversationUsages = [];
                for (var i = 0; i < index; i++) {
                  final m = messages[i];
                  if (m.isAssistant && !m.isStreaming && m.usage != null) {
                    conversationUsages.add(m.usage!);
                  }
                }
                conversationUsages.add(displayUsage);
              }

              return _MessageBubble(
                key: ValueKey(message.id),
                message: message,
                onUserAction: onUserAction,
                onAssistantAction: onAssistantAction,
                usage: displayUsage,
                conversationUsages: conversationUsages,
              );
            }

            final offsetIndex = index - messages.length;

            // Interrupt card comes first
            if (interruptCard != null && offsetIndex == 0) {
              return interruptCard.isToolAuthorization
                  ? ToolAuthCard(interrupt: interruptCard)
                  : ClarificationForm(interrupt: interruptCard);
            }

            // Resuming indicator (shown while awaiting resume response)
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      AppLocalizations.of(context)!.interruptResuming,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _MessageBubble extends StatefulWidget {
  const _MessageBubble({
    super.key,
    required this.message,
    required this.onUserAction,
    required this.onAssistantAction,
    this.usage,
    this.conversationUsages,
  });

  final ChatMessage message;
  final Future<void> Function(ChatMessage, _UserMessageAction) onUserAction;
  final Future<void> Function(ChatMessage, _AssistantMessageAction)
  onAssistantAction;
  final UsageInfo? usage;
  final List<UsageInfo>? conversationUsages;

  @override
  State<_MessageBubble> createState() => _MessageBubbleState();
}

class _MessageBubbleState extends State<_MessageBubble>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => !widget.message.isStreaming;

  @override
  void didUpdateWidget(_MessageBubble oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.message.isStreaming && !widget.message.isStreaming) {
      updateKeepAlive();
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isUser = widget.message.isUser;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: RepaintBoundary(
        child: isUser
            ? _UserMessageRow(
                message: widget.message,
                colorScheme: colorScheme,
                textStyle: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onPrimary,
                  height: 1.5,
                ),
                onSelected: (action) =>
                    widget.onUserAction(widget.message, action),
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Wrap all selectable content (text + tool cards) in a
                  // single SelectionArea so the user can drag-select across
                  // interleaved segments.  Streaming content is excluded
                  // because the rapid re-parsing makes selection unstable
                  // (standard behaviour in ChatGPT / Claude).
                  _buildSelectableContent(
                    context,
                    widget.message,
                    theme,
                    colorScheme,
                  ),
                  if (widget.message.generatedImages.isNotEmpty)
                    GeneratedImagesGallery(
                      images: widget.message.generatedImages,
                      markdownContent: widget.message.content,
                    ),
                  if (widget.message.activatedSkills.isNotEmpty)
                    _ActivatedSkillsRow(skills: widget.message.activatedSkills),
                  // Collapsed workflow summary — inline between content and
                  // action bar so it doesn't waste a separate line.
                  if (!widget.message.isStreaming &&
                      widget.message.workflowSteps.isNotEmpty)
                    _WorkflowStepsIndicator(
                      steps: widget.message.workflowSteps,
                      isStreaming: false,
                      totalDurationMs: widget.message.totalDurationMs,
                    ),
                  if (!widget.message.isStreaming &&
                      widget.message.remoteToolStatuses.isNotEmpty)
                    _RemoteToolStatusIndicator(
                      statuses: widget.message.remoteToolStatuses,
                      isStreaming: false,
                    ),
                  const SizedBox(height: 4),
                  _MessageActionButton(
                    isStreaming: widget.message.isStreaming,
                    onAssistantSelected: (action) =>
                        widget.onAssistantAction(widget.message, action),
                    usage: widget.usage,
                    conversationUsages: widget.conversationUsages,
                    citations: widget.message.citations,
                  ),
                  if (widget.message.relatedImages.isNotEmpty)
                    _RelatedImagesGallery(images: widget.message.relatedImages),
                  if (widget.message.relatedVideos.isNotEmpty)
                    _VideoRecommendationsRow(
                      videos: widget.message.relatedVideos,
                    ),
                ],
              ),
      ),
    );
  }
}

/// Builds an interleaved list of text segments and tool-call cards, ordered by
/// the real execution timeline.  Each [ToolCallItem.textOffset] records how
/// many characters of text the agent had produced *before* invoking that tool.
/// We split the full text at those offsets so the cards appear inline.

/// Builds an [AppMarkdown] widget that linkifies local file paths and handles
/// `file://` tap actions (open with default app).
Widget _buildLinkedMarkdown(
  String data, {
  bool isStreaming = false,
}) {
  return AppMarkdown(
    data: linkifyFilePaths(data),
    isStreaming: isStreaming,
    onLinkTap: (url, title) async {
      if (isFileUrl(url)) {
        handleFileUrlTap(url);
        return;
      }
      final uri = Uri.tryParse(url);
      if (uri == null) return;
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    },
  );
}

/// Wraps the interleaved content in a [SelectionArea] for finalized messages
/// so the user can drag-select / long-press to select text across all text
/// segments (including across tool-call card boundaries).  During streaming
/// the content is returned without a selection wrapper.
Widget _buildSelectableContent(
  BuildContext context,
  ChatMessage message,
  ThemeData theme,
  ColorScheme colorScheme,
) {
  final children = _buildInterleavedContent(
    context,
    message,
    theme,
    colorScheme,
  );

  final column = Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: children,
  );

  if (message.isStreaming) {
    return column;
  }

  return SelectionArea(child: column);
}

List<Widget> _buildInterleavedContent(
  BuildContext context,
  ChatMessage message,
  ThemeData theme,
  ColorScheme colorScheme,
) {
  // Streaming with no content yet → show typing indicator.
  if (message.isStreaming &&
      message.content.isEmpty &&
      message.toolCalls.isEmpty) {
    return [
      // Show thinking bubble while reasoning tokens arrive before text.
      if (message.thinkingContent != null &&
          message.thinkingContent!.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: _ThinkingBubble(
            content: message.thinkingContent!,
            isStreaming: true,
          ),
        ),
      // Compact workflow progress (memory retrieval, model call, …).
      if (message.workflowSteps.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: _WorkflowStepsIndicator(
            steps: message.workflowSteps,
            isStreaming: true,
          ),
        ),
      if (message.remoteToolStatuses.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: _RemoteToolStatusIndicator(
            statuses: message.remoteToolStatuses,
            isStreaming: true,
          ),
        ),
      for (final approval in message.autoApprovals)
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.xs),
          child: _AutoApprovalChip(item: approval),
        ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: _TypingIndicator(color: colorScheme.onSurfaceVariant),
      ),
    ];
  }

  final thinkingWidget =
      (message.thinkingContent != null && message.thinkingContent!.isNotEmpty)
      ? Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: _ThinkingBubble(
            content: message.thinkingContent!,
            isStreaming: message.isStreaming,
          ),
        )
      : null;

  // Workflow steps persist after streaming as a collapsed row.
  final workflowWidget =
      (message.isStreaming && message.workflowSteps.isNotEmpty)
      ? Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: _WorkflowStepsIndicator(
            steps: message.workflowSteps,
            isStreaming: message.isStreaming,
          ),
        )
      : null;

  // Remote PC tool execution status indicators.
  final remoteToolWidget =
      (message.isStreaming && message.remoteToolStatuses.isNotEmpty)
      ? Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: _RemoteToolStatusIndicator(
            statuses: message.remoteToolStatuses,
            isStreaming: message.isStreaming,
          ),
        )
      : null;

  // No tool calls → render a single markdown block (fast path).
  if (message.toolCalls.isEmpty) {
    return [
      if (thinkingWidget != null) thinkingWidget,
      if (workflowWidget != null) workflowWidget,
      if (remoteToolWidget != null) remoteToolWidget,
      for (final approval in message.autoApprovals)
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.xs),
          child: _AutoApprovalChip(item: approval),
        ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: _buildLinkedMarkdown(
          message.content,
          isStreaming: message.isStreaming,
        ),
      ),
    ];
  }

  // Sort tool calls by textOffset to respect execution order.
  final sortedCalls = [...message.toolCalls]
    ..sort((a, b) => a.textOffset.compareTo(b.textOffset));

  final widgets = <Widget>[];
  final remainingApprovals = List<AutoApprovalItem>.of(message.autoApprovals);
  // Thinking bubble + workflow steps always appear first, before any text or tool cards.
  if (thinkingWidget != null) widgets.add(thinkingWidget);
  if (workflowWidget != null) widgets.add(workflowWidget);
  if (remoteToolWidget != null) widgets.add(remoteToolWidget);
  int cursor = 0;

  for (final tc in sortedCalls) {
    // Text segment before this tool call.
    final offset = tc.textOffset.clamp(0, message.content.length);
    if (offset > cursor) {
      final segment = message.content.substring(cursor, offset);
      if (segment.trim().isNotEmpty) {
        widgets.add(
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: _buildLinkedMarkdown(segment),
          ),
        );
      }
      cursor = offset;
    }
    // Tool call card.
    final approvalIndex = remainingApprovals.indexWhere(
      (approval) => approval.toolName == tc.toolName,
    );
    if (approvalIndex >= 0) {
      final approval = remainingApprovals.removeAt(approvalIndex);
      widgets.add(
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.xs),
          child: _AutoApprovalChip(item: approval),
        ),
      );
    }
    final toolDisplay = getToolDisplay(tc.toolName);
    // TODO(ui): re-enable compact routing once visual stratification is finalised.
    // For now all tools use the expandable card so users can always inspect args/results.
    if (toolDisplay.mode == ToolDisplayMode.hidden) continue;
    widgets.add(
      Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: _ToolCallCard(
          toolCall: tc,
          display: toolDisplay,
          messageId: message.id,
        ),
      ),
    );
  }

  for (final approval in remainingApprovals) {
    widgets.add(
      Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.xs),
        child: _AutoApprovalChip(item: approval),
      ),
    );
  }

  // Remaining text after the last tool call.
  if (cursor < message.content.length) {
    final remaining = message.content.substring(cursor);
    if (remaining.trim().isNotEmpty) {
      widgets.add(
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: _buildLinkedMarkdown(
            remaining,
            isStreaming: message.isStreaming,
          ),
        ),
      );
    }
  }

  return widgets;
}

// ---------------------------------------------------------------------------
// Thinking / reasoning bubble
//
// Renders the model's extended reasoning content (ThinkingPartDelta tokens)
// in a collapsible card above the assistant's final response.  Collapsed to
// a single-line header by default so it doesn't crowd the response; the user
// can expand to read the full chain-of-thought.
// ---------------------------------------------------------------------------

class _ThinkingBubble extends StatefulWidget {
  const _ThinkingBubble({required this.content, required this.isStreaming});
  final String content;
  final bool isStreaming;

  @override
  State<_ThinkingBubble> createState() => _ThinkingBubbleState();
}

class _ThinkingBubbleState extends State<_ThinkingBubble>
    with SingleTickerProviderStateMixin {
  bool _expanded = false;
  late final AnimationController _pulseController;
  late final Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    _pulseAnimation = Tween<double>(begin: 0.4, end: 1.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
    if (widget.isStreaming) _pulseController.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(_ThinkingBubble old) {
    super.didUpdateWidget(old);
    // Auto-collapse once streaming finishes so the response gets focus.
    if (old.isStreaming && !widget.isStreaming && _expanded) {
      setState(() => _expanded = false);
    }
    if (widget.isStreaming && !_pulseController.isAnimating) {
      _pulseController.repeat(reverse: true);
    } else if (!widget.isStreaming && _pulseController.isAnimating) {
      _pulseController.stop();
      _pulseController.value = 1.0;
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Header — minimal inline tap target.
          GestureDetector(
            onTap: () => setState(() => _expanded = !_expanded),
            behavior: HitTestBehavior.opaque,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Animated pulse dot while streaming; static icon otherwise.
                  if (widget.isStreaming)
                    AnimatedBuilder(
                      animation: _pulseAnimation,
                      builder: (_, __) => Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: cs.primary.withValues(
                            alpha: _pulseAnimation.value,
                          ),
                        ),
                      ),
                    )
                  else
                    Icon(
                      _expanded
                          ? Icons.expand_less_rounded
                          : Icons.expand_more_rounded,
                      size: 14,
                      color: cs.onSurfaceVariant.withValues(alpha: 0.5),
                    ),
                  const SizedBox(width: 6),
                  Text(
                    l10n.thinkingLabel,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: cs.onSurfaceVariant.withValues(alpha: 0.7),
                      fontWeight: FontWeight.w500,
                      fontSize: 11,
                    ),
                  ),
                  if (widget.isStreaming) ...[
                    const SizedBox(width: 6),
                    SizedBox(
                      width: 8,
                      height: 8,
                      child: CircularProgressIndicator(
                        strokeWidth: 1.2,
                        color: cs.onSurfaceVariant.withValues(alpha: 0.4),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          // Body — blockquote-style with left accent border.
          AnimatedSize(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
            alignment: Alignment.topLeft,
            child: _expanded
                ? SelectionContainer.disabled(
                    child: Container(
                      margin: const EdgeInsets.only(top: 2, bottom: 4),
                      padding: const EdgeInsets.only(
                        left: 12,
                        top: 8,
                        bottom: 8,
                        right: 8,
                      ),
                      decoration: BoxDecoration(
                        border: Border(
                          left: BorderSide(
                            width: 2,
                            color: cs.primary.withValues(alpha: 0.3),
                          ),
                        ),
                      ),
                      constraints: const BoxConstraints(maxHeight: 280),
                      child: SingleChildScrollView(
                        child: SelectableText(
                          widget.content,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: cs.onSurfaceVariant.withValues(alpha: 0.8),
                            height: 1.6,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ),
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Sticky plan execution bar
//
// Floats just above the chat input while the agent is executing a multi-step
// plan.  Unlike the inline _PlanProgressPanel (which is embedded at the top
// of the message and scrolls away), this widget stays fixed at the bottom of
// the screen so the user always sees real-time step progress.
// ---------------------------------------------------------------------------
// _AgentLearningPanel — inline collapsible panel showing accumulated
// agent self-learning events (memory updates, skill patches, etc.)
// ---------------------------------------------------------------------------

class _AgentLearningPanel extends StatefulWidget {
  const _AgentLearningPanel({
    required this.items,
    required this.onUndo,
    required this.l10n,
  });

  final List<AgentLearnedItem> items;
  final void Function(String itemId) onUndo;
  final AppLocalizations l10n;

  @override
  State<_AgentLearningPanel> createState() => _AgentLearningPanelState();
}

class _AgentLearningPanelState extends State<_AgentLearningPanel> {
  final _isDesktop = isDesktopPlatform;
  bool _expanded = false;

  String _labelForCategory(String category) {
    switch (category) {
      case 'memory':
        return widget.l10n.agentLearnedMemory;
      case 'skill_patch':
        return widget.l10n.agentLearnedSkillPatch;
      case 'skill_suggestion':
        return widget.l10n.agentLearnedSkillSuggestion;
      case 'experience_lesson':
        return widget.l10n.agentLearnedExperienceLesson;
      case 'failure_lesson':
        return widget.l10n.agentLearnedFailureLesson;
      default:
        return category;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.only(left: 12, right: 12, bottom: 4),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header pill — self-sizing, left-aligned
            Container(
              decoration: BoxDecoration(
                color: cs.surfaceContainerHigh.withValues(alpha: 0.9),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: cs.outlineVariant.withValues(alpha: 0.4),
                  width: 0.5,
                ),
              ),
              child: InkWell(
                splashFactory: _isDesktop ? NoSplash.splashFactory : null,
                highlightColor: _isDesktop ? Colors.transparent : null,
                onTap: () => setState(() => _expanded = !_expanded),
                borderRadius: BorderRadius.circular(16),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.auto_awesome_outlined,
                        size: 14,
                        color: cs.onSurfaceVariant,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '${widget.l10n.agentLearnedTitle} (${widget.items.length})',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: cs.onSurface,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        _expanded
                            ? Icons.keyboard_arrow_up_rounded
                            : Icons.keyboard_arrow_down_rounded,
                        size: 14,
                        color: cs.onSurfaceVariant,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            // Expanded list
            AnimatedSize(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOut,
              alignment: Alignment.topLeft,
              child: _expanded
                  ? Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Container(
                        decoration: BoxDecoration(
                          color: cs.surfaceContainerLow,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: cs.outlineVariant.withValues(alpha: 0.5),
                          ),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            for (int i = 0; i < widget.items.length; i++) ...[
                              if (i > 0)
                                Divider(
                                  height: 1,
                                  thickness: 0.5,
                                  color: cs.outlineVariant.withValues(
                                    alpha: 0.3,
                                  ),
                                ),
                              _AgentLearningItem(
                                item: widget.items[i],
                                categoryLabel: _labelForCategory(
                                  widget.items[i].category,
                                ),
                                undoLabel: widget.l10n.agentLearnedUndo,
                                onUndo:
                                    widget.items[i].memKey != null &&
                                        !widget.items[i].undone
                                    ? () => widget.onUndo(widget.items[i].id)
                                    : null,
                              ),
                            ],
                          ],
                        ),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }
}

class _AgentLearningItem extends StatelessWidget {
  const _AgentLearningItem({
    required this.item,
    required this.categoryLabel,
    required this.undoLabel,
    this.onUndo,
  });

  final AgentLearnedItem item;
  final String categoryLabel;
  final String undoLabel;
  final VoidCallback? onUndo;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final isUndone = item.undone;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Content
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  categoryLabel,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: isUndone
                        ? cs.onSurface.withValues(alpha: 0.38)
                        : cs.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  item.summary,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: isUndone
                        ? cs.onSurface.withValues(alpha: 0.38)
                        : cs.onSurface,
                    decoration: isUndone ? TextDecoration.lineThrough : null,
                  ),
                ),
              ],
            ),
          ),
          // Undo button
          if (onUndo != null)
            Padding(
              padding: const EdgeInsets.only(left: 8),
              child: SizedBox(
                width: 28,
                height: 28,
                child: IconButton(
                  padding: EdgeInsets.zero,
                  iconSize: 14,
                  tooltip: undoLabel,
                  onPressed: onUndo,
                  icon: Icon(
                    Icons.undo_rounded,
                    color: cs.error.withValues(alpha: 0.7),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// _StickyPlanBar — sticky plan execution progress bar
//
// Collapsed by default (shows progress ring + label + counter + current step
// name).  Tap the header to expand and see every individual step row.
// ---------------------------------------------------------------------------

class _StickyPlanBar extends StatefulWidget {
  const _StickyPlanBar({
    required this.l10n,
    required this.steps,
    required this.onDismiss,
    required this.showResumeAction,
    required this.onResume,
  });
  final AppLocalizations l10n;
  final List<PlanStep> steps;
  final VoidCallback onDismiss;
  final bool showResumeAction;
  final VoidCallback onResume;

  @override
  State<_StickyPlanBar> createState() => _StickyPlanBarState();
}

class _StickyPlanBarState extends State<_StickyPlanBar> {
  final _isDesktop = isDesktopPlatform;

  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    if (widget.steps.isEmpty) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final doneCount = widget.steps
        .where((s) => s.status == PlanStepStatus.done)
        .length;
    final total = widget.steps.length;

    return Padding(
      padding: const EdgeInsets.only(left: 12, right: 12, bottom: 12),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              decoration: BoxDecoration(
                color: cs.surfaceContainerHigh.withValues(alpha: 0.9),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: cs.outlineVariant.withValues(alpha: 0.4),
                  width: 0.5,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  InkWell(
                    splashFactory: _isDesktop ? NoSplash.splashFactory : null,
                    highlightColor: _isDesktop ? Colors.transparent : null,
                    onTap: () => setState(() => _expanded = !_expanded),
                    borderRadius: BorderRadius.circular(16),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.account_tree_rounded,
                            size: 14,
                            color: cs.primary,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '执行计划 ($doneCount/$total)',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: cs.onSurface,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Icon(
                            _expanded
                                ? Icons.keyboard_arrow_up_rounded
                                : Icons.keyboard_arrow_down_rounded,
                            size: 14,
                            color: cs.onSurfaceVariant,
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (widget.showResumeAction && !_expanded) ...[
                    Container(
                      width: 1,
                      height: 12,
                      color: cs.outlineVariant.withValues(alpha: 0.5),
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                    ),
                    InkWell(
                      onTap: widget.onResume,
                      borderRadius: BorderRadius.circular(16),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 6,
                        ),
                        child: Text(
                          widget.l10n.chatResumePlan,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: cs.tertiary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                  Container(
                    width: 1,
                    height: 12,
                    color: cs.outlineVariant.withValues(alpha: 0.5),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                  ),
                  InkWell(
                    onTap: widget.onDismiss,
                    borderRadius: BorderRadius.circular(16),
                    child: Padding(
                      padding: const EdgeInsets.only(
                        left: 6,
                        right: 10,
                        top: 6,
                        bottom: 6,
                      ),
                      child: Icon(
                        Icons.close_rounded,
                        size: 14,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOut,
              alignment: Alignment.bottomLeft,
              child: _expanded
                  ? Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Container(
                        decoration: BoxDecoration(
                          color: cs.surfaceContainerLow,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: cs.outlineVariant.withValues(alpha: 0.5),
                          ),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (widget.showResumeAction) ...[
                              Row(
                                children: [
                                  const Spacer(),
                                  GestureDetector(
                                    onTap: widget.onResume,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: cs.tertiaryContainer,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Text(
                                        widget.l10n.chatResumePlan,
                                        style: theme.textTheme.labelSmall
                                            ?.copyWith(
                                              color: cs.onTertiaryContainer,
                                              fontWeight: FontWeight.w600,
                                            ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                            ],
                            ...widget.steps.asMap().entries.map((e) {
                              return _PlanStepRow(
                                step: e.value,
                                index: e.key,
                                isLast: e.key == widget.steps.length - 1,
                                theme: theme,
                                colorScheme: cs,
                              );
                            }).toList(),
                          ],
                        ),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Plan progress panel
//
// Displayed at the TOP of each assistant message that has a non-empty
// planSteps list.  Shows a compact vertical timeline of all plan steps with
// real-time status icons that update as plan_update SSE events arrive.
// ---------------------------------------------------------------------------

/// Compact plan-progress panel shown above the assistant message content
/// when the agent is executing a multi-step plan.
///
/// Each step has a status indicator:
///   ○  pending   (dim outline circle)
///   →  running   (small indeterminate progress ring)
///   ✓  done      (filled check in primary colour)
///   ✗  failed    (cancel icon in error colour)
///
/// A header row shows "执行计划  N/total" so the user always knows the
/// overall progress at a glance.
/// A single row inside [_PlanProgressPanel] — shows a status icon and the
/// step title.  The running step gets a bold style and a spinner; done steps
/// get a muted tick; failed steps are struck through.
class _PlanStepRow extends StatelessWidget {
  const _PlanStepRow({
    required this.step,
    required this.index,
    required this.isLast,
    required this.theme,
    required this.colorScheme,
  });

  final PlanStep step;
  final int index;
  final bool isLast;
  final ThemeData theme;
  final ColorScheme colorScheme;

  @override
  Widget build(BuildContext context) {
    final color = switch (step.status) {
      PlanStepStatus.done => AppColors.planStepDone(colorScheme),
      PlanStepStatus.running => colorScheme.tertiary,
      PlanStepStatus.evaluating => colorScheme.tertiary,
      PlanStepStatus.failed => colorScheme.error,
      PlanStepStatus.interrupted => colorScheme.tertiary,
      PlanStepStatus.pending => colorScheme.outlineVariant,
    };

    final textColor = switch (step.status) {
      PlanStepStatus.done => colorScheme.onSurface.withValues(alpha: 0.75),
      PlanStepStatus.running => colorScheme.onSurface,
      PlanStepStatus.evaluating => colorScheme.onSurface,
      PlanStepStatus.failed => colorScheme.error,
      PlanStepStatus.interrupted => colorScheme.onSurface,
      PlanStepStatus.pending => colorScheme.onSurfaceVariant,
    };

    return Padding(
      padding: const EdgeInsets.only(top: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Status indicator (fixed 18×18 bounding box)
          SizedBox(
            width: 18,
            height: 18,
            child: Center(
              child: switch (step.status) {
                PlanStepStatus.running => SizedBox.square(
                  dimension: 13,
                  child: CircularProgressIndicator(
                    strokeWidth: 1.5,
                    valueColor: AlwaysStoppedAnimation<Color>(color),
                  ),
                ),
                // Evaluating uses the same spinner as running (the LLM-as-judge
                // gate is still in-flight work) — only the row label below
                // adds a "评估中…" suffix so users see why progress paused
                // between the chat-completion phase and the next step.
                PlanStepStatus.evaluating => SizedBox.square(
                  dimension: 13,
                  child: CircularProgressIndicator(
                    strokeWidth: 1.5,
                    valueColor: AlwaysStoppedAnimation<Color>(color),
                  ),
                ),
                PlanStepStatus.done => Icon(
                  Icons.check_circle_rounded,
                  size: 15,
                  color: color,
                ),
                PlanStepStatus.failed => Icon(
                  Icons.cancel_rounded,
                  size: 14,
                  color: color,
                ),
                PlanStepStatus.interrupted => Icon(
                  Icons.pause_circle_rounded,
                  size: 15,
                  color: color,
                ),
                PlanStepStatus.pending => Icon(
                  Icons.radio_button_unchecked_rounded,
                  size: 13,
                  color: color,
                ),
              },
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              step.status == PlanStepStatus.evaluating
                  ? '${index + 1}. ${step.title}  ·  评估中…'
                  : '${index + 1}. ${step.title}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: textColor,
                fontWeight:
                    (step.status == PlanStepStatus.running ||
                        step.status == PlanStepStatus.evaluating)
                    ? FontWeight.w600
                    : FontWeight.normal,
                decoration: step.status == PlanStepStatus.failed
                    ? TextDecoration.lineThrough
                    : TextDecoration.none,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

/// Compact row of chips shown below the AI response when one or more Agent
/// Skills were activated during the turn (progressive disclosure Tier 2).
/// Each chip shows the skill name, confirming to the user that specialised
/// instructions guided the response.  Hidden during streaming and when no
/// skills were activated.
class _ActivatedSkillsRow extends ConsumerWidget {
  const _ActivatedSkillsRow({required this.skills});

  final List<String> skills;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(top: 6, left: 4),
      child: Wrap(
        spacing: 4,
        runSpacing: 4,
        children: skills.map((name) {
          return ActionChip(
            avatar: Icon(
              Icons.auto_awesome_rounded,
              size: 12,
              color: colorScheme.onSecondaryContainer,
            ),
            label: Text(
              name,
              style: TextStyle(
                fontSize: 11,
                color: colorScheme.onSecondaryContainer,
              ),
            ),
            backgroundColor: colorScheme.secondaryContainer,
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 0),
            visualDensity: VisualDensity.compact,
            side: BorderSide.none,
            onPressed: () => _showSkillDetail(context, name),
          );
        }).toList(),
      ),
    );
  }

  void _showSkillDetail(BuildContext context, String skillName) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _SkillDetailSheet(skillName: skillName),
    );
  }
}

class _SkillDetailSheet extends ConsumerWidget {
  const _SkillDetailSheet({required this.skillName});

  final String skillName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(skillNotifierProvider);
    final colorScheme = Theme.of(context).colorScheme;
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;

    UserSkill? skill;
    if (state is SkillLoaded) {
      final matches = state.skills.where((s) => s.name == skillName);
      skill = matches.isEmpty ? null : matches.first;
    }

    final hasBody = skill != null && skill.body.isNotEmpty;

    return DraggableScrollableSheet(
      initialChildSize: hasBody ? 0.62 : 0.35,
      minChildSize: 0.25,
      maxChildSize: 0.92,
      expand: false,
      builder: (ctx, scrollController) {
        return Column(
          children: [
            // Drag handle
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Container(
                  width: 32,
                  height: 4,
                  decoration: BoxDecoration(
                    color: colorScheme.onSurfaceVariant.withOpacity(0.3),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
            ),
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: colorScheme.secondaryContainer,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.auto_awesome_rounded,
                      size: 20,
                      color: colorScheme.onSecondaryContainer,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          skillName,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          l10n.skillDetailSubtitle,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            // Content
            Expanded(
              child: _buildSheetContent(
                ctx,
                state,
                skill,
                scrollController,
                colorScheme,
                theme,
                l10n,
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildSheetContent(
    BuildContext context,
    SkillState state,
    UserSkill? skill,
    ScrollController scrollController,
    ColorScheme colorScheme,
    ThemeData theme,
    AppLocalizations l10n,
  ) {
    if (state is SkillLoading) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      );
    }

    if (skill == null) {
      return SingleChildScrollView(
        controller: scrollController,
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.info_outline_rounded,
              size: 16,
              color: colorScheme.onSurfaceVariant,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                l10n.skillDetailBuiltinNote,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  height: 1.5,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return ListView(
      controller: scrollController,
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      children: [
        if (skill.description.isNotEmpty)
          Text(
            skill.description,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
              height: 1.6,
            ),
          ),
        if (skill.body.isNotEmpty) ...[
          if (skill.description.isNotEmpty) const SizedBox(height: 20),
          Row(
            children: [
              Icon(
                Icons.description_outlined,
                size: 13,
                color: colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 5),
              Text(
                l10n.skillDetailInstructionsLabel,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.4,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: colorScheme.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: colorScheme.outlineVariant.withOpacity(0.5),
              ),
            ),
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
            child: SelectionArea(
              child: AppMarkdown(
                data: skill.body,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurface,
                  height: 1.5,
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Wraps the right-aligned user bubble in a full-width gesture surface so a
/// tap on the empty space beside the bubble (within the same chat row) also
/// opens the copy/edit menu. Without this wrapper, only the bubble itself is
/// hit-testable, making it awkward to invoke the menu on long collapsed
/// messages.
class _UserMessageRow extends StatefulWidget {
  const _UserMessageRow({
    required this.message,
    required this.colorScheme,
    required this.textStyle,
    required this.onSelected,
  });

  final ChatMessage message;
  final ColorScheme colorScheme;
  final TextStyle? textStyle;
  final Future<void> Function(_UserMessageAction) onSelected;

  @override
  State<_UserMessageRow> createState() => _UserMessageRowState();
}

class _UserMessageRowState extends State<_UserMessageRow> {
  // Stable key so the surface state (expanded/copied) survives rebuilds and
  // so the row can call into the surface's public showMenu() entry point.
  final GlobalKey<_UserMessageSurfaceState> _surfaceKey =
      GlobalKey<_UserMessageSurfaceState>();

  void _openMenu() {
    final state = _surfaceKey.currentState;
    final ctx = _surfaceKey.currentContext;
    if (state == null || ctx == null) return;
    // Anchor the popup menu to the bubble itself rather than the row, so the
    // menu visually attaches to the bubble regardless of where the user
    // tapped within the row.
    state.openMenu(ctx);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      // translucent so that taps on the empty area beside the bubble still
      // reach this handler, while gestures inside the bubble (text selection
      // via SelectionArea) pass through unimpeded.
      behavior: HitTestBehavior.translucent,
      onTap: _openMenu,
      onLongPress: _openMenu,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Flexible(
            child: _UserMessageSurface(
              key: _surfaceKey,
              message: widget.message,
              colorScheme: widget.colorScheme,
              textStyle: widget.textStyle,
              onSelected: widget.onSelected,
            ),
          ),
        ],
      ),
    );
  }
}

class _UserMessageSurface extends StatefulWidget {
  const _UserMessageSurface({
    super.key,
    required this.message,
    required this.colorScheme,
    required this.textStyle,
    required this.onSelected,
  });

  final ChatMessage message;
  final ColorScheme colorScheme;
  final TextStyle? textStyle;
  final Future<void> Function(_UserMessageAction) onSelected;

  @override
  State<_UserMessageSurface> createState() => _UserMessageSurfaceState();
}

class _UserMessageSurfaceState extends State<_UserMessageSurface> {
  bool _copied = false;

  /// Whether a long message is currently expanded.
  bool _expanded = false;

  /// Messages whose content exceeds this character count are condensed to
  /// [_kCollapseMaxLines] lines by default to keep the chat list scannable.
  static const int _kCollapseThreshold = 150;
  static const int _kCollapseMaxLines = 5;

  bool get _isLong => widget.message.content.length > _kCollapseThreshold;

  /// Public entry point so the surrounding [_UserMessageRow] can route
  /// taps that hit the empty space beside the bubble through the same
  /// menu pipeline used by the bubble's own gestures.
  Future<void> openMenu(BuildContext context) => _showMenu(context);

  Future<void> _showMenu(BuildContext context) async {
    final itemBox = context.findRenderObject() as RenderBox?;
    final overlayBox =
        Overlay.of(context).context.findRenderObject() as RenderBox?;
    if (itemBox == null || overlayBox == null) return;

    final itemRect = Rect.fromPoints(
      itemBox.localToGlobal(Offset.zero, ancestor: overlayBox),
      itemBox.localToGlobal(
        itemBox.size.bottomRight(Offset.zero),
        ancestor: overlayBox,
      ),
    );

    final selected = await showMenu<_UserMessageAction>(
      context: context,
      position: RelativeRect.fromRect(itemRect, Offset.zero & overlayBox.size),
      items: [
        PopupMenuItem<_UserMessageAction>(
          value: _UserMessageAction.copy,
          child: Text(AppLocalizations.of(context)!.chatMessageCopy),
        ),
        PopupMenuItem<_UserMessageAction>(
          value: _UserMessageAction.edit,
          child: Text(AppLocalizations.of(context)!.chatMessageEdit),
        ),
      ],
    );

    if (selected != null) {
      await widget.onSelected(selected);
      if (selected == _UserMessageAction.copy && mounted) {
        setState(() => _copied = true);
        await Future<void>.delayed(const Duration(seconds: 2));
        if (mounted) setState(() => _copied = false);
      }
    }
  }

  /// Build context-menu items for [SelectionArea.contextMenuBuilder].
  ///
  /// Injects a custom "Edit & Resend" button alongside the platform-default
  /// Copy / Select All actions.  Works on both mobile (selection toolbar) and
  /// desktop (right-click context menu).
  Widget _buildContextMenu(
    BuildContext context,
    SelectableRegionState selectableRegionState,
  ) {
    final l10n = AppLocalizations.of(context)!;
    final buttonItems = selectableRegionState.contextMenuButtonItems.toList();

    // Append our custom "Edit & Resend" action after the default items.
    buttonItems.add(
      ContextMenuButtonItem(
        label: l10n.chatMessageEdit,
        onPressed: () {
          // Close the context menu first.
          ContextMenuController.removeAny();
          widget.onSelected(_UserMessageAction.edit);
        },
      ),
    );

    return AdaptiveTextSelectionToolbar.buttonItems(
      anchors: selectableRegionState.contextMenuAnchors,
      buttonItems: buttonItems,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cs = widget.colorScheme;

    return ConstrainedBox(
      constraints: BoxConstraints(
        // Cap at 600 dp on wide screens; stay at 75 % on narrow ones.
        maxWidth: min(MediaQuery.sizeOf(context).width * 0.75, 600.0),
      ),
      child: Material(
        color: cs.primary,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.message.attachments.isNotEmpty) ...[
                _MessageAttachmentGrid(
                  attachments: widget.message.attachments,
                  messageId: widget.message.id,
                ),
                if (widget.message.content.isNotEmpty)
                  const SizedBox(height: 8),
              ],
              if (widget.message.content.isNotEmpty)
                SelectionArea(
                  contextMenuBuilder: _buildContextMenu,
                  child: Text(
                    widget.message.content,
                    style: widget.textStyle,
                    maxLines: (_isLong && !_expanded)
                        ? _kCollapseMaxLines
                        : null,
                    overflow: (_isLong && !_expanded)
                        ? TextOverflow.ellipsis
                        : TextOverflow.clip,
                  ),
                ),
              // Expand / collapse indicator — only for long messages.
              // Wrapped in its own GestureDetector so a tap on the chevron
              // toggles expansion without bubbling up to the bubble's
              // InkWell (which would open the menu instead).
              if (_isLong)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Semantics(
                    button: true,
                    label: _expanded
                        ? l10n.thinkingCollapse
                        : l10n.thinkingExpand,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => setState(() => _expanded = !_expanded),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _expanded
                                ? l10n.thinkingCollapse
                                : l10n.thinkingExpand,
                            style: widget.textStyle?.copyWith(
                              fontSize: 12,
                              color: cs.onPrimary.withValues(alpha: 0.65),
                            ),
                          ),
                          const SizedBox(width: 2),
                          Icon(
                            _expanded
                                ? Icons.expand_less_rounded
                                : Icons.expand_more_rounded,
                            size: 14,
                            color: cs.onPrimary.withValues(alpha: 0.65),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              if (_copied)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Icon(
                    Icons.check_rounded,
                    size: 14,
                    color: cs.onPrimary.withValues(alpha: 0.8),
                  ),
                ),
              // Supplement-bubble badges (constraint #19).
              // Three independent flags can light up:
              //   • isSupplement              → "↩ 补充"
              //   • supplementAcknowledged    → "✓ 已采纳"
              //   • supplementAutoSent        → "↩ 自动续发"
              if (widget.message.isSupplement ||
                  widget.message.supplementAcknowledged ||
                  widget.message.supplementAutoSent)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      if (widget.message.isSupplement)
                        _SupplementChip(
                          label: l10n.supplementBubbleBadge,
                          colorScheme: cs,
                        ),
                      if (widget.message.supplementAcknowledged)
                        _SupplementChip(
                          label: l10n.supplementBubbleAcknowledged,
                          colorScheme: cs,
                          highlight: true,
                        ),
                      if (widget.message.supplementAutoSent)
                        _SupplementChip(
                          label: l10n.supplementBubbleAutoSent,
                          colorScheme: cs,
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
// ---------------------------------------------------------------------------

/// Minimal single-line indicator for routine/internal tools (compact tier).
///
/// Unlike [_ToolCallCard], this does not expand/collapse — it simply shows the
/// tool's category icon, human-readable label, and a subtle done/running state.
/// This keeps the message flow clean for tools like `save_draft` or
/// `activate_skill` that run frequently but have little user-visible value.
class _CompactToolIndicator extends StatelessWidget {
  const _CompactToolIndicator({required this.toolCall, required this.display});

  final ToolCallItem toolCall;
  final ToolDisplayInfo display;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDone = toolCall.hasResult;
    final isTerminated = toolCall.result == '[terminated]';

    final locale = Localizations.localeOf(context);
    final label = locale.languageCode == 'zh'
        ? display.labelZh
        : display.labelEn;

    final iconColor = isTerminated
        ? colorScheme.onSurfaceVariant.withValues(alpha: 0.4)
        : isDone
        ? colorScheme.onSurfaceVariant.withValues(alpha: 0.5)
        : colorScheme.primary.withValues(alpha: 0.7);

    final textColor = colorScheme.onSurfaceVariant.withValues(
      alpha: isDone ? 0.5 : 0.6,
    );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!isDone && !isTerminated)
            SizedBox(
              width: 10,
              height: 10,
              child: CircularProgressIndicator(
                strokeWidth: 1.2,
                color: colorScheme.primary.withValues(alpha: 0.6),
              ),
            )
          else
            Icon(display.icon, size: 12, color: iconColor),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              style: theme.textTheme.labelSmall?.copyWith(
                color: textColor,
                fontSize: 10.5,
                fontWeight: FontWeight.w400,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------

class _ToolCallCard extends StatefulWidget {
  const _ToolCallCard({
    required this.toolCall,
    required this.display,
    required this.messageId,
  });

  final ToolCallItem toolCall;
  final ToolDisplayInfo display;
  final String messageId;

  @override
  State<_ToolCallCard> createState() => _ToolCallCardState();
}

class _MessageActionButton extends StatefulWidget {
  const _MessageActionButton({
    required this.isStreaming,
    required this.onAssistantSelected,
    this.usage,
    this.conversationUsages,
    this.citations = const [],
  });

  final bool isStreaming;
  final ValueChanged<_AssistantMessageAction> onAssistantSelected;
  final UsageInfo? usage;
  final List<UsageInfo>? conversationUsages;
  final List<CitationItem> citations;

  @override
  State<_MessageActionButton> createState() => _MessageActionButtonState();
}

class _MessageActionButtonState extends State<_MessageActionButton> {
  bool _copied = false;
  bool _citationsExpanded = false;

  Future<void> _quickCopy() async {
    widget.onAssistantSelected(_AssistantMessageAction.copyPlainTextQuiet);
    setState(() => _copied = true);
    await Future<void>.delayed(const Duration(seconds: 2));
    if (mounted) setState(() => _copied = false);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = theme.colorScheme;
    final iconColor = colorScheme.onSurfaceVariant;

    if (widget.isStreaming) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Action buttons — left side for better accessibility and standard chat UI
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Quick copy button
                IconButton(
                  icon: Icon(
                    _copied ? Icons.check_rounded : Icons.copy_rounded,
                    size: 15,
                    color: _copied ? colorScheme.primary : iconColor,
                  ),
                  tooltip: l10n.chatMessageCopyPlainText,
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.all(4),
                  constraints: const BoxConstraints(),
                  onPressed: _quickCopy,
                ),
                const SizedBox(width: 2),
                // Regenerate button
                IconButton(
                  icon: Icon(Icons.refresh_rounded, size: 15, color: iconColor),
                  tooltip: l10n.chatMessageRegenerate,
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.all(4),
                  constraints: const BoxConstraints(),
                  onPressed: () => widget.onAssistantSelected(
                    _AssistantMessageAction.regenerate,
                  ),
                ),
                const SizedBox(width: 2),
                // More (copy markdown, etc.)
                PopupMenuButton<_AssistantMessageAction>(
                  tooltip: l10n.chatMessageActions,
                  color: colorScheme.surfaceContainerHigh,
                  onSelected: widget.onAssistantSelected,
                  itemBuilder: (context) => [
                    PopupMenuItem<_AssistantMessageAction>(
                      value: _AssistantMessageAction.copyPlainText,
                      child: Text(l10n.chatMessageCopyPlainText),
                    ),
                    PopupMenuItem<_AssistantMessageAction>(
                      value: _AssistantMessageAction.copyMarkdown,
                      child: Text(l10n.chatMessageCopyMarkdown),
                    ),
                  ],
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 4,
                    ),
                    child: Icon(
                      Icons.more_horiz_rounded,
                      size: 15,
                      color: iconColor,
                    ),
                  ),
                ),
              ],
            ),

            // Citations Toggle
            if (widget.citations.isNotEmpty) ...[
              const SizedBox(width: 8),
              InkWell(
                onTap: () =>
                    setState(() => _citationsExpanded = !_citationsExpanded),
                borderRadius: BorderRadius.circular(4),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.language_rounded,
                        size: 13,
                        color: colorScheme.primary,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        AppLocalizations.of(
                          context,
                        )!.chatCitationsTitle(widget.citations.length),
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colorScheme.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: 2),
                      Icon(
                        _citationsExpanded
                            ? Icons.keyboard_arrow_up_rounded
                            : Icons.keyboard_arrow_down_rounded,
                        size: 14,
                        color: colorScheme.primary,
                      ),
                    ],
                  ),
                ),
              ),
            ],

            const Spacer(),
            // Token usage badge — right side
            if (widget.usage != null)
              _TokenUsageBadge(
                usage: widget.usage!,
                conversationUsages: widget.conversationUsages,
              ),
          ],
        ),

        // Expanded citations list below the actions
        if (widget.citations.isNotEmpty)
          AnimatedSize(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
            alignment: Alignment.topCenter,
            child: !_citationsExpanded
                ? const SizedBox.shrink()
                : Padding(
                    padding: const EdgeInsets.only(top: 6, bottom: 4),
                    child: Container(
                      decoration: BoxDecoration(
                        color: colorScheme.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: colorScheme.outlineVariant.withOpacity(0.5),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: widget.citations.asMap().entries.map((entry) {
                          final index = entry.key;
                          final src = entry.value;
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (index > 0)
                                Divider(
                                  height: 1,
                                  indent: 12,
                                  endIndent: 12,
                                  color: colorScheme.outlineVariant.withOpacity(
                                    0.5,
                                  ),
                                ),
                              InkWell(
                                borderRadius: BorderRadius.circular(4),
                                onTap: () async {
                                  final uri = Uri.tryParse(src.url);
                                  if (uri != null) {
                                    await launchUrl(
                                      uri,
                                      mode: LaunchMode.inAppBrowserView,
                                    );
                                  }
                                },
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 8,
                                  ),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Padding(
                                        padding: const EdgeInsets.only(
                                          top: 2,
                                          right: 8,
                                        ),
                                        child: Text(
                                          '${index + 1}',
                                          style: theme.textTheme.labelSmall
                                              ?.copyWith(
                                                color: colorScheme.outline,
                                                fontWeight: FontWeight.bold,
                                              ),
                                        ),
                                      ),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              src.title,
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              style: theme.textTheme.bodySmall
                                                  ?.copyWith(
                                                    color: colorScheme.primary,
                                                    fontWeight: FontWeight.w500,
                                                  ),
                                            ),
                                            if (src.snippet.isNotEmpty) ...[
                                              const SizedBox(height: 2),
                                              Text(
                                                src.snippet,
                                                maxLines: 2,
                                                overflow: TextOverflow.ellipsis,
                                                style: theme.textTheme.bodySmall
                                                    ?.copyWith(
                                                      color: colorScheme
                                                          .onSurfaceVariant,
                                                      height: 1.3,
                                                    ),
                                              ),
                                            ],
                                            const SizedBox(height: 2),
                                            Text(
                                              Uri.tryParse(src.url)?.host ?? '',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: theme.textTheme.labelSmall
                                                  ?.copyWith(
                                                    color: colorScheme.outline,
                                                  ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      // Thumbnail — shown when Brave / Serper
                                      // provides one for the citation.
                                      if (src.thumbnailUrl != null &&
                                          src.thumbnailUrl!.isNotEmpty) ...[
                                        const SizedBox(width: 8),
                                        ClipRRect(
                                          borderRadius: BorderRadius.circular(
                                            6,
                                          ),
                                          child: CachedNetworkImage(
                                            imageUrl: src.thumbnailUrl!,
                                            width: 48,
                                            height: 48,
                                            fit: BoxFit.cover,
                                            placeholder: (_, __) => Container(
                                              width: 48,
                                              height: 48,
                                              color: colorScheme
                                                  .surfaceContainerHighest,
                                            ),
                                            errorWidget: (_, __, ___) =>
                                                const SizedBox.shrink(),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          );
                        }).toList(),
                      ),
                    ),
                  ),
          ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Related Images Gallery
// ---------------------------------------------------------------------------

/// A horizontally scrollable gallery of related images surfaced by the
/// supplementary DuckDuckGo image search.  Displayed below the action bar
/// for assistant messages that triggered a web search.
class _RelatedImagesGallery extends StatelessWidget {
  const _RelatedImagesGallery({required this.images});

  final List<RelatedImageItem> images;

  static const double _cardHeight = 130.0;
  static const double _cardWidth = 155.0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 10, bottom: 6),
          child: Text(
            l10n.relatedImagesTitle,
            style: theme.textTheme.labelMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        SizedBox(
          height: _cardHeight,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.zero,
            itemCount: images.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, i) {
              final img = images[i];
              final thumbUrl = img.thumbnailUrl.isNotEmpty
                  ? img.thumbnailUrl
                  : img.imageUrl;
              return GestureDetector(
                onTap: () {
                  // Open the full-resolution image fullscreen.
                  openMarkdownImageFullscreen(
                    context,
                    CachedNetworkImageProvider(img.imageUrl),
                  );
                },
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: SizedBox(
                    width: _cardWidth,
                    height: _cardHeight,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        // Thumbnail background.
                        CachedNetworkImage(
                          imageUrl: thumbUrl,
                          fit: BoxFit.cover,
                          placeholder: (_, __) => Container(
                            color: colorScheme.surfaceContainerHighest,
                            child: Center(
                              child: Icon(
                                Icons.image_outlined,
                                color: colorScheme.outline,
                                size: 32,
                              ),
                            ),
                          ),
                          errorWidget: (_, __, ___) => Container(
                            color: colorScheme.surfaceContainerHighest,
                            child: Center(
                              child: Icon(
                                Icons.broken_image_outlined,
                                color: colorScheme.outline,
                                size: 32,
                              ),
                            ),
                          ),
                        ),
                        // Gradient overlay + title at bottom.
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: 0,
                          child: Container(
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.bottomCenter,
                                end: Alignment.topCenter,
                                colors: [Color(0xCC000000), Colors.transparent],
                              ),
                            ),
                            padding: const EdgeInsets.fromLTRB(6, 16, 6, 5),
                            child: Text(
                              img.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                height: 1.2,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Video Recommendations Row
// ---------------------------------------------------------------------------

/// A horizontally scrollable row of video recommendations surfaced by the
/// supplementary DuckDuckGo video search.
class _VideoRecommendationsRow extends StatelessWidget {
  const _VideoRecommendationsRow({required this.videos});

  final List<RelatedVideoItem> videos;

  static const double _cardWidth = 200.0;
  static const double _thumbHeight = 112.0; // 16:9 for 200px wide
  static const double _cardHeight = 170.0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 10, bottom: 6),
          child: Text(
            l10n.relatedVideosTitle,
            style: theme.textTheme.labelMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        SizedBox(
          height: _cardHeight,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.zero,
            itemCount: videos.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, i) {
              final vid = videos[i];
              return GestureDetector(
                onTap: () async {
                  final uri = Uri.tryParse(vid.url);
                  if (uri != null) {
                    await launchUrl(uri, mode: LaunchMode.inAppBrowserView);
                  }
                },
                child: SizedBox(
                  width: _cardWidth,
                  height: _cardHeight,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Thumbnail section
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: SizedBox(
                          width: _cardWidth,
                          height: _thumbHeight,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              // Thumbnail image.
                              if (vid.thumbnailUrl.isNotEmpty)
                                CachedNetworkImage(
                                  imageUrl: vid.thumbnailUrl,
                                  fit: BoxFit.cover,
                                  placeholder: (_, __) => Container(
                                    color: colorScheme.surfaceContainerHighest,
                                  ),
                                  errorWidget: (_, __, ___) => Container(
                                    color: colorScheme.surfaceContainerHighest,
                                    child: Center(
                                      child: Icon(
                                        Icons.videocam_outlined,
                                        color: colorScheme.outline,
                                        size: 32,
                                      ),
                                    ),
                                  ),
                                )
                              else
                                Container(
                                  color: colorScheme.surfaceContainerHighest,
                                  child: Center(
                                    child: Icon(
                                      Icons.videocam_outlined,
                                      color: colorScheme.outline,
                                      size: 32,
                                    ),
                                  ),
                                ),
                              // Centered play button overlay.
                              Center(
                                child: Container(
                                  decoration: const BoxDecoration(
                                    color: Color(0x99000000),
                                    shape: BoxShape.circle,
                                  ),
                                  padding: const EdgeInsets.all(6),
                                  child: const Icon(
                                    Icons.play_arrow_rounded,
                                    color: Colors.white,
                                    size: 24,
                                  ),
                                ),
                              ),
                              // Duration badge — bottom right.
                              if (vid.duration.isNotEmpty)
                                Positioned(
                                  right: 4,
                                  bottom: 4,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 4,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xDD000000),
                                      borderRadius: BorderRadius.circular(3),
                                    ),
                                    child: Text(
                                      vid.duration,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 10,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 5),
                      // Title
                      Text(
                        vid.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w500,
                          height: 1.3,
                        ),
                      ),
                      const SizedBox(height: 2),
                      // Publisher
                      if (vid.publisher.isNotEmpty)
                        Text(
                          vid.publisher,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

/// Compact token usage indicator — tappable to show a unified detail dialog
/// covering both token breakdown and context-window usage (with circular ring).
class _TokenUsageBadge extends StatelessWidget {
  const _TokenUsageBadge({required this.usage, this.conversationUsages});

  final UsageInfo usage;

  /// All assistant-turn usages up to and including this message (ordered).
  /// Used to display a cumulative section when there are 2+ turns.
  final List<UsageInfo>? conversationUsages;

  static String _fmt(int n) {
    if (n >= 1_000_000) {
      final m = n / 1_000_000;
      return m == m.roundToDouble()
          ? '${m.round()}M'
          : '${m.toStringAsFixed(1)}M';
    }
    if (n >= 1000) {
      final k = n / 1000;
      return k == k.roundToDouble()
          ? '${k.round()}k'
          : '${k.toStringAsFixed(1)}k';
    }
    return '$n';
  }

  Color _ringColor(double ratio, ColorScheme cs) {
    return AppColors.tokenUsageRing(ratio, cs);
  }

  void _showDetail(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final theme = Theme.of(context);
    final cw = usage.contextWindow;
    final ratio = (cw != null && cw > 0)
        ? (usage.requestTokens / cw).clamp(0.0, 1.0)
        : null;
    final ringColor = ratio != null
        ? _ringColor(ratio, colorScheme)
        : colorScheme.primary;

    // Cumulative aggregation — only shown when there are 2+ assistant turns.
    final cUsages = conversationUsages;
    final bool showCumulative = cUsages != null && cUsages.length > 1;
    // For cumulative stats, responseTokens is per-turn (output generated),
    // but requestTokens is cumulative (includes all prior history), so summing
    // requestTokens across turns double-counts.  Instead, show the latest
    // turn's requestTokens as "current context" and sum responseTokens as
    // total generated output.
    final int cTotalOutput = showCumulative
        ? cUsages!.fold<int>(0, (s, u) => s + u.responseTokens)
        : 0;
    final int cLatestInput = showCumulative
        ? (cUsages!.last.lastRequestInputTokens ?? cUsages!.last.requestTokens)
        : 0;
    final int cTotalAll = showCumulative ? cLatestInput + cTotalOutput : 0;

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: colorScheme.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        contentPadding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
        titlePadding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
        title: Row(
          children: [
            Icon(
              Icons.generating_tokens_outlined,
              size: 18,
              color: colorScheme.primary,
            ),
            const SizedBox(width: 8),
            Text(
              l10n.chatTokenUsageDetail,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            // ── Token breakdown ──────────────────────────────────────────
            _TokenDetailRow(
              label: l10n.chatTokenInput,
              value: _fmt(usage.requestTokens),
              rawValue: usage.requestTokens,
              icon: Icons.arrow_upward_rounded,
              color: colorScheme.tertiary,
            ),
            const SizedBox(height: 10),
            _TokenDetailRow(
              label: l10n.chatTokenOutput,
              value: _fmt(usage.responseTokens),
              rawValue: usage.responseTokens,
              icon: Icons.arrow_downward_rounded,
              color: colorScheme.primary,
            ),
            if (usage.thinkingTokens != null && usage.thinkingTokens! > 0) ...[  
              const SizedBox(height: 6),
              _TokenDetailRow(
                label: l10n.chatTokenThinking,
                value: '${_fmt(usage.thinkingTokens!)} '
                    '(${(usage.thinkingTokens! * 100 / usage.responseTokens.clamp(1, double.infinity)).toStringAsFixed(0)}%)',
                rawValue: usage.thinkingTokens!,
                icon: Icons.psychology_outlined,
                color: colorScheme.tertiary.withValues(alpha: 0.7),
              ),
            ],
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Divider(height: 1, color: colorScheme.outlineVariant),
            ),
            _TokenDetailRow(
              label: l10n.chatTokenTotal,
              value: _fmt(usage.totalTokens),
              rawValue: usage.totalTokens,
              icon: Icons.data_usage_rounded,
              color: colorScheme.secondary,
              bold: true,
            ),
            // ── Context window ───────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Divider(height: 1, color: colorScheme.outlineVariant),
            ),
            Row(
              children: [
                SizedBox(
                  width: 32,
                  height: 32,
                  child: CircularProgressIndicator(
                    value: ratio ?? 0,
                    strokeWidth: 2.8,
                    backgroundColor: colorScheme.surfaceContainerHighest,
                    valueColor: AlwaysStoppedAnimation<Color>(ringColor),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    l10n.chatContextUsed,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      cw != null
                          ? l10n.chatContextWindowUsage(
                              _fmt(usage.requestTokens),
                              _fmt(cw),
                            )
                          : _fmt(usage.requestTokens),
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: ratio != null
                            ? ringColor
                            : colorScheme.onSurface,
                      ),
                    ),
                    if (ratio != null)
                      Text(
                        l10n.chatContextWindowUsagePercent(
                          (ratio * 100).toStringAsFixed(1),
                        ),
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: ringColor,
                          fontWeight: FontWeight.w600,
                        ),
                      )
                    else
                      Text(
                        l10n.chatContextWindowUnknown,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colorScheme.onSurfaceVariant.withValues(
                            alpha: 0.6,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
            // ── Conversation cumulative ─────────────────────────────────
            if (showCumulative) ...[
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Divider(height: 1, color: colorScheme.outlineVariant),
              ),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.chatTokenConversationTotal,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Text(
                    l10n.chatTokenConversationTurns(cUsages!.length),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colorScheme.onSurfaceVariant.withValues(
                        alpha: 0.65,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              _TokenDetailRow(
                label: l10n.chatTokenInput,
                value: _fmt(cLatestInput),
                rawValue: cLatestInput,
                icon: Icons.arrow_upward_rounded,
                color: colorScheme.tertiary,
              ),
              const SizedBox(height: 10),
              _TokenDetailRow(
                label: l10n.chatTokenOutput,
                value: _fmt(cTotalOutput),
                rawValue: cTotalOutput,
                icon: Icons.arrow_downward_rounded,
                color: colorScheme.primary,
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Divider(height: 1, color: colorScheme.outlineVariant),
              ),
              _TokenDetailRow(
                label: l10n.chatTokenTotal,
                value: _fmt(cTotalAll),
                rawValue: cTotalAll,
                icon: Icons.summarize_rounded,
                color: colorScheme.secondary,
                bold: true,
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;
    final tappableColor = colorScheme.onSurfaceVariant.withValues(alpha: 0.45);
    final cw = usage.contextWindow;
    final ratio = (cw != null && cw > 0)
        ? (usage.requestTokens / cw).clamp(0.0, 1.0)
        : null;
    final ringColor = ratio != null ? _ringColor(ratio, colorScheme) : null;

    return GestureDetector(
      onTap: () => _showDetail(context),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(
              '${_fmt(usage.totalTokens)} ${l10n.chatTokens}',
              style: TextStyle(
                fontSize: 10,
                color: tappableColor,
                letterSpacing: 0.2,
              ),
            ),
            if (ringColor != null) ...[
              const SizedBox(width: 5),
              SizedBox(
                width: 13,
                height: 13,
                child: CircularProgressIndicator(
                  value: ratio,
                  strokeWidth: 2.0,
                  backgroundColor: colorScheme.surfaceContainerHighest,
                  valueColor: AlwaysStoppedAnimation<Color>(ringColor),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _TokenDetailRow extends StatelessWidget {
  const _TokenDetailRow({
    required this.label,
    required this.value,
    required this.rawValue,
    required this.icon,
    required this.color,
    this.bold = false,
  });

  final String label;
  final String value;
  final int rawValue;
  final IconData icon;
  final Color color;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = Theme.of(context).colorScheme;

    return Row(
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 15, color: color),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
              fontWeight: bold ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              value,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: bold ? FontWeight.w700 : FontWeight.w600,
                color: bold ? colorScheme.onSurface : colorScheme.onSurface,
              ),
            ),
            if (rawValue >= 1000)
              Text(
                '$rawValue',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: colorScheme.onSurfaceVariant.withValues(alpha: 0.5),
                  fontSize: 9,
                ),
              ),
          ],
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Streaming context-window indicator (above the input bar)
// ---------------------------------------------------------------------------

/// A compact indicator shown above the input bar during Agent streaming.
/// Displays the real-time context-window utilisation percentage and the
/// current tool round, sourced from intermediate `usage` SSE events.
///
/// Visible only when [isSending] is true **and** [contextPercentage] is
/// available (meaning the server has sent at least one intermediate event
/// with `context_percentage`).
class _StreamingTokenIndicator extends StatelessWidget {
  const _StreamingTokenIndicator({
    required this.contextPercentage,
    this.contextWindow,
    this.requestTokens,
    this.toolRound,
  });

  final double contextPercentage;
  final int? contextWindow;
  final int? requestTokens;
  final int? toolRound;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;

    final ratio = contextPercentage.clamp(0.0, 1.0);
    final ringColor = AppColors.tokenUsageRing(ratio, colorScheme);
    final pctText = '${(contextPercentage * 100).toStringAsFixed(0)}%';

    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          // Context ring + percentage
          SizedBox(
            width: 13,
            height: 13,
            child: CircularProgressIndicator(
              value: ratio,
              strokeWidth: 2.0,
              backgroundColor: colorScheme.surfaceContainerHighest,
              valueColor: AlwaysStoppedAnimation<Color>(ringColor),
            ),
          ),
          const SizedBox(width: 4),
          Text(
            l10n.chatStreamingContext(pctText),
            style: theme.textTheme.labelSmall?.copyWith(
              fontSize: 10,
              color: colorScheme.onSurfaceVariant.withValues(alpha: 0.6),
            ),
          ),
          // Tool round badge
          if (toolRound != null) ...[
            const SizedBox(width: 8),
            Text(
              l10n.chatStreamingToolRound(toolRound!),
              style: theme.textTheme.labelSmall?.copyWith(
                fontSize: 10,
                color: colorScheme.onSurfaceVariant.withValues(alpha: 0.5),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ToolCallCardState extends State<_ToolCallCard> {
  /// Tools whose execution can take many seconds and whose users
  /// historically had no idea anything was happening (sub-agent web
  /// research most famously).  For these we open the card by default
  /// while running, then auto-collapse five seconds after the result
  /// arrives so the assistant prose regains focus (constraint #113).
  static const _autoExpandWhileRunningTools = {'spawn_research_subagent'};

  /// Delay between ``hasResult`` becoming true and the auto-collapse.
  /// Long enough for the user to glance at the final result, short
  /// enough to free up vertical space for the assistant prose.
  static const _autoCollapseAfterResult = Duration(seconds: 5);

  bool _expanded = false;
  Timer? _autoCollapseTimer;
  bool _autoCollapseScheduled = false;

  bool get _isAutoExpandedTool =>
      _autoExpandWhileRunningTools.contains(widget.toolCall.toolName);

  @override
  void initState() {
    super.initState();
    // For long-running tools (currently sub-agent), start expanded so the
    // user sees the live progress without an extra tap.  Manual collapse
    // by the user (via [onTap]) flips ``_expanded`` and fully overrides
    // both the auto-collapse timer (cancelled on tap) and the initial
    // expansion logic for the lifetime of this widget instance.
    if (_isAutoExpandedTool && !widget.toolCall.hasResult) {
      _expanded = true;
    }
  }

  @override
  void didUpdateWidget(_ToolCallCard old) {
    super.didUpdateWidget(old);
    // Schedule the auto-collapse exactly once when the result first
    // arrives.  Guarding on ``_autoCollapseScheduled`` (rather than
    // ``_autoCollapseTimer == null``) ensures a user who manually
    // re-expands the card after the timer fired never gets the timer
    // re-armed behind their back.
    if (_isAutoExpandedTool &&
        !old.toolCall.hasResult &&
        widget.toolCall.hasResult &&
        !_autoCollapseScheduled &&
        _expanded) {
      _autoCollapseScheduled = true;
      _autoCollapseTimer?.cancel();
      _autoCollapseTimer = Timer(_autoCollapseAfterResult, () {
        if (!mounted) return;
        setState(() => _expanded = false);
      });
    }
  }

  @override
  void dispose() {
    _autoCollapseTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final tc = widget.toolCall;
    final display = widget.display;
    final isDone = tc.hasResult;
    final isTerminated = tc.result == '[terminated]';
    final hasProgress = tc.progress.isNotEmpty;

    // Resolve locale-aware label.
    final locale = Localizations.localeOf(context);
    final label = locale.languageCode == 'zh'
        ? display.labelZh
        : display.labelEn;

    // Accent color indicates status: primary while running, subtle when done.
    final accentColor = isDone
        ? colorScheme.onSurfaceVariant.withValues(alpha: 0.2)
        : colorScheme.primary.withValues(alpha: 0.5);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Header — minimal inline row.
          GestureDetector(
            onTap: () {
              // Manual interaction always cancels the auto-collapse timer
              // so the user keeps full control of card state once they
              // touch it (constraint #113 hard rule: never override an
              // explicit user gesture with framework heuristics).
              _autoCollapseTimer?.cancel();
              setState(() => _expanded = !_expanded);
            },
            behavior: HitTestBehavior.opaque,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  // Category icon + running status
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    child: isTerminated
                        ? Icon(
                            Icons.cancel_outlined,
                            size: 14,
                            color: colorScheme.onSurfaceVariant.withValues(
                              alpha: 0.6,
                            ),
                            key: const ValueKey('terminated'),
                          )
                        : isDone
                        ? Icon(
                            display.icon,
                            size: 14,
                            color: colorScheme.primary.withValues(alpha: 0.7),
                            key: const ValueKey('done'),
                          )
                        : SizedBox(
                            width: 12,
                            height: 12,
                            key: const ValueKey('running'),
                            child: CircularProgressIndicator(
                              strokeWidth: 1.5,
                              color: colorScheme.primary,
                            ),
                          ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      label,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colorScheme.onSurfaceVariant.withValues(
                          alpha: 0.7,
                        ),
                        fontWeight: FontWeight.w500,
                        fontSize: 11,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Icon(
                    _expanded
                        ? Icons.expand_less_rounded
                        : Icons.expand_more_rounded,
                    size: 14,
                    color: colorScheme.onSurfaceVariant.withValues(alpha: 0.5),
                  ),
                ],
              ),
            ),
          ),
          // File artifact action strip — always visible when a file was produced.
          if (isDone && !isTerminated)
            Builder(builder: (ctx) {
              final artifactPath = extractFilePathFromToolResult(tc.result, tc.toolName);
              if (artifactPath == null || kIsWeb || !isDesktopPlatform) {
                return const SizedBox.shrink();
              }
              return FileArtifactStrip(filePath: artifactPath);
            }),
          // Body — left accent border, animate open/close.
          AnimatedSize(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
            alignment: Alignment.topLeft,
            child: _expanded
                ? Container(
                    margin: const EdgeInsets.only(top: 2, bottom: 4),
                    padding: const EdgeInsets.only(
                      left: 12,
                      top: 6,
                      bottom: 6,
                      right: 4,
                    ),
                    decoration: BoxDecoration(
                      border: Border(
                        left: BorderSide(width: 2, color: accentColor),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (tc.args.isNotEmpty)
                          _ToolSection(
                            label: l10n.chatToolCallArgs,
                            content: tc.args,
                            colorScheme: colorScheme,
                            theme: theme,
                          ),
                        if (hasProgress) ...[
                          if (tc.args.isNotEmpty) const SizedBox(height: 6),
                          _SubagentProgressSection(
                            items: tc.progress,
                            colorScheme: colorScheme,
                            theme: theme,
                          ),
                        ],
                        if (isTerminated) ...[
                          const SizedBox(height: 4),
                          Text(
                            l10n.chatToolCallTerminated,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: colorScheme.onSurfaceVariant.withValues(
                                alpha: 0.6,
                              ),
                              fontStyle: FontStyle.italic,
                              fontSize: 11,
                            ),
                          ),
                        ] else if (isDone) ...[
                          if (tc.args.isNotEmpty || hasProgress)
                            const SizedBox(height: 6),
                          _ToolSection(
                            label: l10n.chatToolCallResult,
                            content: tc.result!,
                            colorScheme: colorScheme,
                            theme: theme,
                          ),
                          if (tc.toolName == 'codebase__edit_file' &&
                              tc.backupId != null)
                            _RevertEditButton(
                              reverted: tc.reverted,
                              messageId: widget.messageId,
                              toolCallId: tc.toolCallId,
                              backupId: tc.backupId!,
                            ),
                        ] else ...[
                          const SizedBox(height: 4),
                          Text(
                            l10n.chatToolCallRunning,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: colorScheme.onSurfaceVariant.withValues(
                                alpha: 0.6,
                              ),
                              fontStyle: FontStyle.italic,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ],
                    ),
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}

/// Inline "Revert" button shown inside a ``codebase__edit_file`` tool card
/// when the edit has a [backupId] (i.e. the file was actually written).
/// Uses [ProviderScope.containerOf] to access the chat notifier without
/// converting the private widget to [ConsumerStatefulWidget] (constraint #15).
class _RevertEditButton extends StatefulWidget {
  const _RevertEditButton({
    required this.reverted,
    required this.messageId,
    required this.toolCallId,
    required this.backupId,
  });

  final bool reverted;
  final String messageId;
  final String toolCallId;
  final String backupId;

  @override
  State<_RevertEditButton> createState() => _RevertEditButtonState();
}

class _RevertEditButtonState extends State<_RevertEditButton> {
  bool _loading = false;

  Future<void> _onRevert() async {
    if (_loading || widget.reverted) return;
    setState(() => _loading = true);
    final container = ProviderScope.containerOf(context);
    final notifier = container.read(chatProvider.notifier);
    final l10n = AppLocalizations.of(context)!;
    final ok = await notifier.revertFileEdit(
      widget.messageId,
      widget.toolCallId,
      widget.backupId,
    );
    if (!mounted) return;
    setState(() => _loading = false);
    final appNotifier = container.read(appNotifierProvider.notifier);
    if (ok) {
      appNotifier.success(l10n.chatToolRevertSuccess);
    } else {
      appNotifier.error(l10n.chatToolRevertFailed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final reverted = widget.reverted;

    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xs),
      child: SizedBox(
        height: 28,
        child: reverted
            ? Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.undo_rounded,
                    size: 14,
                    color: colorScheme.onSurfaceVariant.withValues(alpha: 0.5),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    l10n.chatToolReverted,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colorScheme.onSurfaceVariant.withValues(
                        alpha: 0.5,
                      ),
                      fontStyle: FontStyle.italic,
                      fontSize: 11,
                    ),
                  ),
                ],
              )
            : TextButton.icon(
                onPressed: _loading ? null : _onRevert,
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  foregroundColor: colorScheme.error,
                ),
                icon: _loading
                    ? SizedBox(
                        width: 12,
                        height: 12,
                        child: CircularProgressIndicator(
                          strokeWidth: 1.5,
                          color: colorScheme.error,
                        ),
                      )
                    : const Icon(Icons.undo_rounded, size: 14),
                label: Text(
                  l10n.chatToolRevertButton,
                  style: theme.textTheme.labelSmall?.copyWith(fontSize: 11),
                ),
              ),
      ),
    );
  }
}

class _AutoApprovalChip extends StatelessWidget {
  const _AutoApprovalChip({required this.item});

  final AutoApprovalItem item;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final approved = item.isApproved;
    final accent = approved ? AppColors.success : colorScheme.error;
    final source = _sourceLabel(l10n, item.source);
    final confidence = item.confidence;
    final confidenceText = confidence == null
        ? ''
        : ' ${(confidence * 100).clamp(0, 100).toStringAsFixed(0)}%';
    final decisionText = approved
        ? l10n.approvalAutoApproved
        : l10n.approvalAutoDenied;
    final risk = (item.riskLevel ?? '').trim();
    final description = (item.description ?? '').trim();
    final reasoning = item.reasoning.trim();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
      child: Container(
        constraints: const BoxConstraints(maxWidth: kChatContentMaxWidth),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: accent.withValues(alpha: 0.08),
          borderRadius: AppRadius.circularSm,
          border: Border.all(color: accent.withValues(alpha: 0.24)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  approved
                      ? Icons.verified_user_outlined
                      : Icons.gpp_bad_outlined,
                  size: 14,
                  color: accent,
                ),
                const SizedBox(width: AppSpacing.xs),
                Flexible(
                  child: Text(
                    '$decisionText · $source$confidenceText · ${item.toolName}',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: accent,
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (risk.isNotEmpty) ...[
                  const SizedBox(width: AppSpacing.xs),
                  _AutoApprovalRiskPill(risk: risk, accent: accent),
                ],
              ],
            ),
            if (reasoning.isNotEmpty || description.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                reasoning.isNotEmpty ? reasoning : description,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  height: 1.35,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _sourceLabel(AppLocalizations l10n, String source) => switch (source) {
    'rule' => l10n.approvalSourceRule,
    'llm' => l10n.approvalSourceLlm,
    'user_pref' => l10n.approvalSourceUserPref,
    'fallback' => l10n.approvalSourceFallback,
    _ => source.isEmpty ? l10n.approvalSourceFallback : source,
  };
}

class _AutoApprovalRiskPill extends StatelessWidget {
  const _AutoApprovalRiskPill({required this.risk, required this.accent});

  final String risk;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final text = risk.toUpperCase();
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xs,
        vertical: 1,
      ),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.12),
        borderRadius: AppRadius.circularXs,
      ),
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: accent,
          fontWeight: FontWeight.w700,
          fontSize: 9,
        ),
      ),
    );
  }
}

/// Compact list of sub-agent progress rows shown inside an expanded
/// [_ToolCallCard] (constraint #113).  Pairs ``tool_start`` / ``tool_end``
/// events by ``iter`` so each round renders as one line with a duration
/// suffix once the end event arrives.
class _SubagentProgressSection extends StatelessWidget {
  const _SubagentProgressSection({
    required this.items,
    required this.colorScheme,
    required this.theme,
  });

  final List<SubagentProgressItem> items;
  final ColorScheme colorScheme;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    // Group by iter; for each iter prefer the ``tool_end`` row so the
    // duration / ok / hits info is shown when available.  An ``iter``
    // that only has ``tool_start`` (still in flight) renders as
    // "running" with a small spinner.
    final byIter = <int, SubagentProgressItem>{};
    for (final p in items) {
      final existing = byIter[p.iter];
      // tool_end always replaces tool_start; otherwise keep the
      // first-seen entry.
      if (existing == null || p.phase == 'tool_end') {
        byIter[p.iter] = p;
      }
    }
    final sortedIters = byIter.keys.toList()..sort();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.chatSubagentProgressTitle,
          style: theme.textTheme.labelSmall?.copyWith(
            color: colorScheme.onSurfaceVariant.withValues(alpha: 0.6),
            fontWeight: FontWeight.w500,
            fontSize: 10,
          ),
        ),
        const SizedBox(height: 4),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final i in sortedIters)
              _SubagentProgressRow(
                item: byIter[i]!,
                colorScheme: colorScheme,
                theme: theme,
              ),
          ],
        ),
      ],
    );
  }
}

class _SubagentProgressRow extends StatelessWidget {
  const _SubagentProgressRow({
    required this.item,
    required this.colorScheme,
    required this.theme,
  });

  final SubagentProgressItem item;
  final ColorScheme colorScheme;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    final isEnd = item.phase == 'tool_end';
    final ok = item.ok;
    final IconData iconData;
    final Color iconColor;
    if (!isEnd) {
      iconData = Icons.radio_button_unchecked_rounded;
      iconColor = colorScheme.onSurfaceVariant;
    } else if (ok == true) {
      iconData = Icons.check_circle_outline_rounded;
      iconColor = colorScheme.primary;
    } else if (ok == false) {
      iconData = Icons.error_outline_rounded;
      iconColor = colorScheme.error;
    } else {
      iconData = Icons.check_circle_outline_rounded;
      iconColor = colorScheme.onSurfaceVariant;
    }

    final durationText = isEnd
        ? '${(item.elapsedMs / 1000).toStringAsFixed(1)}s'
        : '…';
    final hitsText = (isEnd && item.hits != null && item.hits! > 0)
        ? ' · ${item.hits}'
        : '';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(iconData, size: 12, color: iconColor),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: RichText(
              text: TextSpan(
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurface,
                  fontSize: 11,
                  fontFamily: 'monospace',
                ),
                children: [
                  TextSpan(
                    text: '${item.tool} ',
                    style: TextStyle(
                      color: colorScheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  TextSpan(text: item.preview),
                  TextSpan(
                    text: ' · $durationText$hitsText',
                    style: TextStyle(color: colorScheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ToolSection extends StatelessWidget {
  const _ToolSection({
    required this.label,
    required this.content,
    required this.colorScheme,
    required this.theme,
  });

  final String label;
  final String content;
  final ColorScheme colorScheme;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: colorScheme.onSurfaceVariant.withValues(alpha: 0.6),
            fontWeight: FontWeight.w500,
            fontSize: 10,
          ),
        ),
        const SizedBox(height: 2),
        ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 160),
          child: SingleChildScrollView(
            child: Text(
              content,
              style: theme.textTheme.bodySmall?.copyWith(
                fontFamily: 'monospace',
                color: colorScheme.onSurfaceVariant.withValues(alpha: 0.8),
                fontSize: 11,
                height: 1.5,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Workflow Steps Indicator — compact progress rows shown while the server
// prepares the response (memory retrieval, model call, …).  Displayed
// expanded while streaming; auto-collapses into a single summary row once
// the model starts producing text.  Users can tap to expand/collapse.
// ---------------------------------------------------------------------------

class _WorkflowStepsIndicator extends StatefulWidget {
  const _WorkflowStepsIndicator({
    required this.steps,
    required this.isStreaming,
    this.totalDurationMs,
  });

  final List<WorkflowStep> steps;
  final bool isStreaming;

  /// Client-measured total elapsed time in milliseconds for the entire turn.
  /// Displayed in the collapsed summary and as the last row in expanded mode.
  final int? totalDurationMs;

  @override
  State<_WorkflowStepsIndicator> createState() =>
      _WorkflowStepsIndicatorState();
}

class _WorkflowStepsIndicatorState extends State<_WorkflowStepsIndicator> {
  late bool _expanded = widget.isStreaming;

  @override
  void didUpdateWidget(_WorkflowStepsIndicator old) {
    super.didUpdateWidget(old);
    // Auto-collapse once streaming finishes so the response gets focus.
    if (old.isStreaming && !widget.isStreaming && _expanded) {
      setState(() => _expanded = false);
    }
  }

  String _label(BuildContext context, String step) {
    final l10n = AppLocalizations.of(context)!;
    switch (step) {
      case 'memory_retrieval':
        return l10n.workflowStepMemoryRetrieval;
      case 'model_call':
        return l10n.workflowStepModelCall;
      default:
        return step;
    }
  }

  /// Format duration as seconds, e.g. 860 → "0.86s".
  String _fmtDuration(int ms) => '${(ms / 1000).toStringAsFixed(2)}s';

  /// One-line summary for the collapsed state,
  /// e.g. "记忆检索 0.86s · 首字响应 1.23s · 总耗时 5.67s".
  String _collapsedSummary(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final parts = <String>[];
    for (final s in widget.steps) {
      final label = _label(context, s.step);
      if (s.isCompleted && s.cached) {
        parts.add('$label cached');
      } else if (s.isCompleted && s.durationMs != null) {
        parts.add('$label ${_fmtDuration(s.durationMs!)}');
      } else {
        parts.add(label);
      }
    }
    if (widget.totalDurationMs != null) {
      parts.add(
        '${l10n.workflowStepTotal} ${_fmtDuration(widget.totalDurationMs!)}',
      );
    }
    return parts.join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    if (widget.steps.isEmpty) return const SizedBox.shrink();

    final cs = Theme.of(context).colorScheme;
    final ts = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: _expanded ? _buildExpanded(cs, ts) : _buildCollapsed(cs, ts),
    );
  }

  Widget _buildCollapsed(ColorScheme cs, TextTheme ts) {
    return GestureDetector(
      onTap: () => setState(() => _expanded = true),
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.only(top: 2, bottom: 2),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.expand_more_rounded,
              size: 10,
              color: cs.onSurfaceVariant.withValues(alpha: 0.25),
            ),
            const SizedBox(width: 2),
            Text(
              _collapsedSummary(context),
              style: ts.labelSmall?.copyWith(
                color: cs.onSurfaceVariant.withValues(alpha: 0.3),
                fontWeight: FontWeight.w400,
                fontSize: 9,
                height: 1.0,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildExpanded(ColorScheme cs, TextTheme ts) {
    return GestureDetector(
      onTap: widget.isStreaming
          ? null
          : () => setState(() => _expanded = false),
      behavior: HitTestBehavior.opaque,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final s in widget.steps) _buildStepRow(context, s, cs, ts),
          if (widget.totalDurationMs != null) _buildTotalRow(cs, ts),
        ],
      ),
    );
  }

  Widget _buildTotalRow(ColorScheme cs, TextTheme ts) {
    final l10n = AppLocalizations.of(context)!;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 1),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.timer_outlined,
            size: 13,
            color: cs.onSurfaceVariant.withValues(alpha: 0.7),
          ),
          const SizedBox(width: 5),
          Text(
            l10n.workflowStepTotal,
            style: ts.labelSmall?.copyWith(
              color: cs.onSurfaceVariant.withValues(alpha: 0.8),
              fontWeight: FontWeight.w400,
              fontSize: 11,
            ),
          ),
          const SizedBox(width: 4),
          Text(
            _fmtDuration(widget.totalDurationMs!),
            style: ts.labelSmall?.copyWith(
              color: cs.onSurfaceVariant.withValues(alpha: 0.5),
              fontWeight: FontWeight.w400,
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepRow(
    BuildContext context,
    WorkflowStep s,
    ColorScheme cs,
    TextTheme ts,
  ) {
    final label = _label(context, s.step);
    final completed = s.isCompleted;
    final tappable = s.hasDetails;

    // Duration text — e.g. "0.86s" or "cached".
    String? trailing;
    if (completed && s.cached) {
      trailing = 'cached';
    } else if (completed && s.durationMs != null) {
      trailing = _fmtDuration(s.durationMs!);
    }

    final row = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Icon: checkmark (completed) or mini spinner (in-progress).
        if (completed)
          Icon(
            Icons.check_circle_outline_rounded,
            size: 13,
            color: cs.onSurfaceVariant.withValues(alpha: 0.7),
          )
        else
          SizedBox(
            width: 13,
            height: 13,
            child: CircularProgressIndicator(
              strokeWidth: 1.5,
              color: cs.onSurfaceVariant.withValues(alpha: 0.7),
            ),
          ),
        const SizedBox(width: 5),
        // Step label.
        Text(
          label,
          style: ts.labelSmall?.copyWith(
            color: cs.onSurfaceVariant.withValues(alpha: 0.8),
            fontWeight: tappable ? FontWeight.w500 : FontWeight.w400,
            fontSize: 11,
            decoration: tappable ? TextDecoration.underline : null,
            decorationStyle: TextDecorationStyle.dotted,
            decorationColor: cs.onSurfaceVariant.withValues(alpha: 0.4),
          ),
        ),
        // Duration / cached tag.
        if (trailing != null) ...[
          const SizedBox(width: 4),
          Text(
            trailing,
            style: ts.labelSmall?.copyWith(
              color: cs.onSurfaceVariant.withValues(alpha: 0.5),
              fontWeight: FontWeight.w400,
              fontSize: 10,
            ),
          ),
        ],
        // Affordance chevron — only when the row carries structured detail.
        if (tappable) ...[
          const SizedBox(width: 3),
          Icon(
            Icons.info_outline_rounded,
            size: 11,
            color: cs.onSurfaceVariant.withValues(alpha: 0.55),
          ),
        ],
      ],
    );

    final padded = Padding(
      padding: const EdgeInsets.symmetric(vertical: 1),
      child: row,
    );

    if (!tappable) return padded;

    final l10n = AppLocalizations.of(context)!;
    return Semantics(
      button: true,
      label: '$label · ${l10n.memorySheetTapHint}',
      child: InkWell(
        onTap: () => _showRetrievedMemoriesSheet(context, s.items),
        borderRadius: BorderRadius.circular(4),
        child: padded,
      ),
    );
  }

  Future<void> _showRetrievedMemoriesSheet(
    BuildContext context,
    List<RetrievedMemoryItem> items,
  ) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (ctx) => _RetrievedMemoriesSheet(items: items),
    );
  }
}

// ---------------------------------------------------------------------------
// Retrieved memories — bottom sheet
//
// Renders the sanitised, capped per-turn memory snapshot attached to the
// ``memory_retrieval:completed`` SSE event (server side: settings
// ``MEMORY_RETRIEVAL_UI_*``; helper ``summarise_batch_for_ui``).
//
// Items arrive pre-sanitised and pre-truncated, so we may render
// ``valuePreview`` verbatim with ``SelectableText`` without further
// escaping or formatting.
// ---------------------------------------------------------------------------

class _RetrievedMemoriesSheet extends StatelessWidget {
  const _RetrievedMemoriesSheet({required this.items});

  final List<RetrievedMemoryItem> items;

  /// Stable display order for the bucket headers — matches the priority
  /// order used by ``summarise_batch_for_ui`` so the user sees groups in
  /// the same sequence as their semantic importance.
  static const _typeOrder = <String>[
    'profile',
    'behavioral_rule',
    'lesson',
    'skill_suggestion',
    'summary',
    'note',
    'episodic',
  ];

  String _localiseType(AppLocalizations l10n, String type) {
    switch (type) {
      case 'profile':
        return l10n.memoryGroupProfile;
      case 'behavioral_rule':
        return l10n.memoryGroupBehavioralRule;
      case 'lesson':
        return l10n.memoryGroupLesson;
      case 'skill_suggestion':
        return l10n.memoryGroupSkillSuggestion;
      case 'summary':
        return l10n.memoryGroupSummary;
      case 'note':
        return l10n.memoryGroupNote;
      case 'episodic':
        return l10n.memoryGroupEpisodic;
      default:
        return l10n.memoryGroupOther;
    }
  }

  String _localiseSource(AppLocalizations l10n, String source) {
    switch (source) {
      case 'vector':
        return l10n.memorySheetSourceVector;
      case 'keyword':
        return l10n.memorySheetSourceKeyword;
      default:
        return l10n.memorySheetSourceUnknown;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;
    final ts = Theme.of(context).textTheme;

    // Bucket entries by type, preserving insertion order within each bucket
    // (which already reflects the server-side priority within a group).
    final grouped = <String, List<RetrievedMemoryItem>>{};
    for (final item in items) {
      grouped.putIfAbsent(item.type, () => <RetrievedMemoryItem>[]).add(item);
    }
    final orderedTypes = <String>[
      ..._typeOrder.where(grouped.containsKey),
      ...grouped.keys.where((k) => !_typeOrder.contains(k)),
    ];

    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.7,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Title + count
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
              child: Row(
                children: [
                  Icon(
                    Icons.psychology_alt_outlined,
                    size: 18,
                    color: cs.onSurfaceVariant,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      l10n.memorySheetTitle,
                      style: ts.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Text(
                    l10n.memorySheetItemCount(items.length),
                    style: ts.labelSmall?.copyWith(
                      color: cs.onSurfaceVariant.withValues(alpha: 0.7),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            if (items.isEmpty)
              Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  l10n.memorySheetEmpty,
                  textAlign: TextAlign.center,
                  style: ts.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
                ),
              )
            else
              Flexible(
                child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                  itemCount: orderedTypes.length,
                  itemBuilder: (_, groupIndex) {
                    final type = orderedTypes[groupIndex];
                    final groupItems = grouped[type]!;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (groupIndex > 0) const SizedBox(height: 16),
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 4,
                          ),
                          child: Text(
                            _localiseType(l10n, type),
                            style: ts.labelMedium?.copyWith(
                              color: cs.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        for (final item in groupItems)
                          _MemoryItemTile(
                            item: item,
                            sourceLabel: item.source.isEmpty
                                ? null
                                : _localiseSource(l10n, item.source),
                          ),
                      ],
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _MemoryItemTile extends StatelessWidget {
  const _MemoryItemTile({required this.item, this.sourceLabel});

  final RetrievedMemoryItem item;
  final String? sourceLabel;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final ts = Theme.of(context).textTheme;

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: cs.surfaceContainerLow,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: cs.outlineVariant.withValues(alpha: 0.5),
          width: 0.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  item.memKey,
                  style: ts.labelSmall?.copyWith(
                    fontFamily: 'monospace',
                    color: cs.onSurfaceVariant,
                    fontWeight: FontWeight.w500,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (sourceLabel != null) ...[
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: cs.secondaryContainer.withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    sourceLabel!,
                    style: ts.labelSmall?.copyWith(
                      color: cs.onSecondaryContainer,
                      fontSize: 10,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 4),
          SelectableText(
            item.valuePreview,
            style: ts.bodySmall?.copyWith(color: cs.onSurface, height: 1.35),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Remote PC tool execution status indicator
//
// Renders compact inline progress rows when desktop__* or lm_* tools are
// routed to a remote PC worker.  Visually similar to _WorkflowStepsIndicator
// but uses a computer icon and distinguishes started / completed / failed.
// ---------------------------------------------------------------------------

class _RemoteToolStatusIndicator extends StatefulWidget {
  const _RemoteToolStatusIndicator({
    required this.statuses,
    required this.isStreaming,
  });

  final List<RemoteToolStatus> statuses;
  final bool isStreaming;

  @override
  State<_RemoteToolStatusIndicator> createState() =>
      _RemoteToolStatusIndicatorState();
}

class _RemoteToolStatusIndicatorState
    extends State<_RemoteToolStatusIndicator> {
  late bool _expanded = widget.isStreaming;

  @override
  void didUpdateWidget(_RemoteToolStatusIndicator old) {
    super.didUpdateWidget(old);
    if (old.isStreaming && !widget.isStreaming && _expanded) {
      setState(() => _expanded = false);
    }
  }

  /// Human-readable label for the desktop/lm_ tool name.
  String _toolLabel(String toolName) {
    // Strip prefix to get the semantic command name.
    if (toolName.startsWith('desktop__')) {
      final cmd = toolName.replaceFirst('desktop__', '');
      return _kDesktopToolLabels[cmd] ?? cmd;
    }
    if (toolName.startsWith('lm_')) {
      // lm_{id6}_{originalName} → extract original name
      final rest = toolName.substring(3); // strip "lm_"
      final idx = rest.indexOf('_');
      return idx >= 0 ? rest.substring(idx + 1) : rest;
    }
    return toolName;
  }

  static const _kDesktopToolLabels = <String, String>{
    'read_file': 'read_file',
    'write_file': 'write_file',
    'list_files': 'list_files',
    'search_files': 'search_files',
    'create_directory': 'create_directory',
    'move_file': 'move_file',
    'delete_file': 'delete_file',
    'file_info': 'file_info',
    'preview_image': 'preview_image',
    'find_images_matching': 'find_images_matching',
    'run_command': 'run_command',
    'run_script': 'run_script',
  };

  String _collapsedSummary(AppLocalizations l10n) {
    final completed = widget.statuses.where((s) => s.isCompleted).length;
    final total = widget.statuses.length;
    if (completed == total) {
      return l10n.remoteToolAllCompleted(total);
    }
    return l10n.remoteToolProgress(completed, total);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.statuses.isEmpty) return const SizedBox.shrink();
    final cs = Theme.of(context).colorScheme;
    final ts = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context)!;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: _expanded
          ? _buildExpanded(cs, ts, l10n)
          : _buildCollapsed(cs, ts, l10n),
    );
  }

  Widget _buildCollapsed(ColorScheme cs, TextTheme ts, AppLocalizations l10n) {
    return GestureDetector(
      onTap: () => setState(() => _expanded = true),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.expand_more_rounded, size: 14, color: cs.onSurfaceVariant),
          const SizedBox(width: 2),
          Icon(Icons.computer_rounded, size: 13, color: cs.primary),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              _collapsedSummary(l10n),
              style: ts.labelSmall?.copyWith(
                color: cs.onSurfaceVariant,
                fontSize: 11,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExpanded(ColorScheme cs, TextTheme ts, AppLocalizations l10n) {
    return GestureDetector(
      onTap: widget.isStreaming
          ? null
          : () => setState(() => _expanded = false),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final s in widget.statuses) _buildStatusRow(s, cs, ts, l10n),
        ],
      ),
    );
  }

  Widget _buildStatusRow(
    RemoteToolStatus s,
    ColorScheme cs,
    TextTheme ts,
    AppLocalizations l10n,
  ) {
    final bool isOk = s.ok ?? true;
    final Widget icon;
    final Color labelColor;

    if (s.isCompleted) {
      icon = Icon(
        isOk ? Icons.check_circle_outline_rounded : Icons.error_outline_rounded,
        size: 13,
        color: isOk ? cs.primary : cs.error,
      );
      labelColor = cs.onSurfaceVariant;
    } else {
      icon = SizedBox(
        width: 13,
        height: 13,
        child: CircularProgressIndicator(strokeWidth: 1.5, color: cs.primary),
      );
      labelColor = cs.onSurface;
    }

    final label = _toolLabel(s.toolName);
    final String statusText;
    if (s.isCompleted) {
      statusText = isOk ? l10n.remoteToolCompleted : l10n.remoteToolFailed;
    } else {
      statusText = l10n.remoteToolExecuting;
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 1),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          icon,
          const SizedBox(width: 4),
          Icon(Icons.computer_rounded, size: 12, color: cs.primary),
          const SizedBox(width: 3),
          Flexible(
            child: Text(
              '$statusText: $label',
              style: ts.labelSmall?.copyWith(color: labelColor, fontSize: 11),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

class _TypingIndicator extends StatefulWidget {
  const _TypingIndicator({required this.color});

  final Color color;

  @override
  State<_TypingIndicator> createState() => _TypingIndicatorState();
}

class _TypingIndicatorState extends State<_TypingIndicator>
    with TickerProviderStateMixin {
  late final List<AnimationController> _controllers;
  late final List<Animation<double>> _animations;

  @override
  void initState() {
    super.initState();
    _controllers = List.generate(
      3,
      (i) => AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 600),
      ),
    );
    _animations = _controllers
        .map(
          (c) => Tween<double>(
            begin: 0,
            end: 6,
          ).animate(CurvedAnimation(parent: c, curve: Curves.easeInOut)),
        )
        .toList();

    for (int i = 0; i < _controllers.length; i++) {
      Future.delayed(Duration(milliseconds: i * 150), () {
        if (mounted) _controllers[i].repeat(reverse: true);
      });
    }
  }

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(3, (i) {
        return AnimatedBuilder(
          animation: _animations[i],
          builder: (context, child) => Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: Transform.translate(
              offset: Offset(0, -_animations[i].value),
              child: Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: widget.color,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ),
        );
      }),
    );
  }
}

// ---------------------------------------------------------------------------
// Input bar
// ---------------------------------------------------------------------------

class _InputBar extends StatefulWidget {
  const _InputBar({
    required this.controller,
    required this.focusNode,
    required this.isSending,
    required this.isDisabled,
    required this.onSend,
    required this.onStop,
    required this.isEditing,
    required this.onCancelEdit,
    required this.l10n,
    required this.canAttach,
    required this.canPasteImages,
    required this.pendingAttachments,
    required this.onPickAttachments,
    required this.onRemoveAttachment,
    required this.onPasteAttachments,
    required this.onPasteWarning,
    required this.isListening,
    required this.onVoiceToggle,
    required this.onSendSupplement,
    this.contextPercentage,
    this.contextWindow,
    this.requestTokens,
    this.currentToolRound,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final bool isSending;
  final bool isDisabled;
  final VoidCallback onSend;
  final VoidCallback? onStop;
  final bool isEditing;
  final VoidCallback onCancelEdit;
  final AppLocalizations l10n;
  final bool canAttach;
  final bool canPasteImages;
  final List<ChatAttachment> pendingAttachments;
  final VoidCallback onPickAttachments;
  final ValueChanged<ChatAttachment> onRemoveAttachment;
  final ValueChanged<List<ChatAttachment>> onPasteAttachments;
  final ValueChanged<String> onPasteWarning;
  final bool isListening;
  final VoidCallback onVoiceToggle;

  /// Invoked when the user composes text WHILE [isSending] is true and
  /// taps the supplement (`↩`) button.  The single argument is the
  /// chosen mode: `"steer"` (default — server injects mid-turn) or
  /// `"enqueue"` (server holds until current stream ends, then
  /// auto-sends as a fresh turn).
  final ValueChanged<String> onSendSupplement;

  /// Server-computed context utilisation ratio (0.0–1.0+) from intermediate
  /// usage events.  Non-null only while streaming.
  final double? contextPercentage;

  /// The model's context window size in tokens.
  final int? contextWindow;

  /// Input tokens from the latest intermediate usage event.
  final int? requestTokens;

  /// 1-based tool-call round index within the current turn.
  final int? currentToolRound;

  @override
  State<_InputBar> createState() => _InputBarState();
}

class _InputBarState extends State<_InputBar>
    with SingleTickerProviderStateMixin {
  final _textScrollCtrl = ScrollController();
  bool _showTopFade = false;
  bool _showBottomFade = false;
  bool _hasText = false;
  late final AnimationController _pulseController;
  late final Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _textScrollCtrl.addListener(_onTextScroll);
    widget.controller.addListener(_onControllerChanged);
    _hasText = widget.controller.text.isNotEmpty;
    _pulseController = AnimationController(
      vsync: this,
      duration: AppDuration.pulse,
    );
    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.2).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
    // Desktop: Enter sends the message; Shift+Enter inserts a newline.
    // kIsWeb short-circuits before Platform.is* to avoid errors on web.
    if (isDesktopPlatform) {
      widget.focusNode.onKeyEvent = _handleKeyEvent;
    }
  }

  /// Desktop keyboard shortcut: Enter sends, Shift+Enter inserts newline.
  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    if (event.logicalKey != LogicalKeyboardKey.enter) {
      return KeyEventResult.ignored;
    }
    if (HardwareKeyboard.instance.isShiftPressed) return KeyEventResult.ignored;
    if (widget.isSending || widget.isDisabled) return KeyEventResult.ignored;
    widget.onSend();
    return KeyEventResult.handled;
  }

  void _onTextScroll() {
    if (!_textScrollCtrl.hasClients) return;
    final offset = _textScrollCtrl.offset;
    final maxExtent = _textScrollCtrl.position.maxScrollExtent;
    final newTop = offset > 4.0;
    final newBottom = maxExtent - offset > 4.0;
    if (newTop != _showTopFade || newBottom != _showBottomFade) {
      setState(() {
        _showTopFade = newTop;
        _showBottomFade = newBottom;
      });
    }
  }

  void _onControllerChanged() {
    final has = widget.controller.text.isNotEmpty;
    if (has != _hasText) setState(() => _hasText = has);
  }

  @override
  void didUpdateWidget(_InputBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.controller != oldWidget.controller) {
      oldWidget.controller.removeListener(_onControllerChanged);
      widget.controller.addListener(_onControllerChanged);
      _hasText = widget.controller.text.isNotEmpty;
    }
    if (widget.isListening && !oldWidget.isListening) {
      _pulseController.repeat(reverse: true);
    } else if (!widget.isListening && oldWidget.isListening) {
      _pulseController
        ..stop()
        ..reset();
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onControllerChanged);
    _textScrollCtrl.removeListener(_onTextScroll);
    _pulseController.dispose();
    _textScrollCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return SafeArea(
      top: false,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: kChatContentMaxWidth),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (widget.isEditing)
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: colorScheme.primaryContainer.withValues(
                        alpha: 0.6,
                      ),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.edit_outlined,
                          size: 16,
                          color: colorScheme.primary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            widget.l10n.chatMessageEditing,
                            style: Theme.of(context).textTheme.labelMedium
                                ?.copyWith(
                                  color: colorScheme.onPrimaryContainer,
                                ),
                          ),
                        ),
                        TextButton(
                          onPressed: widget.onCancelEdit,
                          child: Text(widget.l10n.chatMessageEditCancel),
                        ),
                      ],
                    ),
                  ),
                // Attachment preview strip
                if (widget.pendingAttachments.isNotEmpty) ...[
                  _AttachmentPreviewStrip(
                    attachments: widget.pendingAttachments,
                    onRemove: widget.onRemoveAttachment,
                  ),
                  const SizedBox(height: 8),
                ],
                // Streaming context usage indicator
                if (widget.isSending && widget.contextPercentage != null)
                  _StreamingTokenIndicator(
                    contextPercentage: widget.contextPercentage!,
                    contextWindow: widget.contextWindow,
                    requestTokens: widget.requestTokens,
                    toolRound: widget.currentToolRound,
                  ),
                // Floating input pill
                Material(
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(28),
                    side: BorderSide(
                      color: colorScheme.outlineVariant.withValues(alpha: 0.6),
                      width: 1,
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  color: colorScheme.surfaceContainerHighest,
                  child: Stack(
                    alignment: Alignment.bottomCenter,
                    children: [
                      // TextField natively takes the full width and handles scrolling.
                      // ShaderMask with BlendMode.dstIn is skipped on macOS/desktop:
                      // Impeller/Metal renders transparent padding areas as dark pixels
                      // instead of compositing them correctly, producing a dark stripe.
                      // The scroll-fade effect is not needed on desktop anyway.
                      _buildTextField(),
                      // Floating left button inside the pill
                      if (widget.canAttach)
                        Positioned(
                          left: 4,
                          bottom: 4,
                          child: IconButton(
                            icon: const Icon(Icons.attach_file_rounded),
                            onPressed: widget.isDisabled || widget.isSending
                                ? null
                                : widget.onPickAttachments,
                            iconSize: 22,
                            tooltip: widget.l10n.attachmentPickerTitle,
                            color: widget.isDisabled || widget.isSending
                                ? colorScheme.onSurface.withValues(alpha: 0.38)
                                : colorScheme.onSurfaceVariant,
                            style: IconButton.styleFrom(
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              padding: const EdgeInsets.all(8),
                              minimumSize: const Size(36, 36),
                            ),
                          ),
                        ),
                      // Floating right button inside the pill
                      Positioned(
                        right: 4,
                        bottom: 4,
                        child: _buildRightButton(colorScheme),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Builds the text field, wrapped in a ShaderMask fade on mobile.
  /// On macOS/desktop the ShaderMask is omitted because BlendMode.dstIn
  /// renders transparent padding areas as dark pixels on Metal/Impeller.
  ///
  /// On desktop, wraps the [TextField] in an [Actions] override for
  /// [PasteTextIntent] so clipboard images are pasted as attachments.
  Widget _buildTextField() {
    final isDesktop = !kIsWeb && isDesktopPlatform;

    final textField = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 44, maxHeight: 120),
      child: TextField(
        controller: widget.controller,
        focusNode: widget.focusNode,
        scrollController: _textScrollCtrl,
        maxLines: null,
        keyboardType: TextInputType.multiline,
        textInputAction: TextInputAction.newline,
        enabled: !widget.isDisabled,
        decoration: InputDecoration(
          hintText: widget.isListening
              ? widget.l10n.voiceInputListening
              : (widget.isSending && !widget.isDisabled
                    ? widget.l10n.composerHintSupplement
                    : widget.l10n.chatInputHint),
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          disabledBorder: InputBorder.none,
          contentPadding: EdgeInsets.only(
            left: widget.canAttach ? 48 : 16,
            right: 48,
            top: 12,
            bottom: 12,
          ),
          isDense: true,
        ),
        onSubmitted: widget.isDisabled
            ? null
            : (_) {
                if (widget.isSending && _hasText) {
                  widget.onSendSupplement('steer');
                } else if (!widget.isSending) {
                  widget.onSend();
                }
              },
      ),
    );

    // On desktop, override PasteTextIntent so document/file clipboard entries
    // are attached before any image preview bytes are considered. Text paste
    // still falls through to EditableText's default action.
    final Widget desktopTextField;
    if (isDesktop && widget.canAttach) {
      desktopTextField = _ClipboardAttachmentPasteOverride(
        allowImages: widget.canPasteImages,
        l10n: widget.l10n,
        onPasteAttachments: widget.onPasteAttachments,
        onPasteWarning: widget.onPasteWarning,
        child: textField,
      );
    } else {
      desktopTextField = textField;
    }

    if (isDesktop) return desktopTextField;

    return ShaderMask(
      shaderCallback: (bounds) => LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          _showTopFade ? Colors.transparent : Colors.black,
          Colors.black,
          Colors.black,
          _showBottomFade ? Colors.transparent : Colors.black,
        ],
        stops: const [0.0, 0.12, 0.88, 1.0],
      ).createShader(bounds),
      blendMode: BlendMode.dstIn,
      child: textField,
    );
  }

  /// Builds the right-side pill button, switching dynamically between:
  /// supplement (streaming + text) → stop (streaming only) → disabled
  /// arrow → listening mic → send → idle mic.
  Widget _buildRightButton(ColorScheme colorScheme) {
    // 1. LLM is streaming AND user has typed something → supplement button.
    //    A long-press on the button surfaces the steer/enqueue chooser.
    if (widget.isSending && _hasText && !widget.isDisabled) {
      return _SupplementButton(
        l10n: widget.l10n,
        onSendSteer: () => widget.onSendSupplement('steer'),
        onSendEnqueue: () => widget.onSendSupplement('enqueue'),
        colorScheme: colorScheme,
      );
    }
    // 2. LLM is streaming → stop button.
    if (widget.isSending) {
      return _SendButton(
        isSending: true,
        isDisabled: widget.isDisabled,
        onSend: widget.onSend,
        onStop: widget.onStop,
        colorScheme: colorScheme,
      );
    }
    // 2. Input blocked (interrupt / anonymous limit) → faded arrow.
    if (widget.isDisabled) {
      return SizedBox(
        width: 36,
        height: 36,
        child: Icon(
          Icons.arrow_upward_rounded,
          color: colorScheme.onSurface.withValues(alpha: 0.38),
          size: 20,
        ),
      );
    }
    // 3. Voice recording active → animated mic (tap to stop).
    if (widget.isListening) {
      return _ListeningButton(
        animation: _pulseAnimation,
        onTap: widget.onVoiceToggle,
        colorScheme: colorScheme,
      );
    }
    // 4. Text entered → send button.
    if (_hasText) {
      return _SendButton(
        isSending: false,
        isDisabled: false,
        onSend: widget.onSend,
        onStop: widget.onStop,
        colorScheme: colorScheme,
      );
    }
    // 5. Empty text, idle → microphone button.
    return _MicButton(onTap: widget.onVoiceToggle, colorScheme: colorScheme);
  }
}

// ---------------------------------------------------------------------------
// Clipboard attachment paste override (desktop only)
// ---------------------------------------------------------------------------

/// Overrides the [PasteTextIntent] action for a descendant [TextField] so that
/// clipboard files are automatically added as attachments.
///
/// On desktop platforms, Cmd+V (macOS) / Ctrl+V (Windows, Linux) triggers a
/// [PasteTextIntent] through Flutter's [DefaultTextEditingShortcuts]. On macOS,
/// the native `paste:` selector from the menu bar also triggers the same
/// action. By overriding the [Action] for [PasteTextIntent] in the widget tree
/// (rather than intercepting the raw key event), both code-paths are handled
/// uniformly.
///
/// **Behaviour:**
/// 1. Read file references first (.docx/.xlsx/text docs or image files).
/// 2. If rich text/plain text is present, fall through to normal text paste.
/// 3. Only when neither file nor text exists, read raw clipboard image bytes.
class _ClipboardAttachmentPasteOverride extends StatelessWidget {
  const _ClipboardAttachmentPasteOverride({
    required this.allowImages,
    required this.l10n,
    required this.onPasteAttachments,
    required this.onPasteWarning,
    required this.child,
  });

  final bool allowImages;
  final AppLocalizations l10n;
  final ValueChanged<List<ChatAttachment>> onPasteAttachments;
  final ValueChanged<String> onPasteWarning;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Actions(
      actions: <Type, Action<Intent>>{
        PasteTextIntent: _PasteWithAttachmentAction(
          allowImages: allowImages,
          l10n: l10n,
          onPasteAttachments: onPasteAttachments,
          onPasteWarning: onPasteWarning,
        ),
      },
      child: child,
    );
  }
}

/// Custom [Action] for [PasteTextIntent] that checks the clipboard for
/// document/file attachments before falling back to text paste.
class _PasteWithAttachmentAction extends Action<PasteTextIntent> {
  _PasteWithAttachmentAction({
    required this.allowImages,
    required this.l10n,
    required this.onPasteAttachments,
    required this.onPasteWarning,
  });

  final bool allowImages;
  final AppLocalizations l10n;
  final ValueChanged<List<ChatAttachment>> onPasteAttachments;
  final ValueChanged<String> onPasteWarning;

  @override
  Object? invoke(PasteTextIntent intent) {
    // Capture callingAction synchronously — it is only valid during the
    // current invocation frame and will be null after an await boundary.
    final fallback = callingAction;
    _pasteAsync(intent, fallback);
    return null;
  }

  Future<void> _pasteAsync(
    PasteTextIntent intent,
    Action<PasteTextIntent>? fallback,
  ) async {
    final result = await ClipboardAttachmentReader.readFromClipboard(
      allowImages: allowImages,
    );
    if (result.attachments.isNotEmpty) {
      onPasteAttachments(result.attachments);
      if (result.unsupportedFileCount > 0 || result.oversizedFileCount > 0) {
        onPasteWarning(l10n.clipboardPastePartialUnsupported);
      }
      return;
    }

    if (result.sawClipboardFiles) {
      if (result.oversizedFileCount > 0) {
        onPasteWarning(l10n.attachmentSizeExceeded);
      } else if (result.unsupportedFileCount > 0) {
        onPasteWarning(l10n.clipboardPasteUnsupportedFile);
      }
      return;
    }

    if (result.shouldFallbackToTextPaste) {
      fallback?.invoke(intent);
      return;
    }

    fallback?.invoke(intent);
  }
}

// ---------------------------------------------------------------------------
// Attachment preview strip (input bar, pre-send)
// ---------------------------------------------------------------------------

class _AttachmentPreviewStrip extends StatelessWidget {
  const _AttachmentPreviewStrip({
    required this.attachments,
    required this.onRemove,
  });

  final List<ChatAttachment> attachments;
  final ValueChanged<ChatAttachment> onRemove;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return SizedBox(
      height: 64,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(vertical: 4),
        itemCount: attachments.length,
        separatorBuilder: (context, index) => const SizedBox(width: 6),
        itemBuilder: (_, i) {
          final a = attachments[i];
          return Stack(
            clipBehavior: Clip.none,
            children: [
              _AttachmentThumb(attachment: a, size: 56),
              Positioned(
                top: -4,
                right: -4,
                child: GestureDetector(
                  onTap: () => onRemove(a),
                  child: Container(
                    width: 18,
                    height: 18,
                    decoration: BoxDecoration(
                      color: colorScheme.error,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.close,
                      size: 12,
                      color: colorScheme.onError,
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Attachment bubble grid (user message, post-send)
// ---------------------------------------------------------------------------

class _AttachmentBubbleGrid extends StatelessWidget {
  const _AttachmentBubbleGrid({required this.attachments});

  final List<ChatAttachment> attachments;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: attachments
          .map((a) => _AttachmentThumb(attachment: a, size: 80))
          .toList(),
    );
  }
}

// ---------------------------------------------------------------------------
// Reusable attachment thumbnail (image preview or file chip)
// ---------------------------------------------------------------------------

class _AttachmentThumb extends StatelessWidget {
  const _AttachmentThumb({required this.attachment, required this.size});

  final ChatAttachment attachment;
  final double size;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    if (attachment.type == AttachmentType.image) {
      // Prefer in-memory bytes (clipboard paste, fresh pick) — they survive
      // even when no on-disk file exists, which is the case for images
      // produced by [ClipboardImageReader].  Fall back to filePath for
      // gallery-picked images that have a real path on disk.
      final bytes = attachment.bytes;
      if (bytes != null && bytes.isNotEmpty) {
        return ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: SizedBox(
            width: size,
            height: size,
            child: Image.memory(
              bytes,
              fit: BoxFit.cover,
              gaplessPlayback: true,
              errorBuilder: (_, __, ___) => Container(
                color: colorScheme.surfaceContainerHigh,
                child: Icon(
                  Icons.broken_image_rounded,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
        );
      }
      if (attachment.filePath.isNotEmpty) {
        final file = File(attachment.filePath);
        return ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: SizedBox(
            width: size,
            height: size,
            child: file.existsSync()
                ? Image.file(file, fit: BoxFit.cover)
                : Container(
                    color: colorScheme.surfaceContainerHigh,
                    child: Icon(
                      Icons.image_rounded,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
          ),
        );
      }
      // Image attachment with neither bytes nor filePath — show a placeholder
      // rather than falling through to the generic file chip.
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(Icons.image_rounded, color: colorScheme.onSurfaceVariant),
      );
    }

    // Non-image attachment chip
    final icon = switch (attachment.type) {
      AttachmentType.document => Icons.description_rounded,
      AttachmentType.audio => Icons.audiotrack_rounded,
      AttachmentType.video => Icons.videocam_rounded,
      _ => Icons.attach_file_rounded,
    };

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: size * 0.35, color: colorScheme.onSurfaceVariant),
          if (attachment.fileName != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: Text(
                attachment.fileName!,
                style: Theme.of(
                  context,
                ).textTheme.labelSmall?.copyWith(fontSize: 9),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
              ),
            ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Attachment picker sheet (modal bottom sheet)
// ---------------------------------------------------------------------------

class _AttachmentPickerSheet extends StatelessWidget {
  const _AttachmentPickerSheet({
    required this.l10n,
    required this.canPickImages,
    required this.onPicked,
  });

  final AppLocalizations l10n;
  final bool canPickImages;
  final ValueChanged<List<ChatAttachment>> onPicked;

  static const int _maxFileSizeBytes =
      ChatAttachmentLimits.maxDirectUploadBytes;

  String _id() => DateTime.now().microsecondsSinceEpoch.toString();

  Future<void> _pickImages(BuildContext context) async {
    final picker = ImagePicker();
    final images = await picker.pickMultiImage(
      imageQuality: 80,
      maxWidth: 1920,
      maxHeight: 1920,
    );
    final result = <ChatAttachment>[];
    for (final img in images) {
      final bytes = await img.readAsBytes();
      if (bytes.length > _maxFileSizeBytes) continue;
      final mimeType = img.mimeType ?? lookupMimeType(img.name) ?? 'image/jpeg';
      result.add(
        ChatAttachment(
          id: _id(),
          type: AttachmentType.image,
          filePath: img.path,
          mimeType: mimeType,
          fileSize: bytes.length,
          fileName: img.name,
          bytes: bytes,
        ),
      );
    }
    if (result.isNotEmpty) onPicked(result);
  }

  Future<void> _pickCamera(BuildContext context) async {
    final picker = ImagePicker();
    final img = await picker.pickImage(
      source: ImageSource.camera,
      imageQuality: 80,
      maxWidth: 1920,
      maxHeight: 1920,
    );
    if (img == null) return;
    final bytes = await img.readAsBytes();
    if (bytes.length > _maxFileSizeBytes) {
      if (context.mounted) {
        ProviderScope.containerOf(
          context,
        ).read(appNotifierProvider.notifier).error(l10n.attachmentSizeExceeded);
      }
      return;
    }
    final mimeType = img.mimeType ?? lookupMimeType(img.name) ?? 'image/jpeg';
    onPicked([
      ChatAttachment(
        id: _id(),
        type: AttachmentType.image,
        filePath: img.path,
        mimeType: mimeType,
        fileSize: bytes.length,
        fileName: img.name,
        bytes: bytes,
      ),
    ]);
  }

  Future<void> _pickDocuments(BuildContext context) async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: [...ChatAttachmentSupport.documentExtensions],
      withData: true,
      allowMultiple: true,
    );
    if (result == null) return;
    final files = result.files
        .where((f) => f.bytes != null && f.bytes!.length <= _maxFileSizeBytes)
        .toList();
    if (result.files.length != files.length && context.mounted) {
      ProviderScope.containerOf(
        context,
      ).read(appNotifierProvider.notifier).error(l10n.attachmentSizeExceeded);
    }
    final attachments = files.map((f) {
      final mime = lookupMimeType(f.name) ?? 'application/octet-stream';
      return ChatAttachment(
        id: _id(),
        type: AttachmentType.document,
        filePath: f.path ?? '',
        mimeType: mime,
        fileSize: f.size,
        fileName: f.name,
        bytes: f.bytes,
      );
    }).toList();
    if (attachments.isNotEmpty) onPicked(attachments);
  }

  Future<void> _pickAudio(BuildContext context) async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.audio,
      withData: true,
      allowMultiple: false,
    );
    if (result == null || result.files.isEmpty) return;
    final f = result.files.first;
    if (f.bytes == null || f.bytes!.length > _maxFileSizeBytes) {
      if (context.mounted) {
        ProviderScope.containerOf(
          context,
        ).read(appNotifierProvider.notifier).error(l10n.attachmentSizeExceeded);
      }
      return;
    }
    final mime = lookupMimeType(f.name) ?? 'audio/mpeg';
    onPicked([
      ChatAttachment(
        id: _id(),
        type: AttachmentType.audio,
        filePath: f.path ?? '',
        mimeType: mime,
        fileSize: f.size,
        fileName: f.name,
        bytes: f.bytes,
      ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final theme = Theme.of(context);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.attachmentPickerTitle,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                if (canPickImages) ...[
                  _PickerOption(
                    icon: Icons.photo_library_rounded,
                    label: l10n.attachmentPickerImage,
                    color: colorScheme.primary,
                    onTap: () => _pickImages(context),
                  ),
                  _PickerOption(
                    icon: Icons.camera_alt_rounded,
                    label: l10n.attachmentPickerCamera,
                    color: colorScheme.secondary,
                    onTap: () => _pickCamera(context),
                  ),
                ],
                _PickerOption(
                  icon: Icons.description_rounded,
                  label: l10n.attachmentPickerDocument,
                  color: colorScheme.tertiary,
                  onTap: () => _pickDocuments(context),
                ),
                _PickerOption(
                  icon: Icons.audiotrack_rounded,
                  label: l10n.attachmentPickerAudio,
                  color: const Color(0xFF9C27B0),
                  onTap: () => _pickAudio(context),
                ),
              ],
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

class _PickerOption extends StatelessWidget {
  const _PickerOption({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: color.withAlpha(24),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 28, color: color),
          ),
          const SizedBox(height: 6),
          Text(label, style: Theme.of(context).textTheme.labelSmall),
        ],
      ),
    );
  }
}

String _markdownToPlainText(String markdown) {
  var text = markdown;

  // Strip display LaTeX blocks ($$...$$) — keep the contents.
  text = text.replaceAllMapped(
    RegExp(r'\$\$([\s\S]*?)\$\$', dotAll: true),
    (match) => match.group(1)?.trim() ?? '',
  );
  // Strip inline LaTeX ($...$).
  text = text.replaceAllMapped(
    RegExp(r'\$([^$\n]+?)\$'),
    (match) => match.group(1)?.trim() ?? '',
  );
  // Strip block LaTeX \[...\].
  text = text.replaceAllMapped(
    RegExp(r'\\\[([\s\S]*?)\\\]', dotAll: true),
    (match) => match.group(1)?.trim() ?? '',
  );
  // Strip inline LaTeX \(...\).
  text = text.replaceAllMapped(
    RegExp(r'\\\(([\s\S]*?)\\\)', dotAll: true),
    (match) => match.group(1)?.trim() ?? '',
  );

  text = text.replaceAllMapped(
    RegExp(r'```[a-zA-Z0-9_-]*\n([\s\S]*?)```'),
    (match) => '\n${match.group(1)?.trim() ?? ''}\n',
  );
  text = text.replaceAllMapped(
    RegExp(r'`([^`]+)`'),
    (match) => match.group(1) ?? '',
  );
  text = text.replaceAllMapped(
    RegExp(r'!\[([^\]]*)\]\(([^)]+)\)'),
    (match) => match.group(1) ?? '',
  );
  text = text.replaceAllMapped(
    RegExp(r'\[([^\]]+)\]\(([^)]+)\)'),
    (match) => '${match.group(1)} (${match.group(2)})',
  );
  text = text.replaceAll(RegExp(r'^#{1,6}\s*', multiLine: true), '');
  text = text.replaceAll(RegExp(r'^\s*>\s?', multiLine: true), '');
  text = text.replaceAll(RegExp(r'^\s*[-*+]\s+', multiLine: true), '• ');
  text = text.replaceAll(RegExp(r'^\s*\d+\.\s+', multiLine: true), '');
  text = text.replaceAll(RegExp(r'\*\*|__|~~'), '');
  text = text.replaceAll(RegExp(r'\*|_'), '');
  text = text.replaceAll(RegExp(r'\n{3,}'), '\n\n');

  return text.trim();
}

class _SendButton extends StatelessWidget {
  const _SendButton({
    required this.isSending,
    required this.isDisabled,
    required this.onSend,
    required this.onStop,
    required this.colorScheme,
  });

  final bool isSending;
  final bool isDisabled;
  final VoidCallback onSend;
  final VoidCallback? onStop;
  final ColorScheme colorScheme;

  @override
  Widget build(BuildContext context) {
    if (isDisabled && !isSending) {
      return Container(
        width: 36,
        height: 36,
        alignment: Alignment.center,
        color: Colors.transparent,
        child: Icon(
          Icons.arrow_upward_rounded,
          color: colorScheme.onSurface.withValues(alpha: 0.38),
          size: 20,
        ),
      );
    }

    return Material(
      color: isSending ? colorScheme.errorContainer : colorScheme.primary,
      shape: const CircleBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: isSending ? onStop : onSend,
        child: SizedBox(
          width: 36,
          height: 36,
          child: Icon(
            isSending ? Icons.stop_rounded : Icons.arrow_upward_rounded,
            color: isSending
                ? colorScheme.onErrorContainer
                : colorScheme.onPrimary,
            size: 20,
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Voice input widgets
// ---------------------------------------------------------------------------

/// Right-side button rendered when the agent is streaming AND the user
/// has typed text (constraint #19 — in-flight user supplement).  Tapping
/// posts the supplement in the default `steer` mode (server injects
/// mid-turn between CallToolsNode iterations).  Long-pressing surfaces
/// a popup menu allowing the user to pick `enqueue` mode (server holds
/// the supplement until the running stream ends, then auto-sends as a
/// fresh user turn).
///
/// Visual: outlined `↩` icon with primary color tint to differentiate
/// from the regular send (filled circle) and stop (red circle) buttons.
class _SupplementButton extends StatelessWidget {
  const _SupplementButton({
    required this.l10n,
    required this.onSendSteer,
    required this.onSendEnqueue,
    required this.colorScheme,
  });

  final AppLocalizations l10n;
  final VoidCallback onSendSteer;
  final VoidCallback onSendEnqueue;
  final ColorScheme colorScheme;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: l10n.supplementSendTooltip,
      child: Material(
        color: colorScheme.primary.withValues(alpha: 0.12),
        shape: CircleBorder(
          side: BorderSide(
            color: colorScheme.primary.withValues(alpha: 0.4),
            width: 1.5,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onSendSteer,
          onLongPress: () => _showModeMenu(context),
          child: SizedBox(
            width: 36,
            height: 36,
            child: Icon(
              Icons.subdirectory_arrow_left_rounded,
              color: colorScheme.primary,
              size: 20,
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showModeMenu(BuildContext context) async {
    final picked = await showMenu<String>(
      context: context,
      position: const RelativeRect.fromLTRB(0, 0, 0, 0),
      items: [
        PopupMenuItem(value: 'steer', child: Text(l10n.supplementMenuSteer)),
        PopupMenuItem(
          value: 'enqueue',
          child: Text(l10n.supplementMenuEnqueue),
        ),
      ],
    );
    if (picked == 'steer') onSendSteer();
    if (picked == 'enqueue') onSendEnqueue();
  }
}

/// Idle microphone icon — shown when the text field is empty and not sending.
/// Tapping begins a new voice recording session.
/// Compact chip rendered under a user message bubble to indicate
/// supplement state.  See [_UserMessageSurface] / constraint #19.
class _SupplementChip extends StatelessWidget {
  const _SupplementChip({
    required this.label,
    required this.colorScheme,
    this.highlight = false,
  });

  final String label;
  final ColorScheme colorScheme;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final bg = highlight
        ? colorScheme.onPrimary.withValues(alpha: 0.20)
        : colorScheme.onPrimary.withValues(alpha: 0.10);
    final fg = colorScheme.onPrimary.withValues(alpha: 0.85);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: fg,
          fontSize: 11,
          fontWeight: highlight ? FontWeight.w600 : FontWeight.w500,
        ),
      ),
    );
  }
}

class _MicButton extends StatelessWidget {
  const _MicButton({required this.onTap, required this.colorScheme});

  final VoidCallback onTap;
  final ColorScheme colorScheme;

  @override
  Widget build(BuildContext context) {
    // Matches the attachment button's visual weight: no background, icon only.
    return IconButton(
      icon: const Icon(Icons.mic_rounded),
      onPressed: onTap,
      iconSize: 22,
      color: colorScheme.onSurfaceVariant,
      style: IconButton.styleFrom(
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        padding: const EdgeInsets.all(8),
        minimumSize: const Size(36, 36),
      ),
    );
  }
}

/// Animated microphone button shown while the STT engine is actively listening.
/// Pulses with a scale animation; tapping it stops the recording session.
class _ListeningButton extends StatelessWidget {
  const _ListeningButton({
    required this.animation,
    required this.onTap,
    required this.colorScheme,
  });

  final Animation<double> animation;
  final VoidCallback onTap;
  final ColorScheme colorScheme;

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: animation,
      child: Material(
        color: colorScheme.error,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 36,
            height: 36,
            child: Icon(
              Icons.mic_rounded,
              color: colorScheme.onError,
              size: 20,
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Message Attachment Grid (For rendered chat bubbles)
// ---------------------------------------------------------------------------

class _MessageAttachmentGrid extends StatelessWidget {
  const _MessageAttachmentGrid({
    required this.attachments,
    required this.messageId,
  });

  final List<ChatAttachment> attachments;
  final String messageId;

  @override
  Widget build(BuildContext context) {
    if (attachments.length == 1 &&
        attachments.first.type == AttachmentType.image) {
      return _MessageAttachmentThumb(
        attachment: attachments.first,
        messageId: messageId,
        isSingle: true,
      );
    }

    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: attachments
          .map(
            (a) => _MessageAttachmentThumb(
              attachment: a,
              messageId: messageId,
              isSingle: false,
            ),
          )
          .toList(),
    );
  }
}

class _MessageAttachmentThumb extends StatelessWidget {
  const _MessageAttachmentThumb({
    required this.attachment,
    required this.messageId,
    required this.isSingle,
  });

  final ChatAttachment attachment;
  final String messageId;
  final bool isSingle;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    if (attachment.type == AttachmentType.image) {
      final bytes = attachment.bytes;
      final hasFile = attachment.filePath.isNotEmpty;
      final file = hasFile ? File(attachment.filePath) : null;
      final fileExists = file != null && file.existsSync();

      // Resolve the image provider: prefer in-memory bytes (clipboard paste,
      // fresh pick) → then on-disk file (gallery pick, persisted cache).
      final ImageProvider? imageProvider;
      if (bytes != null && bytes.isNotEmpty) {
        imageProvider = MemoryImage(bytes);
      } else if (fileExists) {
        imageProvider = FileImage(file);
      } else {
        imageProvider = null;
      }

      final heroTag = 'image_${messageId}_${attachment.id}';
      final width = isSingle ? null : 100.0;
      final height = isSingle ? null : 100.0;

      Widget content;
      if (imageProvider != null) {
        content = Image(
          image: imageProvider,
          width: width,
          height: height,
          fit: isSingle ? BoxFit.contain : BoxFit.cover,
          gaplessPlayback: true,
          errorBuilder: (_, __, ___) => Container(
            width: width ?? 200,
            height: height ?? 240,
            color: colorScheme.onPrimary.withValues(alpha: 0.1),
            child: Icon(
              Icons.broken_image_rounded,
              color: colorScheme.onPrimary.withValues(alpha: 0.6),
            ),
          ),
        );
        if (isSingle) {
          content = ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 240, maxHeight: 320),
            child: content,
          );
        }
      } else {
        content = Container(
          width: width ?? 200,
          height: height ?? 240,
          color: colorScheme.onPrimary.withValues(alpha: 0.1),
          child: Icon(
            Icons.broken_image_rounded,
            color: colorScheme.onPrimary.withValues(alpha: 0.6),
          ),
        );
      }

      return GestureDetector(
        onTap: () {
          if (imageProvider != null) {
            Navigator.of(context).push(
              PageRouteBuilder(
                opaque: false,
                transitionDuration: const Duration(milliseconds: 300),
                pageBuilder: (ctx, anim, secondaryAnim) =>
                    _FullScreenImageViewer(
                      imageProvider: imageProvider!,
                      heroTag: heroTag,
                    ),
                transitionsBuilder: (ctx, anim, secondaryAnim, child) {
                  return FadeTransition(opacity: anim, child: child);
                },
              ),
            );
          }
        },
        child: Hero(
          tag: heroTag,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: content,
          ),
        ),
      );
    }

    final icon = switch (attachment.type) {
      AttachmentType.document => Icons.description_rounded,
      AttachmentType.audio => Icons.audiotrack_rounded,
      AttachmentType.video => Icons.videocam_rounded,
      _ => Icons.attach_file_rounded,
    };

    final size = isSingle ? 120.0 : 100.0;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: colorScheme.onPrimary.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            size: size * 0.35,
            color: colorScheme.onPrimary.withValues(alpha: 0.8),
          ),
          if (attachment.fileName != null) ...[
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(
                attachment.fileName!,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  fontSize: 10,
                  color: colorScheme.onPrimary,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _FullScreenImageViewer extends StatefulWidget {
  const _FullScreenImageViewer({
    required this.imageProvider,
    required this.heroTag,
  });

  final ImageProvider imageProvider;
  final String heroTag;

  @override
  State<_FullScreenImageViewer> createState() => _FullScreenImageViewerState();
}

class _FullScreenImageViewerState extends State<_FullScreenImageViewer> {
  final _transformationController = TransformationController();

  void _handleDoubleTap(TapDownDetails details) {
    if (_transformationController.value != Matrix4.identity()) {
      _transformationController.value = Matrix4.identity();
    } else {
      final position = details.localPosition;
      _transformationController.value = Matrix4.identity()
        ..translate(-position.dx * 1.5, -position.dy * 1.5)
        ..scale(2.5);
    }
    setState(() {});
  }

  @override
  void dispose() {
    _transformationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      extendBodyBehindAppBar: true,
      body: GestureDetector(
        onDoubleTapDown: _handleDoubleTap,
        onTap: () => Navigator.of(context).pop(),
        child: Container(
          color: Colors.black,
          alignment: Alignment.center,
          child: InteractiveViewer(
            transformationController: _transformationController,
            maxScale: 6.0,
            child: Hero(
              tag: widget.heroTag,
              child: Image(
                image: widget.imageProvider,
                fit: BoxFit.contain,
                width: double.infinity,
                height: double.infinity,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Image generation capability indicator (top bar)
// ---------------------------------------------------------------------------

class _ImageGenIndicator extends ConsumerWidget {
  const _ImageGenIndicator({required this.l10n});

  final AppLocalizations l10n;

  /// Providers known to support image-to-image (I2I) via reference image.
  static const _i2iProviders = {'minimax'};

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final capability = ref.watch(_imageGenCapabilityProvider);
    final data = capability.valueOrNull;
    if (data == null || !data.available) return const SizedBox.shrink();

    final colorScheme = Theme.of(context).colorScheme;
    final supportsI2I = _i2iProviders.contains(data.provider);

    // Low-key icon-only indicator: a subtle palette glyph that signals the
    // active model can generate images. Tap opens the same info sheet as the
    // legacy chip — keeps discoverability without consuming top-bar width.
    return IconButton(
      icon: Icon(
        Icons.palette_outlined,
        size: 20,
        color: colorScheme.onSurfaceVariant,
      ),
      tooltip: l10n.imageGenChipLabel,
      visualDensity: VisualDensity.compact,
      padding: const EdgeInsets.all(6),
      constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
      splashRadius: 20,
      onPressed: () => _showImageGenInfo(context, supportsI2I),
    );
  }

  void _showImageGenInfo(BuildContext context, bool supportsI2I) {
    final colorScheme = Theme.of(context).colorScheme;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 32,
                  height: 4,
                  decoration: BoxDecoration(
                    color: colorScheme.onSurfaceVariant.withValues(alpha: 0.4),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Icon(Icons.palette_rounded, color: colorScheme.tertiary),
                  const SizedBox(width: 8),
                  Text(
                    l10n.imageGenInfoTitle,
                    style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                l10n.imageGenInfoBody +
                    (supportsI2I ? l10n.imageGenInfoBodyI2I : ''),
                style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: Text(l10n.imageGenInfoGotIt),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Remote device selector chip (top bar)
// ---------------------------------------------------------------------------

class _DeviceSelectorChip extends ConsumerWidget {
  const _DeviceSelectorChip({required this.l10n});

  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final targetDeviceId = ref.watch(
      chatProvider.select((s) => s.targetDeviceId),
    );
    // Hide the chip entirely when the user has no remote PCs connected.
    // The icon should only surface when there's something to select.  We
    // additionally keep it visible whenever a target is currently selected
    // (defensive: a stale selection should remain togglable / clearable even
    // if the device briefly drops out of the polled list).
    final remoteDevices = ref.watch(connectedRemoteDevicesProvider).valueOrNull;
    final hasRemoteDevices = remoteDevices != null && remoteDevices.isNotEmpty;
    final hasSelection = targetDeviceId != null;
    if (!hasRemoteDevices && !hasSelection) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(right: 4),
      child: Badge(
        isLabelVisible: hasSelection,
        child: IconButton.filledTonal(
          icon: const Icon(Icons.computer_rounded),
          tooltip: l10n.remoteDevicesTitle,
          onPressed: () => _showDeviceSheet(context, ref),
          style: IconButton.styleFrom(
            backgroundColor: colorScheme.surface.withValues(alpha: 0.8),
            elevation: 0,
          ),
        ),
      ),
    );
  }

  Future<void> _showDeviceSheet(BuildContext context, WidgetRef ref) async {
    final currentDeviceId = ref.read(
      chatProvider.select((s) => s.targetDeviceId),
    );
    // Prefer the freshly polled list from the provider; fall back to a direct
    // fetch if the stream hasn't emitted yet (e.g. very first build).  Both
    // paths exclude the local host.
    final cached = ref.read(connectedRemoteDevicesProvider).valueOrNull;
    List<RemoteDevice> devices;
    if (cached != null) {
      devices = cached;
    } else {
      try {
        devices = await ref
            .read(remoteDeviceRepositoryProvider)
            .fetchConnectedRemoteDevices();
      } catch (_) {
        devices = const [];
      }
    }
    if (!context.mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _DeviceSelectionSheet(
        devices: devices,
        currentDeviceId: currentDeviceId,
        l10n: l10n,
        onSelect: (id) =>
            ref.read(chatProvider.notifier).selectTargetDevice(id),
        onClaimPairingCode: () async {
          await showDialog<void>(
            context: context,
            builder: (_) => _PairingCodeClaimDialog(l10n: l10n),
          );
          // Refresh device list after potential successful claim
          ref.invalidate(connectedRemoteDevicesProvider);
        },
      ),
    );
  }
}

class _DeviceSelectionSheet extends StatelessWidget {
  const _DeviceSelectionSheet({
    required this.devices,
    required this.currentDeviceId,
    required this.l10n,
    required this.onSelect,
    required this.onClaimPairingCode,
  });

  final List<RemoteDevice> devices;
  final String? currentDeviceId;
  final AppLocalizations l10n;
  final void Function(String?) onSelect;
  final VoidCallback onClaimPairingCode;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    // Group devices by ownership
    final ownDevices =
        devices.where((d) => d.ownerUserId == null).toList();
    final crossDevices =
        devices.where((d) => d.ownerUserId != null).toList();

    Widget _buildDeviceTile(RemoteDevice device) => ListTile(
          leading: Icon(
            Icons.computer_rounded,
            color: device.deviceId == currentDeviceId
                ? colorScheme.primary
                : colorScheme.onSurfaceVariant,
          ),
          title: Text(device.displayLabel),
          selected: device.deviceId == currentDeviceId,
          selectedColor: colorScheme.primary,
          onTap: () {
            onSelect(device.deviceId);
            Navigator.of(context).pop();
          },
        );

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
              child: Text(
                l10n.remoteDevicesSelectTitle,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            // 'No remote PC' option
            ListTile(
              leading: Icon(
                Icons.close_rounded,
                color: colorScheme.onSurfaceVariant,
              ),
              title: Text(l10n.remoteDevicesNone),
              selected: currentDeviceId == null,
              selectedColor: colorScheme.primary,
              onTap: () {
                onSelect(null);
                Navigator.of(context).pop();
              },
            ),
            if (devices.isEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
                child: Text(
                  l10n.remoteDevicesEmpty,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              )
            else ...[
              if (ownDevices.isNotEmpty) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 2),
                  child: Text(
                    l10n.remoteDevicesSectionOwn,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                ...ownDevices.map(_buildDeviceTile),
              ],
              if (crossDevices.isNotEmpty) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 2),
                  child: Text(
                    l10n.remoteDevicesSectionAuthorized,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                ...crossDevices.map(_buildDeviceTile),
              ],
            ],
            const Divider(height: 16),
            // Connect via pairing code
            ListTile(
              leading: Icon(
                Icons.qr_code_scanner_rounded,
                color: colorScheme.onSurfaceVariant,
              ),
              title: Text(l10n.remoteDevicesConnectPairingCode),
              onTap: () {
                Navigator.of(context).pop();
                onClaimPairingCode();
              },
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Pairing-code claim dialog
// ---------------------------------------------------------------------------

class _PairingCodeClaimDialog extends ConsumerStatefulWidget {
  const _PairingCodeClaimDialog({required this.l10n});

  final AppLocalizations l10n;

  @override
  ConsumerState<_PairingCodeClaimDialog> createState() =>
      _PairingCodeClaimDialogState();
}

class _PairingCodeClaimDialogState
    extends ConsumerState<_PairingCodeClaimDialog> {
  final _controller = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _claim() async {
    final raw = _controller.text.replaceAll(RegExp(r'\s'), '');
    if (raw.length != 6) {
      ref.notify.warning(widget.l10n.deviceAuthClaimInvalid);
      return;
    }
    setState(() => _loading = true);
    try {
      final repo = ref.read(deviceAuthRepositoryProvider);
      await repo.claimPairingCode(raw);
      if (!mounted) return;
      ref.notify.success(widget.l10n.deviceAuthClaimSuccess);
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      final msg = e.toString().toLowerCase();
      if (msg.contains('expired')) {
        ref.notify.error(widget.l10n.deviceAuthClaimExpired);
      } else if (msg.contains('invalid') || msg.contains('not found')) {
        ref.notify.error(widget.l10n.deviceAuthClaimInvalid);
      } else if (msg.contains('own device') || msg.contains('cannot pair')) {
        // Defensive: shown only if connected to an older server version that
        // still blocks same-account pairing.  Guides user to the correct flow.
        ref.notify.error(widget.l10n.deviceAuthClaimOwnDevice);
      } else {
        ref.notify.error(widget.l10n.deviceAuthClaimFailed);
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = widget.l10n;
    return AlertDialog(
      title: Text(l10n.deviceAuthClaimTitle),
      content: TextField(
        controller: _controller,
        autofocus: true,
        maxLength: 7, // 6 digits + optional space
        keyboardType: TextInputType.number,
        decoration: InputDecoration(
          hintText: l10n.deviceAuthClaimHint,
          counterText: '',
        ),
        onSubmitted: (_) => _claim(),
      ),
      actions: [
        TextButton(
          onPressed: _loading ? null : () => Navigator.of(context).pop(),
          child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
        ),
        FilledButton(
          onPressed: _loading ? null : _claim,
          child: _loading
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(l10n.deviceAuthClaimAction),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Workspace badge — opens the picker sheet
// ---------------------------------------------------------------------------

class _WorkspaceBadge extends ConsumerWidget {
  const _WorkspaceBadge({required this.l10n});

  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeId = ref.watch(chatProvider.select((s) => s.activeWorkspaceId));
    final workspaces = ref.watch(
      workspaceNotifierProvider.select((s) => s.workspaces),
    );

    String? activeName;
    if (activeId != null) {
      for (final w in workspaces) {
        if (w.id == activeId) {
          activeName = w.name;
          break;
        }
      }
    }
    final colorScheme = Theme.of(context).colorScheme;
    final hasSelection = activeName != null;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Tooltip(
        message: hasSelection
            ? l10n.workspaceBadgeTooltip(activeName!)
            : l10n.workspaceTitle,
        child: ActionChip(
          avatar: Icon(
            Icons.folder_special_rounded,
            size: 18,
            color: hasSelection ? colorScheme.primary : colorScheme.outline,
          ),
          label: Text(
            hasSelection ? activeName! : l10n.workspaceTitle,
            style: TextStyle(
              fontSize: 12,
              color: hasSelection
                  ? colorScheme.onSurface
                  : colorScheme.onSurfaceVariant,
            ),
            overflow: TextOverflow.ellipsis,
          ),
          onPressed: () => showWorkspacePicker(context),
          visualDensity: VisualDensity.compact,
          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
        ),
      ),
    );
  }
}
