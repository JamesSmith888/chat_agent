import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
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

  @override
  void dispose() {
    _inputController.dispose();
    _scrollController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  Future<void> _sendMessage() async {
    final chatState = ref.read(chatProvider);
    if (chatState.isSending) return;

    final text = _inputController.text.trim();
    if (text.isEmpty) return;

    final editingMessageId = _editingMessageId;
    _inputController.clear();

    if (_editingMessageId != null) {
      setState(() => _editingMessageId = null);
      await ref.read(chatProvider.notifier).editUserMessageAndResend(
            messageId: editingMessageId!,
            text: text,
          );
    } else {
      await ref.read(chatProvider.notifier).sendMessage(text);
    }

    _scrollToBottom();
  }

  void _startEditingMessage(ChatMessage message) {
    setState(() => _editingMessageId = message.id);
    _inputController
      ..text = message.content
      ..selection = TextSelection.collapsed(offset: message.content.length);
    _focusNode.requestFocus();
  }

  void _cancelEditingMessage() {
    setState(() => _editingMessageId = null);
    _inputController.clear();
  }

  Future<void> _copyToClipboard(String text) async {
    final l10n = AppLocalizations.of(context)!;
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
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
      case _AssistantMessageAction.copyMarkdown:
        await _copyToClipboard(message.content);
      case _AssistantMessageAction.regenerate:
        await ref.read(chatProvider.notifier).regenerateAssistantResponse(
              message.id,
            );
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

    ref.listen(chatProvider, (_, next) {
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
    });

    final isDisabled = !hasToken.isLoading &&
        !isLoggedIn &&
        chatState.isAnonymousLimitReached;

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
          });
        },
      ),
      body: Stack(
        children: [
          SafeArea(
            bottom: false, // ListView automatically adds bottom padding for SafeArea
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
                        ),
                ),
                _InputBar(
                  controller: _inputController,
                  focusNode: _focusNode,
                  isSending: chatState.isSending,
                  isDisabled: isDisabled,
                  onSend: _sendMessage,
                  onStop: () => ref.read(chatProvider.notifier).cancelGeneration(),
                  isEditing: _editingMessageId != null,
                  onCancelEdit: _cancelEditingMessage,
                  l10n: l10n,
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
                    padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
                    child: Row(
                      children: [
                        IconButton.filledTonal(
                          icon: const Icon(Icons.menu_rounded),
                          onPressed: () => _scaffoldKey.currentState?.openDrawer(),
                          tooltip: l10n.chatHistory,
                          style: IconButton.styleFrom(
                            backgroundColor: Theme.of(context).colorScheme.surface.withValues(alpha: 0.8),
                            elevation: 0,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _ModelSelectorBadge(
                            activeConfig: activeConfig.valueOrNull,
                            isLoggedIn: isLoggedIn,
                            l10n: l10n,
                          ),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (!isLoggedIn)
                              TextButton(
                                onPressed: () => context.push(AppConstants.loginPath),
                                style: TextButton.styleFrom(
                                  backgroundColor: Theme.of(context).colorScheme.surface.withValues(alpha: 0.8),
                                  visualDensity: VisualDensity.compact,
                                ),
                                child: Text(
                                  l10n.settingsLogin,
                                  style: TextStyle(
                                    color: Theme.of(context).colorScheme.primary,
                                  ),
                                ),
                              ),
                            const SizedBox(width: 4),
                            IconButton.filledTonal(
                              icon: const Icon(Icons.add_rounded),
                              onPressed: () {
                                _cancelEditingMessage();
                                ref.read(chatProvider.notifier).newConversation();
                              },
                              tooltip: l10n.chatNewConversation,
                              style: IconButton.styleFrom(
                                backgroundColor: Theme.of(context).colorScheme.surface.withValues(alpha: 0.8),
                                elevation: 0,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  // Anonymous quota banner (only when not logged in and has remaining)
                  if (!isLoggedIn && !chatState.isAnonymousLimitReached)
                    _AnonymousBanner(
                      remaining: chatState.anonymousRemaining,
                      l10n: l10n,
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
final _activeApiConfigProvider =
    FutureProvider.autoDispose<UserApiConfig?>((ref) async {
  final hasToken = await ref.watch(authHasTokenProvider.future);
  if (!hasToken) return null;
  return ref.watch(apiConfigRepositoryProvider).getActive();
});

// ---------------------------------------------------------------------------
// Anonymous quota banner
// ---------------------------------------------------------------------------

class _AnonymousBanner extends StatelessWidget {
  const _AnonymousBanner({required this.remaining, required this.l10n});

  final int remaining;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final theme = Theme.of(context);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: colorScheme.primaryContainer.withValues(alpha: 0.5),
        border: Border(
          bottom: BorderSide(color: colorScheme.outlineVariant, width: 0.5),
        ),
      ),
      child: Row(
        children: [
          Icon(Icons.info_outline_rounded, size: 14, color: colorScheme.primary),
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
            onPressed: () => context.push(AppConstants.registerPath),
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              textStyle: theme.textTheme.labelSmall,
            ),
            child: Text(l10n.chatAnonymousBannerRegister),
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
    required this.isLoggedIn,
    required this.l10n,
  });

  final UserApiConfig? activeConfig;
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

  @override
  void initState() {
    super.initState();
    final config = widget.activeConfig;
    if (widget.isLoggedIn && config != null) {
      _loadModels(config.provider, config.baseUrl);
    }
  }

  @override
  void didUpdateWidget(_ModelSelectorBadge old) {
    super.didUpdateWidget(old);
    final config = widget.activeConfig;
    final oldConfig = old.activeConfig;
    if (config != null &&
        (oldConfig == null ||
            oldConfig.provider != config.provider ||
            oldConfig.baseUrl != config.baseUrl)) {
      _models = [];
      _loadModels(config.provider, config.baseUrl);
    }
  }

  Future<void> _loadModels(String provider, String? baseUrl) async {
    try {
      final models = await ref
          .read(modelListRepositoryProvider)
          .listModels(provider: provider, baseUrl: baseUrl);
      if (mounted) setState(() => _models = models);
    } catch (_) {
      // silent fail — badge will render without dropdown
    }
  }

  Future<void> _changeModel(String modelId) async {
    final config = widget.activeConfig;
    final currentModel = _localModel ?? config?.model;
    if (config == null || modelId == currentModel || _isSaving) return;
    // Optimistically update the displayed model immediately so the badge
    // never disappears while the network request is in-flight.
    setState(() {
      _localModel = modelId;
      _isSaving = true;
    });
    try {
      // Use the notifier so it reloads the list after saving — this keeps
      // the API config settings page in sync (active indicator stays correct).
      final error = await ref.read(apiConfigNotifierProvider.notifier).save(
            provider: config.provider,
            model: modelId,
            baseUrl: config.baseUrl,
            displayName: config.displayName,
          );
      if (error != null && mounted) {
        setState(() => _localModel = null); // revert on failure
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
        setState(() => _localModel = null); // revert on failure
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
    if (!widget.isLoggedIn || widget.activeConfig == null) {
      return const SizedBox.shrink();
    }

    final config = widget.activeConfig!;
    final displayModel = _localModel ?? config.model;
    final colorScheme = Theme.of(context).colorScheme;
    final bg = colorScheme.secondaryContainer.withValues(alpha: 0.85);
    final fg = colorScheme.onSecondaryContainer;
    final providerLabel = _providerDisplayName(config.provider);
    final canSelect = _models.isNotEmpty && !_isSaving;

    final chip = Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.key_rounded, size: 12, color: fg),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              '$providerLabel · $displayModel',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(color: fg),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 2),
          if (_isSaving)
            SizedBox(
              width: 10,
              height: 10,
              child: CircularProgressIndicator(strokeWidth: 1.5, color: fg),
            )
          else if (canSelect)
            Icon(Icons.expand_more_rounded, size: 14, color: fg),
        ],
      ),
    );

    if (!canSelect) {
      return Align(alignment: Alignment.centerLeft, child: chip);
    }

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
            final isSelected = m.id == displayModel;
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

  String _providerDisplayName(String provider) => switch (provider) {
        'deepseek' => 'DeepSeek',
        'openai' => 'OpenAI',
        'anthropic' => 'Anthropic',
        _ => provider,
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
                            selectedTileColor:
                                colorScheme.primaryContainer.withValues(alpha: 0.4),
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
            if (!isLoggedIn) ...[
              const SizedBox(height: 32),
              _LoginPromptCard(l10n: l10n),
            ],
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

enum _AssistantMessageAction { copyPlainText, copyMarkdown, regenerate }

class _MessageList extends StatelessWidget {
  const _MessageList({
    required this.messages,
    required this.scrollController,
    required this.onUserAction,
    required this.onAssistantAction,
  });

  final List<ChatMessage> messages;
  final ScrollController scrollController;
  final Future<void> Function(ChatMessage, _UserMessageAction) onUserAction;
  final Future<void> Function(ChatMessage, _AssistantMessageAction)
      onAssistantAction;

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      controller: scrollController,
      padding: const EdgeInsets.fromLTRB(16, 60, 16, 12),
      itemCount: messages.length,
      itemBuilder: (context, index) {
        final message = messages[index];
        return _MessageBubble(
          message: message,
          onUserAction: onUserAction,
          onAssistantAction: onAssistantAction,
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
  });

  final ChatMessage message;
  final Future<void> Function(ChatMessage, _UserMessageAction) onUserAction;
  final Future<void> Function(ChatMessage, _AssistantMessageAction)
      onAssistantAction;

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
                if (message.toolCalls.isNotEmpty) ...[
                  ...message.toolCalls.map(
                    (tc) => Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: _ToolCallCard(toolCall: tc),
                    ),
                  ),
                  const SizedBox(height: 4),
                ],
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: message.isStreaming && message.content.isEmpty
                      ? _TypingIndicator(color: colorScheme.onSurfaceVariant)
                      : MarkdownBody(
                          data: message.content,
                          selectable: !message.isStreaming,
                          styleSheet:
                              MarkdownStyleSheet.fromTheme(theme).copyWith(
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
                              border: Border(
                                left: BorderSide(
                                  color: colorScheme.primary,
                                  width: 3,
                                ),
                              ),
                            ),
                            blockquotePadding: const EdgeInsets.only(
                                left: 12, top: 4, bottom: 4),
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
                            tableBorder: TableBorder.all(
                              color: colorScheme.outlineVariant,
                              width: 1,
                            ),
                          ),
                        ),
                ),
                const SizedBox(height: 4),
                _MessageActionButton(
                  isStreaming: message.isStreaming,
                  onAssistantSelected: (action) =>
                      onAssistantAction(message, action),
                ),
              ],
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
      itemBox.localToGlobal(itemBox.size.bottomRight(Offset.zero), ancestor: overlayBox),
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
            child: Text(message.content, style: textStyle),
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

class _MessageActionButton extends StatelessWidget {
  const _MessageActionButton({
    required this.isStreaming,
    required this.onAssistantSelected,
  });

  final bool isStreaming;
  final ValueChanged<_AssistantMessageAction> onAssistantSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;

    return PopupMenuButton<Object>(
      tooltip: l10n.chatMessageActions,
      color: colorScheme.surfaceContainerHigh,
      onSelected: (value) {
        if (value is _AssistantMessageAction) {
          onAssistantSelected(value);
        }
      },
      itemBuilder: (context) {
        return [
          PopupMenuItem<_AssistantMessageAction>(
            value: _AssistantMessageAction.copyPlainText,
            child: Text(l10n.chatMessageCopyPlainText),
          ),
          PopupMenuItem<_AssistantMessageAction>(
            value: _AssistantMessageAction.copyMarkdown,
            child: Text(l10n.chatMessageCopyMarkdown),
          ),
          if (!isStreaming)
            PopupMenuItem<_AssistantMessageAction>(
              value: _AssistantMessageAction.regenerate,
              child: Text(l10n.chatMessageRegenerate),
            ),
        ];
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
        child: Icon(
          Icons.more_horiz_rounded,
          size: 18,
          color: colorScheme.onSurfaceVariant,
        ),
      ),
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
        .map((c) => Tween<double>(begin: 0, end: 6).animate(
              CurvedAnimation(parent: c, curve: Curves.easeInOut),
            ))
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

class _InputBar extends StatelessWidget {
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

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: colorScheme.surface,
          border: Border(
            top: BorderSide(color: colorScheme.outlineVariant, width: 1),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isEditing)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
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
                        l10n.chatMessageEditing,
                        style: Theme.of(context).textTheme.labelMedium?.copyWith(
                              color: colorScheme.onPrimaryContainer,
                            ),
                      ),
                    ),
                    TextButton(
                      onPressed: onCancelEdit,
                      child: Text(l10n.chatMessageEditCancel),
                    ),
                  ],
                ),
              ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 120),
                    child: TextField(
                      controller: controller,
                      focusNode: focusNode,
                      maxLines: null,
                      keyboardType: TextInputType.multiline,
                      textInputAction: TextInputAction.newline,
                      enabled: !isDisabled,
                      decoration: InputDecoration(
                        hintText: l10n.chatInputHint,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide(color: colorScheme.outline),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide:
                              BorderSide(color: colorScheme.outlineVariant),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide(
                            color: colorScheme.primary,
                            width: 1.5,
                          ),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        filled: true,
                        fillColor: colorScheme.surfaceContainerLowest,
                        isDense: true,
                      ),
                      onSubmitted: isSending || isDisabled ? null : (_) => onSend(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                _SendButton(
                  isSending: isSending,
                  isDisabled: isDisabled,
                  onSend: onSend,
                  onStop: onStop,
                  colorScheme: colorScheme,
                ),
              ],
            ),
          ],
        ),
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
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerHighest,
          shape: BoxShape.circle,
        ),
        child: Icon(Icons.arrow_upward_rounded, color: colorScheme.outline),
      );
    }

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: isSending ? colorScheme.errorContainer : colorScheme.primary,
        shape: BoxShape.circle,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: isSending ? onStop : onSend,
          child: Center(
            child: isSending
                ? Icon(
                    Icons.stop_rounded,
                    color: colorScheme.onErrorContainer,
                    size: 24,
                  )
                : Icon(
                    Icons.arrow_upward_rounded,
                    color: colorScheme.onPrimary,
                    size: 20,
                  ),
          ),
        ),
      ),
    );
  }
}
