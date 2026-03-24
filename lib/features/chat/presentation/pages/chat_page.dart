import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mime/mime.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../auth/data/auth_repository.dart';
import '../../../apiconfig/data/apiconfig_repository.dart';
import '../../../apiconfig/data/model_list_repository.dart';
import '../../../apiconfig/domain/model_info.dart';
import '../../../apiconfig/domain/user_api_config.dart';
import '../../../apiconfig/presentation/apiconfig_notifier.dart';
import '../../data/conversation_repository.dart';
import '../../domain/chat_message.dart';
import '../chat_notifier.dart';
import '../widgets/clarification_form.dart';
import '../widgets/tool_auth_card.dart';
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

  /// ID of the assistant message whose plan bar the user has dismissed.
  /// Reset whenever the active conversation changes so the bar shows again
  /// for new conversations.
  String? _dismissedPlanMessageId;
  String? _lastSeenConversationId;

  @override
  void dispose() {
    _inputController.dispose();
    _scrollController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _addAttachments(List<ChatAttachment> attachments) {
    setState(() {
      for (final a in attachments) {
        if (_pendingAttachments.length >= 10) break;
        _pendingAttachments.add(a);
      }
    });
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

    _scrollToBottom();
  }

  Future<void> _showAttachmentPicker(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    await showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => _AttachmentPickerSheet(
        l10n: l10n,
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
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(l10n.chatMessageCopied),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
        ),
      );
  }

  Future<void> _handleUserMessageAction(
    ChatMessage message,
    _UserMessageAction action,
  ) async {
    switch (action) {
      case _UserMessageAction.copy:
        await _copyToClipboard(message.content);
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
        await _copyToClipboard(_markdownToPlainText(message.content), showSnackBar: false);
      case _AssistantMessageAction.copyMarkdown:
        await _copyToClipboard(message.content);
      case _AssistantMessageAction.regenerate:
        await ref
            .read(chatProvider.notifier)
            .regenerateAssistantResponse(message.id);
        _scrollToBottom();
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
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
    final isLoggedIn = hasToken.valueOrNull ?? false;
    final activeConfig = ref.watch(_activeApiConfigProvider);
    final allConfigs = ref.watch(_allApiConfigsProvider);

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
      if (next.messages.isNotEmpty) _scrollToBottom();
      if (next.error != null) {
        if (next.error == 'anonymous_limit_reached') {
          _showAnonymousLimitDialog(context);
          ref.read(chatProvider.notifier).clearError();
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(next.error!),
              backgroundColor: Theme.of(context).colorScheme.error,
              behavior: SnackBarBehavior.floating,
              duration: const Duration(seconds: 5),
              action: SnackBarAction(
                label: l10n.commonCancel,
                textColor: Theme.of(context).colorScheme.onError,
                onPressed: () {
                  ref.read(chatProvider.notifier).clearError();
                  ScaffoldMessenger.of(context).hideCurrentSnackBar();
                },
              ),
            ),
          );
        }
      }
      if (next.warning != null && next.warning != prev?.warning) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(next.warning!),
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 4),
          ),
        );
        ref.read(chatProvider.notifier).clearWarning();
      }
    });

    final isDisabled =
        !hasToken.isLoading && !isLoggedIn && chatState.isAnonymousLimitReached;
    final canResumePlan = ref.read(chatProvider.notifier).hasResumablePlan;

    // Block input while sending, resuming, or awaiting interrupt response
    final isInputBlocked = chatState.isInputBlocked || isDisabled;

    final canAttach =
        _editingMessageId == null &&
        (effectiveConfig != null
            ? (effectiveConfig.supportsVision)
            : chatState.officialModelSupportsVision);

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

    return Scaffold(
      key: _scaffoldKey,
      drawer: _HistoryDrawer(
        conversations: chatState.conversations,
        activeId: chatState.activeConversationId,
        l10n: l10n,
        onNewConversation: () {
          _cancelEditingMessage();
          ref.read(chatProvider.notifier).newConversation();
          _scaffoldKey.currentState?.closeDrawer();
        },
        onSelect: (conv) {
          _cancelEditingMessage();
          ref.read(chatProvider.notifier).loadConversation(conv);
          _scaffoldKey.currentState?.closeDrawer();
        },
        onDelete: (id) {
          if (id == chatState.activeConversationId) {
            _cancelEditingMessage();
          }
          ref.read(chatProvider.notifier).deleteConversation(id);
        },
        onSettingsTap: () {
          _scaffoldKey.currentState?.closeDrawer();
          context.push(AppConstants.settingsPath).then((_) {
            ref.invalidate(_activeApiConfigProvider);
            ref.invalidate(_allApiConfigsProvider);
          });
        },
      ),
      body: Stack(
        children: [
          SafeArea(
            bottom:
                false, // ListView automatically adds bottom padding for SafeArea
            child: Column(
              children: [
                Expanded(
                  child: chatState.messages.isEmpty
                      ? _WelcomeView(l10n: l10n, hasToken: hasToken)
                      : _MessageList(
                          messages: chatState.messages,
                          scrollController: _scrollController,
                          onUserAction: _handleUserMessageAction,
                          onAssistantAction: _handleAssistantMessageAction,
                          lastUsageTotalTokens: chatState.lastUsageTotalTokens,
                          pendingInterrupt: chatState.pendingInterrupt,
                          isResuming: chatState.isResuming,
                        ),
                ),
                // Sticky plan execution bar — floats just above the input.
                // Visible regardless of scroll position; persists until the
                // user taps × to dismiss it.
                AnimatedSize(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOut,
                  child: activePlanSteps != null
                      ? _StickyPlanBar(
                          l10n: l10n,
                          steps: activePlanSteps,
                          showResumeAction: canResumePlan,
                          onResume: () => ref.read(chatProvider.notifier).resumePendingPlan(),
                          onDismiss: () => setState(
                              () => _dismissedPlanMessageId = activePlanMessageId),
                        )
                      : const SizedBox.shrink(),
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
                  onPickAttachments: () => _showAttachmentPicker(context),
                  onRemoveAttachment: _removeAttachment,
                ),
              ],
            ),
          ),
          // Floating top buttons and banner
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
                        Expanded(
                          child: _ModelSelectorBadge(
                            activeConfig: effectiveConfig,
                            allConfigs: allConfigs.valueOrNull ?? const [],
                            isLoggedIn: isLoggedIn,
                            l10n: l10n,
                          ),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton.filledTonal(
                              icon: const Icon(Icons.add_rounded),
                              onPressed: () {
                                _cancelEditingMessage();
                                ref
                                    .read(chatProvider.notifier)
                                    .newConversation();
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
                      ],
                    ),
                  ),
                  // Anonymous quota banner (only when not logged in and has remaining)
                  if (!isLoggedIn && !chatState.isAnonymousLimitReached && !_bannerDismissed)
                    _AnonymousBanner(
                      remaining: chatState.anonymousRemaining,
                      l10n: l10n,
                      onDismiss: () => setState(() => _bannerDismissed = true),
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

// Re-export the global auth state provider under a local alias for readability.
final _hasTokenProvider = authHasTokenProvider;

/// Lightweight provider that fetches the user's active API config.
/// Returns null if not logged in or no active config is set.
final _activeApiConfigProvider = FutureProvider.autoDispose<UserApiConfig?>((
  ref,
) async {
  final hasToken = await ref.watch(authHasTokenProvider.future);
  if (!hasToken) return null;
  return ref.watch(apiConfigRepositoryProvider).getActive();
});

/// Loads ALL API configs for the current user.
/// Used by [_ModelSelectorBadge] to show the config-switcher when more than
/// one config exists.
final _allApiConfigsProvider = FutureProvider.autoDispose<List<UserApiConfig>>((
  ref,
) async {
  final hasToken = await ref.watch(authHasTokenProvider.future);
  if (!hasToken) return const [];
  return ref.watch(apiConfigRepositoryProvider).list();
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
// Model Selector Badge
// ---------------------------------------------------------------------------

class _ModelSelectorBadge extends ConsumerStatefulWidget {
  const _ModelSelectorBadge({
    required this.activeConfig,
    required this.allConfigs,
    required this.isLoggedIn,
    required this.l10n,
  });

  final UserApiConfig? activeConfig;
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
    if (!widget.isLoggedIn) return;
    if (_isOfficialMode) {
      _loadPlatformModels();
    } else {
      _loadModels(widget.activeConfig!.provider, widget.activeConfig!.baseUrl);
    }
  }

  @override
  void didUpdateWidget(_ModelSelectorBadge old) {
    super.didUpdateWidget(old);
    if (!widget.isLoggedIn) return;
    final config = widget.activeConfig;
    final oldConfig = old.activeConfig;
    // Switched between official and own-key mode
    if ((config == null) != (oldConfig == null)) {
      _models = [];
      _localModel = null;
      if (config == null) {
        _loadPlatformModels();
      } else {
        _loadModels(config.provider, config.baseUrl);
      }
      return;
    }
    // Own-key mode: provider or baseUrl changed
    if (config != null &&
        (oldConfig == null ||
            oldConfig.provider != config.provider ||
            oldConfig.baseUrl != config.baseUrl)) {
      _models = [];
      _localModel = null;
      _loadModels(config.provider, config.baseUrl);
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

  Future<void> _loadModels(String provider, String? baseUrl) async {
    try {
      final models = await ref
          .read(modelListRepositoryProvider)
          .listModels(provider: provider, baseUrl: baseUrl);
      if (mounted) setState(() => _models = models);
    } catch (_) {
      // silent fail
    }
  }

  Future<void> _changeModel(String modelId) async {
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
        orElse: () => ModelInfo(id: modelId, displayName: modelId),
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
            );
        if (error != null && mounted) {
          setState(() => _localModel = null);
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text(error),
                behavior: SnackBarBehavior.floating,
              ),
            );
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _localModel = null);
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(e.toString()),
              behavior: SnackBarBehavior.floating,
            ),
          );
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
    final canSelect = _models.isNotEmpty && !_isSaving;

    final String displayModel;
    if (_isOfficialMode) {
      displayModel =
          _localModel ??
          chatState.officialModel ??
          widget.l10n.chatApiConfigDefault;
    } else {
      displayModel = _localModel ?? widget.activeConfig!.model;
    }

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
          else if (canSelect || !_isOfficialMode)
            Icon(Icons.expand_more_rounded, size: 14, color: fg),
        ],
      ),
    );

    // Own-key mode: unified sheet for switching config and model.
    if (!_isOfficialMode) {
      return Align(
        alignment: Alignment.centerLeft,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => _showUnifiedSheet(context),
          child: chip,
        ),
      );
    }

    // Official/platform mode: lightweight popup to pick a model.
    if (!canSelect) {
      return Align(alignment: Alignment.centerLeft, child: chip);
    }

    final currentDisplayModel = _localModel ?? chatState.officialModel;

    return Align(
      alignment: Alignment.centerLeft,
      child: PopupMenuButton<String>(
        onSelected: _changeModel,
        tooltip: '',
        offset: const Offset(0, 36),
        constraints: const BoxConstraints(minWidth: 160, maxWidth: 280),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        itemBuilder: (ctx) {
          final theme = Theme.of(ctx);
          return _models.map((m) {
            final isSelected = m.id == currentDisplayModel;
            return PopupMenuItem<String>(
              value: m.id,
              height: 40,
              child: Row(
                children: [
                  SizedBox(
                    width: 20,
                    child: isSelected
                        ? Icon(
                            Icons.check_rounded,
                            size: 14,
                            color: colorScheme.primary,
                          )
                        : null,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      m.displayName,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: isSelected
                            ? FontWeight.w600
                            : FontWeight.w400,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            );
          }).toList();
        },
        child: chip,
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Unified config + model bottom sheet
  // ---------------------------------------------------------------------------

  /// Opens a single bottom sheet that lets the user switch API config (chips)
  /// and select a model (list) in one step.
  Future<void> _showUnifiedSheet(BuildContext context) async {
    final result = await showModalBottomSheet<
        ({String? configId, String? modelId, bool? supportsVision})>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => _ModelAndConfigSheet(
        configs: widget.allConfigs,
        selectedConfigId: widget.activeConfig?.id,
        selectedModel: _localModel ?? widget.activeConfig?.model,
        l10n: widget.l10n,
      ),
    );

    if (result == null || !mounted) return;

    final String? newConfigId = result.configId;
    final String? newModelId = result.modelId;
    final String? oldConfigId = widget.activeConfig?.id;
    final configChanged = newConfigId != null && newConfigId != oldConfigId;

    // Switch config first if the user picked a different key.
    if (configChanged) {
      setState(() {
        _models = [];
        _localModel = newModelId; // optimistic
      });
      await ref.read(chatProvider.notifier).selectConfig(newConfigId);
    }

    if (newModelId == null || !mounted) return;

    final currentModel =
        configChanged ? null : (_localModel ?? widget.activeConfig?.model);
    if (newModelId == currentModel) return;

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
          );
      if (error != null && mounted) {
        setState(() => _localModel = null);
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(error),
              behavior: SnackBarBehavior.floating,
            ),
          );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _localModel = null);
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(e.toString()),
              behavior: SnackBarBehavior.floating,
            ),
          );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  static Color _providerColor(String provider) => switch (provider) {
        'deepseek' => const Color(0xFF4A90E2),
        'openai' => const Color(0xFF10A37F),
        'anthropic' => const Color(0xFFD97706),
        'google' => const Color(0xFF4285F4),
        _ => const Color(0xFF6B7280),
      };
}

/// Unified bottom sheet for selecting API config and model.
///
/// Config chips allow switching keys inline; tapping a model closes the sheet
/// and returns the selection as a named record.
class _ModelAndConfigSheet extends ConsumerStatefulWidget {
  const _ModelAndConfigSheet({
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
  ConsumerState<_ModelAndConfigSheet> createState() =>
      _ModelAndConfigSheetState();
}

class _ModelAndConfigSheetState
    extends ConsumerState<_ModelAndConfigSheet> {
  late String? _configId;
  String? _model;
  List<ModelInfo> _models = [];
  bool _loadingModels = false;

  @override
  void initState() {
    super.initState();
    _configId = widget.selectedConfigId;
    _model = widget.selectedModel;
    _fetchModels();
  }

  UserApiConfig? get _selectedConfig =>
      widget.configs.where((c) => c.id == _configId).firstOrNull;

  Future<void> _fetchModels() async {
    if (!mounted) return;
    setState(() => _loadingModels = true);
    try {
      final config = _selectedConfig;
      final models = await ref.read(modelListRepositoryProvider).listModels(
            provider: config?.provider ?? 'platform',
            baseUrl: config?.baseUrl,
          );
      if (mounted) {
        setState(() {
          _models = models;
          _loadingModels = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loadingModels = false);
    }
  }

  void _onConfigTap(String configId) {
    if (configId == _configId) return;
    setState(() {
      _configId = configId;
      _models = [];
      _model = null;
    });
    _fetchModels();
  }

  void _onModelTap(ModelInfo m) {
    Navigator.of(context)
        .pop<({String? configId, String? modelId, bool? supportsVision})>((
      configId: _configId,
      modelId: m.id,
      supportsVision: m.supportsVision,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final hasMultiple = widget.configs.length > 1;

    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Drag handle
          Center(
            child: Container(
              width: 36,
              height: 4,
              margin: const EdgeInsets.only(top: 10, bottom: 8),
              decoration: BoxDecoration(
                color: colorScheme.onSurfaceVariant.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),

          // Config chips — shown when the user has multiple API keys
          if (hasMultiple) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
              child: Text(
                widget.l10n.apiconfigSwitchKey,
                style: theme.textTheme.labelSmall
                    ?.copyWith(color: colorScheme.onSurfaceVariant),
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
                      fontWeight:
                          active ? FontWeight.w600 : FontWeight.w400,
                      fontSize: 12,
                    ),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 4, vertical: 0),
                  );
                },
              ),
            ),
            const SizedBox(height: 8),
            Divider(height: 1, color: colorScheme.outlineVariant),
            const SizedBox(height: 4),
          ],

          // Model section header
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 4),
            child: Text(
              widget.l10n.apiconfigSelectModel,
              style: theme.textTheme.labelSmall
                  ?.copyWith(color: colorScheme.onSurfaceVariant),
            ),
          ),

          // Model list
          if (_loadingModels)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
            )
          else if (_models.isEmpty)
            Padding(
              padding:
                  const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
              child: Center(
                child: Text(
                  '暂无可用模型',
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: colorScheme.onSurfaceVariant),
                ),
              ),
            )
          else
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: _models.length,
                itemBuilder: (_, i) {
                  final m = _models[i];
                  final isSelected = m.id == _model;
                  return ListTile(
                    dense: true,
                    minLeadingWidth: 24,
                    leading: SizedBox(
                      width: 20,
                      child: isSelected
                          ? Icon(Icons.check_rounded,
                              size: 16, color: colorScheme.primary)
                          : null,
                    ),
                    title: Text(
                      m.displayName,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight:
                            isSelected ? FontWeight.w600 : FontWeight.w400,
                      ),
                    ),
                    onTap: () => _onModelTap(m),
                  );
                },
              ),
            ),

          const SizedBox(height: 8),
        ],
      ),
    );
  }

  static Color _providerColor(String provider) => switch (provider) {
        'deepseek' => const Color(0xFF4A90E2),
        'openai' => const Color(0xFF10A37F),
        'anthropic' => const Color(0xFFD97706),
        'google' => const Color(0xFF4285F4),
        _ => const Color(0xFF6B7280),
      };

  static String _providerName(String provider) => switch (provider) {
        'deepseek' => 'DeepSeek',
        'openai' => 'OpenAI',
        'anthropic' => 'Anthropic',
        'google' => 'Google',
        _ => 'Custom',
      };
}

// ---------------------------------------------------------------------------
// History Drawer
// ---------------------------------------------------------------------------

class _HistoryDrawer extends StatelessWidget {
  const _HistoryDrawer({
    required this.conversations,
    required this.activeId,
    required this.l10n,
    required this.onNewConversation,
    required this.onSelect,
    required this.onDelete,
    required this.onSettingsTap,
  });

  final List<Conversation> conversations;
  final String? activeId;
  final AppLocalizations l10n;
  final VoidCallback onNewConversation;
  final ValueChanged<Conversation> onSelect;
  final ValueChanged<String> onDelete;
  final VoidCallback onSettingsTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final theme = Theme.of(context);

    return Drawer(
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.chatHistory,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.settings_outlined),
                    tooltip: l10n.settingsTitle,
                    onPressed: onSettingsTap,
                  ),
                  const SizedBox(width: 8),
                  IconButton.filledTonal(
                    icon: const Icon(Icons.add_rounded),
                    tooltip: l10n.chatNewConversation,
                    onPressed: onNewConversation,
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: conversations.isEmpty
                  ? Center(
                      child: Text(
                        l10n.chatHistoryEmpty,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      itemCount: conversations.length,
                      itemBuilder: (ctx, index) {
                        final conv = conversations[index];
                        final isActive = conv.id == activeId;
                        return Dismissible(
                          key: ValueKey(conv.id),
                          direction: DismissDirection.endToStart,
                          background: Container(
                            alignment: Alignment.centerRight,
                            padding: const EdgeInsets.only(right: 16),
                            color: colorScheme.errorContainer,
                            child: Icon(
                              Icons.delete_outline_rounded,
                              color: colorScheme.onErrorContainer,
                            ),
                          ),
                          confirmDismiss: (_) => _confirmDelete(context),
                          onDismissed: (_) => onDelete(conv.id),
                          child: ListTile(
                            selected: isActive,
                            selectedTileColor: colorScheme.primaryContainer
                                .withValues(alpha: 0.4),
                            leading: Icon(
                              Icons.chat_bubble_outline_rounded,
                              size: 18,
                              color: isActive
                                  ? colorScheme.primary
                                  : colorScheme.onSurfaceVariant,
                            ),
                            title: Text(
                              conv.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: isActive
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                              ),
                            ),
                            subtitle: Text(
                              _formatDate(conv.updatedAt),
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                            onTap: () => onSelect(conv),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Future<bool?> _confirmDelete(BuildContext context) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        content: Text(l10n.chatDeleteConversationConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.commonCancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              l10n.chatDeleteConversation,
              style: TextStyle(color: Theme.of(ctx).colorScheme.error),
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inMinutes < 1) return '刚刚';
    if (diff.inHours < 1) return '${diff.inMinutes} 分钟前';
    if (diff.inDays < 1) return '${diff.inHours} 小时前';
    if (diff.inDays < 7) return '${diff.inDays} 天前';
    return '${dt.month}/${dt.day}';
  }
}

// Removed AppBar

// ---------------------------------------------------------------------------
// Welcome screen (empty state)
// ---------------------------------------------------------------------------

class _WelcomeView extends StatelessWidget {
  const _WelcomeView({required this.l10n, required this.hasToken});

  final AppLocalizations l10n;
  final AsyncValue<bool> hasToken;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isLoggedIn = hasToken.valueOrNull ?? false;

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

enum _AssistantMessageAction { copyPlainText, copyPlainTextQuiet, copyMarkdown, regenerate }

class _MessageList extends StatelessWidget {
  const _MessageList({
    required this.messages,
    required this.scrollController,
    required this.onUserAction,
    required this.onAssistantAction,
    this.lastUsageTotalTokens,
    this.pendingInterrupt,
    this.isResuming = false,
  });

  final List<ChatMessage> messages;
  final ScrollController scrollController;
  final Future<void> Function(ChatMessage, _UserMessageAction) onUserAction;
  final Future<void> Function(ChatMessage, _AssistantMessageAction)
  onAssistantAction;
  final int? lastUsageTotalTokens;
  final InterruptData? pendingInterrupt;
  final bool isResuming;

  @override
  Widget build(BuildContext context) {
    // Extra items: messages + optional interrupt card + optional resuming indicator
    final interruptCard = pendingInterrupt;
    final extraCount = (interruptCard != null ? 1 : 0) + (isResuming ? 1 : 0);
    final totalCount = messages.length + extraCount;

    return ListView.builder(
      controller: scrollController,
      padding: const EdgeInsets.fromLTRB(16, 60, 16, 12),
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
          if (usage == null && isLastAssistant && lastUsageTotalTokens != null) {
            usage = UsageInfo(
              totalTokens: lastUsageTotalTokens!,
              requestTokens: 0,
              responseTokens: 0,
            );
          }

          // Collect each assistant turn's usage up to and including this message
          // so the detail popup can display a conversation cumulative section.
          final displayUsage =
              message.isAssistant && !message.isStreaming ? usage : null;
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
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({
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
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isUser = message.isUser;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: RepaintBoundary(
        child: isUser
            ? Align(
                alignment: Alignment.centerRight,
                child: _UserMessageSurface(
                  message: message,
                  colorScheme: colorScheme,
                  textStyle: theme.textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onPrimary,
                    height: 1.5,
                  ),
                  onSelected: (action) => onUserAction(message, action),
                ),
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Inline plan panel shown only for completed messages.
                  // While streaming, the sticky bar above the input provides
                  // visibility; we show the inline panel once streaming ends
                  // so the user can scroll back and review the full plan.
                  if (message.planSteps.isNotEmpty && !message.isStreaming)
                    _PlanProgressPanel(
                      steps: message.planSteps,
                      isStreaming: false,
                    ),
                  ..._buildInterleavedContent(
                    context,
                    message,
                    theme,
                    colorScheme,
                  ),
                  if (message.citations.isNotEmpty)
                    _CitationsPanel(citations: message.citations),
                  if (message.activatedSkills.isNotEmpty)
                    _ActivatedSkillsRow(skills: message.activatedSkills),
                  const SizedBox(height: 4),
                  _MessageActionButton(
                    isStreaming: message.isStreaming,
                    onAssistantSelected: (action) =>
                        onAssistantAction(message, action),
                    usage: usage,
                    conversationUsages: conversationUsages,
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
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: _TypingIndicator(color: colorScheme.onSurfaceVariant),
      ),
    ];
  }

  // No tool calls → render a single markdown block (fast path).
  if (message.toolCalls.isEmpty) {
    return [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: _buildMarkdown(
          message.content,
          message.isStreaming,
          theme,
          colorScheme,
        ),
      ),
    ];
  }

  // Sort tool calls by textOffset to respect execution order.
  final sortedCalls = [...message.toolCalls]
    ..sort((a, b) => a.textOffset.compareTo(b.textOffset));

  final widgets = <Widget>[];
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
            child: _buildMarkdown(segment, false, theme, colorScheme),
          ),
        );
      }
      cursor = offset;
    }
    // Tool call card.
    widgets.add(
      Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: _ToolCallCard(toolCall: tc),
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
          child: _buildMarkdown(
            remaining,
            message.isStreaming,
            theme,
            colorScheme,
          ),
        ),
      );
    }
  }

  return widgets;
}

Widget _buildMarkdown(
  String data,
  bool isStreaming,
  ThemeData theme,
  ColorScheme colorScheme,
) {
  return MarkdownBody(
    data: data,
    selectable: !isStreaming,
    onTapLink: (text, href, title) async {
      if (href == null || href.isEmpty) return;
      // Uri.tryParse handles Unicode (Chinese characters) natively in Dart.
      // Do NOT use Uri.encodeFull here — the markdown parser already
      // percent-encodes non-ASCII chars, so a second pass would double-encode
      // (e.g. %E9... → %25E9...) causing Amap to display raw percent sequences.
      final uri = Uri.tryParse(href);
      if (uri == null) return;
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    },
    styleSheet: MarkdownStyleSheet.fromTheme(theme).copyWith(
      p: theme.textTheme.bodyMedium?.copyWith(
        color: colorScheme.onSurface,
        height: 1.5,
      ),
      code: theme.textTheme.bodySmall?.copyWith(
        fontFamily: 'monospace',
        color: colorScheme.primary,
        backgroundColor: Colors.transparent,
      ),
      codeblockDecoration: BoxDecoration(
        color: colorScheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(8),
      ),
      codeblockPadding: const EdgeInsets.all(12),
      blockquoteDecoration: BoxDecoration(
        border: Border(left: BorderSide(color: colorScheme.primary, width: 3)),
      ),
      blockquotePadding: const EdgeInsets.only(left: 12, top: 4, bottom: 4),
      h1: theme.textTheme.titleLarge?.copyWith(
        color: colorScheme.onSurface,
        fontWeight: FontWeight.w700,
      ),
      h2: theme.textTheme.titleMedium?.copyWith(
        color: colorScheme.onSurface,
        fontWeight: FontWeight.w600,
      ),
      h3: theme.textTheme.titleSmall?.copyWith(
        color: colorScheme.onSurface,
        fontWeight: FontWeight.w600,
      ),
      listBullet: theme.textTheme.bodyMedium?.copyWith(
        color: colorScheme.onSurface,
      ),
      tableBody: theme.textTheme.bodySmall?.copyWith(
        color: colorScheme.onSurface,
      ),
      tableHead: theme.textTheme.bodySmall?.copyWith(
        color: colorScheme.onSurface,
        fontWeight: FontWeight.w600,
      ),
      tableBorder: TableBorder.all(color: colorScheme.outlineVariant, width: 1),
    ),
  );
}

// ---------------------------------------------------------------------------
// Sticky plan execution bar
//
// Floats just above the chat input while the agent is executing a multi-step
// plan.  Unlike the inline _PlanProgressPanel (which is embedded at the top
// of the message and scrolls away), this widget stays fixed at the bottom of
// the screen so the user always sees real-time step progress.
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
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final doneCount =
        widget.steps.where((s) => s.status == PlanStepStatus.done).length;
    final total = widget.steps.length;
    final hasRunning = widget.steps.any((s) => s.status == PlanStepStatus.running);
    final hasInterrupted = widget.steps.any((s) => s.status == PlanStepStatus.interrupted);
    final isCompleted = total > 0 && doneCount == total;

    // Find the currently running step name for the collapsed summary line.
    PlanStep? runningStep;
    for (final s in widget.steps) {
      if (s.status == PlanStepStatus.running) {
        runningStep = s;
        break;
      }
    }

    return Material(
      color: cs.surfaceContainerLow,
      elevation: 0,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Subtle top divider
          Divider(height: 1, thickness: 0.5, color: cs.outlineVariant.withValues(alpha: 0.5)),
          // Header row — always visible, tap to expand/collapse
          InkWell(
            onTap: () => setState(() => _expanded = !_expanded),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              child: Row(
                children: [
                  SizedBox.square(
                    dimension: 16,
                    child: Center(
                      child: switch ((hasRunning, hasInterrupted, isCompleted)) {
                        (true, _, _) => CircularProgressIndicator(
                            strokeWidth: 1.8,
                            backgroundColor: cs.outlineVariant.withValues(alpha: 0.4),
                            valueColor: AlwaysStoppedAnimation<Color>(cs.primary),
                          ),
                        (false, true, _) => Icon(
                            Icons.pause_circle_rounded,
                            size: 16,
                            color: cs.tertiary,
                          ),
                        (false, false, true) => const Icon(
                            Icons.check_circle_rounded,
                            size: 16,
                            color: Color(0xFF2E7D32),
                          ),
                        _ => CircularProgressIndicator(
                            strokeWidth: 1.8,
                            value: total > 0 ? doneCount / total : 0,
                            backgroundColor: cs.outlineVariant.withValues(alpha: 0.4),
                            valueColor: AlwaysStoppedAnimation<Color>(cs.primary),
                          ),
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '执行计划',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: cs.onSurface,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                    decoration: BoxDecoration(
                      color: cs.primaryContainer,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '$doneCount/$total',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: cs.onPrimaryContainer,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (widget.showResumeAction) ...[
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: widget.onResume,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: cs.tertiaryContainer,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          widget.l10n.chatResumePlan,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: cs.onTertiaryContainer,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(width: 8),
                  // Current step name (italic, single line, fills remaining space)
                  if (runningStep != null)
                    Expanded(
                      child: Text(
                        runningStep.title,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: cs.onSurfaceVariant,
                          fontStyle: FontStyle.italic,
                        ),
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                      ),
                    )
                  else if (hasInterrupted)
                    Expanded(
                      child: Text(
                        '任务已中断，可继续执行',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: cs.onSurfaceVariant,
                          fontStyle: FontStyle.italic,
                        ),
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                      ),
                    )
                  else if (isCompleted)
                    Expanded(
                      child: Text(
                        '任务已完成',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: cs.onSurfaceVariant,
                          fontStyle: FontStyle.italic,
                        ),
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                      ),
                    )
                  else if (!widget.showResumeAction)
                    const Spacer(),
                  // Expand / collapse chevron
                  Icon(
                    _expanded ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded,
                    size: 18,
                    color: cs.onSurfaceVariant,
                  ),
                  const SizedBox(width: 2),
                  // Dismiss × button — user closes the bar when done reviewing
                  GestureDetector(
                    onTap: widget.onDismiss,
                    child: Padding(
                      padding: const EdgeInsets.only(left: 4),
                      child: Icon(
                        Icons.close_rounded,
                        size: 16,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Expanded step list with smooth height animation
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOut,
            child: _expanded
                ? Padding(
                    padding: const EdgeInsets.only(left: 14, right: 14, bottom: 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: widget.steps.asMap().entries.map((e) {
                        return _PlanStepRow(
                          step: e.value,
                          index: e.key,
                          isLast: e.key == widget.steps.length - 1,
                          theme: theme,
                          colorScheme: cs,
                        );
                      }).toList(),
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
class _PlanProgressPanel extends StatelessWidget {
  const _PlanProgressPanel({
    required this.steps,
    required this.isStreaming,
  });

  final List<PlanStep> steps;
  final bool isStreaming;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final doneCount = steps.where((s) => s.status == PlanStepStatus.done).length;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8, left: 2, right: 2),
      child: Container(
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: colorScheme.outlineVariant.withOpacity(0.5),
            width: 0.5,
          ),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header row: icon + label + progress counter
            Row(
              children: [
                Icon(
                  Icons.account_tree_rounded,
                  size: 11,
                  color: colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 4),
                Text(
                  '执行计划',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.4,
                  ),
                ),
                const Spacer(),
                Text(
                  '$doneCount / ${steps.length}',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            // Step rows
            ...steps.asMap().entries.map((entry) => _PlanStepRow(
                  step: entry.value,
                  index: entry.key,
                  isLast: entry.key == steps.length - 1,
                  theme: theme,
                  colorScheme: colorScheme,
                )),
          ],
        ),
      ),
    );
  }
}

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
    // Green for done steps — clearly signals success regardless of theme.
    const doneColor = Color(0xFF2E7D32); // Material green-800

    final color = switch (step.status) {
      PlanStepStatus.done    => doneColor,
      PlanStepStatus.running => colorScheme.tertiary,
      PlanStepStatus.failed  => colorScheme.error,
      PlanStepStatus.interrupted => colorScheme.tertiary,
      PlanStepStatus.pending => colorScheme.outlineVariant,
    };

    final textColor = switch (step.status) {
      PlanStepStatus.done    => colorScheme.onSurface.withValues(alpha: 0.75),
      PlanStepStatus.running => colorScheme.onSurface,
      PlanStepStatus.failed  => colorScheme.error,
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
              '${index + 1}. ${step.title}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: textColor,
                fontWeight: step.status == PlanStepStatus.running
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
class _ActivatedSkillsRow extends StatelessWidget {
  const _ActivatedSkillsRow({required this.skills});

  final List<String> skills;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(top: 6, left: 4),
      child: Wrap(
        spacing: 4,
        runSpacing: 4,
        children: skills.map((name) {
          return Chip(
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
          );
        }).toList(),
      ),
    );
  }
}

/// Collapsible "参考来源" panel displayed below an assistant message that
/// performed a web search.  Each citation opens in an in-app browser.
class _CitationsPanel extends StatelessWidget {
  const _CitationsPanel({required this.citations});

  final List<CitationItem> citations;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.only(top: 4, left: 4, right: 4),
      child: Theme(
        data: theme.copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 8),
          childrenPadding: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
            side: BorderSide(color: colorScheme.outlineVariant.withOpacity(0.5)),
          ),
          collapsedShape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
            side: BorderSide(color: colorScheme.outlineVariant.withOpacity(0.5)),
          ),
          leading: Icon(
            Icons.language_rounded,
            size: 16,
            color: colorScheme.primary,
          ),
          title: Text(
            '参考来源 (${citations.length})',
            style: theme.textTheme.labelSmall?.copyWith(
              color: colorScheme.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
          initiallyExpanded: false,
          children: citations.asMap().entries.map((entry) {
            final index = entry.key;
            final src = entry.value;
            return Column(
              children: [
                if (index > 0)
                  Divider(
                    height: 1,
                    indent: 12,
                    endIndent: 12,
                    color: colorScheme.outlineVariant.withOpacity(0.5),
                  ),
                InkWell(
                  borderRadius: BorderRadius.circular(4),
                  onTap: () async {
                    final uri = Uri.tryParse(src.url);
                    if (uri != null) {
                      await launchUrl(uri, mode: LaunchMode.inAppBrowserView);
                    }
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(top: 2, right: 8),
                          child: Text(
                            '${index + 1}',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: colorScheme.outline,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                src.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodySmall?.copyWith(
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
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 2),
                              Text(
                                src.url,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: colorScheme.outline,
                                  fontSize: 10,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.open_in_new_rounded,
                          size: 12,
                          color: colorScheme.outline,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          }).toList(),
        ),
      ),
    );
  }
}

class _UserMessageSurface extends StatelessWidget {
  const _UserMessageSurface({
    required this.message,
    required this.colorScheme,
    required this.textStyle,
    required this.onSelected,
  });

  final ChatMessage message;
  final ColorScheme colorScheme;
  final TextStyle? textStyle;
  final Future<void> Function(_UserMessageAction) onSelected;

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
      await onSelected(selected);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxWidth: MediaQuery.of(context).size.width * 0.75,
      ),
      child: Material(
        color: colorScheme.primary,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => _showMenu(context),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (message.attachments.isNotEmpty) ...[
                  _AttachmentBubbleGrid(attachments: message.attachments),
                  if (message.content.isNotEmpty) const SizedBox(height: 8),
                ],
                if (message.content.isNotEmpty)
                  Text(message.content, style: textStyle),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Tool call card (collapsible)
// ---------------------------------------------------------------------------

class _ToolCallCard extends StatefulWidget {
  const _ToolCallCard({required this.toolCall});

  final ToolCallItem toolCall;

  @override
  State<_ToolCallCard> createState() => _ToolCallCardState();
}

class _MessageActionButton extends StatefulWidget {
  const _MessageActionButton({
    required this.isStreaming,
    required this.onAssistantSelected,
    this.usage,
    this.conversationUsages,
  });

  final bool isStreaming;
  final ValueChanged<_AssistantMessageAction> onAssistantSelected;
  final UsageInfo? usage;
  final List<UsageInfo>? conversationUsages;

  @override
  State<_MessageActionButton> createState() => _MessageActionButtonState();
}

class _MessageActionButtonState extends State<_MessageActionButton> {
  bool _copied = false;

  Future<void> _quickCopy() async {
    widget.onAssistantSelected(_AssistantMessageAction.copyPlainTextQuiet);
    setState(() => _copied = true);
    await Future<void>.delayed(const Duration(seconds: 2));
    if (mounted) setState(() => _copied = false);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final iconColor = colorScheme.onSurfaceVariant;

    if (widget.isStreaming) return const SizedBox.shrink();

    return Row(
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
              onPressed: () =>
                  widget.onAssistantSelected(_AssistantMessageAction.regenerate),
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
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                child: Icon(Icons.more_horiz_rounded, size: 15, color: iconColor),
              ),
            ),
          ],
        ),
        const Spacer(),
        // Token usage badge — right side
        if (widget.usage != null)
          _TokenUsageBadge(
            usage: widget.usage!,
            conversationUsages: widget.conversationUsages,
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
      return m == m.roundToDouble() ? '${m.round()}M' : '${m.toStringAsFixed(1)}M';
    }
    if (n >= 1000) {
      final k = n / 1000;
      return k == k.roundToDouble() ? '${k.round()}k' : '${k.toStringAsFixed(1)}k';
    }
    return '$n';
  }

  Color _ringColor(double ratio, ColorScheme cs) {
    if (ratio >= 0.90) return cs.error;
    if (ratio >= 0.75) return const Color(0xFFE65100);
    if (ratio >= 0.50) return const Color(0xFFF9A825);
    return const Color(0xFF2E7D32);
  }

  void _showDetail(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final theme = Theme.of(context);
    final cw = usage.contextWindow;
    final ratio = (cw != null && cw > 0)
        ? (usage.requestTokens / cw).clamp(0.0, 1.0)
        : null;
    final ringColor =
        ratio != null ? _ringColor(ratio, colorScheme) : colorScheme.primary;

    // Cumulative aggregation — only shown when there are 2+ assistant turns.
    final cUsages = conversationUsages;
    final bool showCumulative = cUsages != null && cUsages.length > 1;
    final int cTotalInput = showCumulative
        ? cUsages!.fold<int>(0, (s, u) => s + u.requestTokens)
        : 0;
    final int cTotalOutput = showCumulative
        ? cUsages!.fold<int>(0, (s, u) => s + u.responseTokens)
        : 0;
    final int cTotalAll = showCumulative
        ? cUsages!.fold<int>(0, (s, u) => s + u.totalTokens)
        : 0;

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
            Icon(Icons.generating_tokens_outlined,
                size: 18, color: colorScheme.primary),
            const SizedBox(width: 8),
            Text(
              l10n.chatTokenUsageDetail,
              style: theme.textTheme.titleSmall
                  ?.copyWith(fontWeight: FontWeight.w600),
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
                              _fmt(usage.requestTokens), _fmt(cw))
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
                            (ratio * 100).toStringAsFixed(1)),
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: ringColor,
                          fontWeight: FontWeight.w600,
                        ),
                      )
                    else
                      Text(
                        l10n.chatContextWindowUnknown,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colorScheme.onSurfaceVariant
                              .withValues(alpha: 0.6),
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
                      color: colorScheme.onSurfaceVariant
                          .withValues(alpha: 0.65),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              _TokenDetailRow(
                label: l10n.chatTokenInput,
                value: _fmt(cTotalInput),
                rawValue: cTotalInput,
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
                  backgroundColor:
                      colorScheme.surfaceContainerHighest,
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

class _ToolCallCardState extends State<_ToolCallCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final tc = widget.toolCall;
    final isDone = tc.hasResult;

    return SizedBox(
      width: double.infinity,

      child: Material(
        color: colorScheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: () => setState(() => _expanded = !_expanded),
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    // Status indicator
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 300),
                      child: isDone
                          ? Icon(
                              Icons.check_circle_outline_rounded,
                              size: 15,
                              color: colorScheme.primary,
                              key: const ValueKey('done'),
                            )
                          : SizedBox(
                              width: 13,
                              height: 13,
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
                        l10n.chatToolCallLabel(tc.toolName),
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w500,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Icon(
                      _expanded
                          ? Icons.keyboard_arrow_up_rounded
                          : Icons.keyboard_arrow_down_rounded,
                      size: 16,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ],
                ),
                if (_expanded) ...[
                  const SizedBox(height: 8),
                  _ToolSection(
                    label: l10n.chatToolCallArgs,
                    content: tc.args,
                    colorScheme: colorScheme,
                    theme: theme,
                  ),
                  if (isDone) ...[
                    const SizedBox(height: 6),
                    _ToolSection(
                      label: l10n.chatToolCallResult,
                      content: tc.result!,
                      colorScheme: colorScheme,
                      theme: theme,
                    ),
                  ] else ...[
                    const SizedBox(height: 6),
                    Text(
                      l10n.chatToolCallRunning,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ],
                ],
              ],
            ),
          ),
        ),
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
            color: colorScheme.primary,
            fontWeight: FontWeight.w600,
            fontSize: 10,
          ),
        ),
        const SizedBox(height: 2),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            content,
            style: theme.textTheme.bodySmall?.copyWith(
              fontFamily: 'monospace',
              color: colorScheme.onSurface,
              fontSize: 11,
            ),
          ),
        ),
      ],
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
    required this.pendingAttachments,
    required this.onPickAttachments,
    required this.onRemoveAttachment,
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
  final List<ChatAttachment> pendingAttachments;
  final VoidCallback onPickAttachments;
  final ValueChanged<ChatAttachment> onRemoveAttachment;

  @override
  State<_InputBar> createState() => _InputBarState();
}

class _InputBarState extends State<_InputBar> {
  final _textScrollCtrl = ScrollController();
  bool _showTopFade = false;
  bool _showBottomFade = false;

  @override
  void initState() {
    super.initState();
    _textScrollCtrl.addListener(_onTextScroll);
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

  @override
  void dispose() {
    _textScrollCtrl.removeListener(_onTextScroll);
    _textScrollCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return SafeArea(
      top: false,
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
                  color: colorScheme.primaryContainer.withValues(alpha: 0.6),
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
                            ?.copyWith(color: colorScheme.onPrimaryContainer),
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
                  // TextField natively takes the full width and handles scrolling
                  ShaderMask(
                    shaderCallback: (bounds) => LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        _showTopFade
                            ? Colors.transparent
                            : Colors.black,
                        Colors.black,
                        Colors.black,
                        _showBottomFade
                            ? Colors.transparent
                            : Colors.black,
                      ],
                      stops: const [0.0, 0.12, 0.88, 1.0],
                    ).createShader(bounds),
                    blendMode: BlendMode.dstIn,
                    child: ConstrainedBox(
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
                          hintText: widget.l10n.chatInputHint,
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          contentPadding: EdgeInsets.only(
                            left: widget.canAttach ? 48 : 16,
                            right: 48,
                            top: 12,
                            bottom: 12,
                          ),
                          isDense: true,
                        ),
                        onSubmitted: widget.isSending || widget.isDisabled
                            ? null
                            : (_) => widget.onSend(),
                      ),
                    ),
                  ),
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
                    child: _SendButton(
                      isSending: widget.isSending,
                      isDisabled: widget.isDisabled,
                      onSend: widget.onSend,
                      onStop: widget.onStop,
                      colorScheme: colorScheme,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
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

    if (attachment.type == AttachmentType.image &&
        attachment.filePath.isNotEmpty) {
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
  const _AttachmentPickerSheet({required this.l10n, required this.onPicked});

  final AppLocalizations l10n;
  final ValueChanged<List<ChatAttachment>> onPicked;

  static const int _maxFileSizeBytes = 20 * 1024 * 1024; // 20 MB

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
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l10n.attachmentSizeExceeded)));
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
      allowedExtensions: [
        'pdf',
        'doc',
        'docx',
        'txt',
        'md',
        'csv',
        'xls',
        'xlsx',
      ],
      withData: true,
      allowMultiple: true,
    );
    if (result == null) return;
    final files = result.files
        .where((f) => f.bytes != null && f.bytes!.length <= _maxFileSizeBytes)
        .toList();
    if (result.files.length != files.length && context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.attachmentSizeExceeded)));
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
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l10n.attachmentSizeExceeded)));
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
