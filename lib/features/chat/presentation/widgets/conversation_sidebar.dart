import 'package:flutter/material.dart';

import '../../../../core/responsive/breakpoints.dart';
import '../../../../core/theme/app_animation.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../l10n/app_localizations.dart';
import '../../data/conversation_repository.dart';

class ConversationSidebar extends StatelessWidget {
  const ConversationSidebar({
    super.key,
    required this.conversations,
    required this.activeId,
    required this.unreadCount,
    required this.l10n,
    required this.onNewConversation,
    required this.onSelect,
    required this.onDelete,
    required this.onInboxTap,
    required this.onSettingsTap,
    this.isPanel = false,
    this.activityBadge,
  });

  final List<Conversation> conversations;
  final String? activeId;
  final int unreadCount;
  final AppLocalizations l10n;
  final VoidCallback onNewConversation;
  final ValueChanged<Conversation> onSelect;
  final ValueChanged<String> onDelete;
  final VoidCallback onInboxTap;
  final VoidCallback onSettingsTap;

  /// When true, renders as the permanent desktop side panel.
  final bool isPanel;

  /// Optional status affordance supplied by the chat page, where the worker
  /// activity panel remains private to avoid coupling this widget to tooling.
  final Widget? activityBadge;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    final content = SafeArea(
      right: false,
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _ConversationSidebarHeader(
            unreadCount: unreadCount,
            l10n: l10n,
            onNewConversation: onNewConversation,
            onInboxTap: onInboxTap,
            onSettingsTap: onSettingsTap,
            activityBadge: activityBadge,
          ),
          Expanded(
            child: conversations.isEmpty
                ? _ConversationSidebarEmptyState(
                    l10n: l10n,
                    onNewConversation: onNewConversation,
                  )
                : Scrollbar(
                    child: ListView.builder(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.sm,
                        AppSpacing.sm,
                        AppSpacing.sm,
                        AppSpacing.lg,
                      ),
                      itemCount: conversations.length,
                      itemBuilder: (context, index) {
                        final conversation = conversations[index];
                        final isActive = conversation.id == activeId;
                        return _DismissibleConversationTile(
                          conversation: conversation,
                          isActive: isActive,
                          l10n: l10n,
                          onSelect: () => onSelect(conversation),
                          onDelete: () => onDelete(conversation.id),
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
    );

    if (isPanel) {
      return DecoratedBox(
        decoration: BoxDecoration(
          border: Border(
            right: BorderSide(
              color: colorScheme.outlineVariant.withValues(alpha: 0.4),
              width: 1,
            ),
          ),
        ),
        child: SizedBox(
          width: kSidebarWidth,
          child: Material(
            color: colorScheme.surfaceContainerLow,
            child: content,
          ),
        ),
      );
    }

    return Drawer(child: content);
  }
}

class _ConversationSidebarHeader extends StatelessWidget {
  const _ConversationSidebarHeader({
    required this.unreadCount,
    required this.l10n,
    required this.onNewConversation,
    required this.onInboxTap,
    required this.onSettingsTap,
    this.activityBadge,
  });

  final int unreadCount;
  final AppLocalizations l10n;
  final VoidCallback onNewConversation;
  final VoidCallback onInboxTap;
  final VoidCallback onSettingsTap;
  final Widget? activityBadge;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: colorScheme.outlineVariant.withValues(alpha: 0.36),
          ),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.lg,
          AppSpacing.lg,
          AppSpacing.md,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.chatHistory,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0,
                    ),
                  ),
                ),
                Badge(
                  isLabelVisible: unreadCount > 0,
                  label: Text(_formatUnreadCount(unreadCount)),
                  child: IconButton(
                    icon: const Icon(Icons.notifications_outlined),
                    tooltip: l10n.inboxTitle,
                    onPressed: onInboxTap,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.settings_outlined),
                  tooltip: l10n.settingsTitle,
                  onPressed: onSettingsTap,
                ),
                ?activityBadge,
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            FilledButton.tonalIcon(
              onPressed: onNewConversation,
              icon: const Icon(Icons.add_rounded),
              label: Text(l10n.chatNewConversation),
              style: FilledButton.styleFrom(
                alignment: Alignment.centerLeft,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatUnreadCount(int count) => count > 99 ? '99+' : '$count';
}

class _ConversationSidebarEmptyState extends StatelessWidget {
  const _ConversationSidebarEmptyState({
    required this.l10n,
    required this.onNewConversation,
  });

  final AppLocalizations l10n;
  final VoidCallback onNewConversation;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerHighest,
                borderRadius: AppRadius.circularMd,
              ),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Icon(
                  Icons.chat_bubble_outline_rounded,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              l10n.chatHistoryEmpty,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            OutlinedButton.icon(
              onPressed: onNewConversation,
              icon: const Icon(Icons.add_rounded),
              label: Text(l10n.chatNewConversation),
            ),
          ],
        ),
      ),
    );
  }
}

class _DismissibleConversationTile extends StatelessWidget {
  const _DismissibleConversationTile({
    required this.conversation,
    required this.isActive,
    required this.l10n,
    required this.onSelect,
    required this.onDelete,
  });

  final Conversation conversation;
  final bool isActive;
  final AppLocalizations l10n;
  final VoidCallback onSelect;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Dismissible(
        key: ValueKey('conversation-sidebar-${conversation.id}'),
        direction: DismissDirection.endToStart,
        background: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: colorScheme.errorContainer,
              borderRadius: AppRadius.circularMd,
            ),
            child: Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: const EdgeInsets.only(right: AppSpacing.lg),
                child: Icon(
                  Icons.delete_outline_rounded,
                  color: colorScheme.onErrorContainer,
                ),
              ),
            ),
          ),
        ),
        confirmDismiss: (_) => _confirmDelete(context),
        onDismissed: (_) => onDelete(),
        child: _ConversationSidebarTile(
          conversation: conversation,
          isActive: isActive,
          l10n: l10n,
          onTap: onSelect,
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
}

class _ConversationSidebarTile extends StatelessWidget {
  const _ConversationSidebarTile({
    required this.conversation,
    required this.isActive,
    required this.l10n,
    required this.onTap,
  });

  final Conversation conversation;
  final bool isActive;
  final AppLocalizations l10n;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textColor = isActive
        ? colorScheme.onPrimaryContainer
        : colorScheme.onSurface;
    final supportingColor = isActive
        ? colorScheme.onPrimaryContainer.withValues(alpha: 0.74)
        : colorScheme.onSurfaceVariant;
    final backgroundColor = isActive
        ? colorScheme.primaryContainer.withValues(alpha: 0.72)
        : Colors.transparent;
    final iconBackground = isActive
        ? colorScheme.primary.withValues(alpha: 0.12)
        : colorScheme.surfaceContainerHighest.withValues(alpha: 0.72);
    final iconColor = isActive
        ? colorScheme.primary
        : colorScheme.onSurfaceVariant;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: AppRadius.circularMd,
        hoverColor: colorScheme.onSurface.withValues(alpha: 0.04),
        splashFactory: isDesktopPlatform ? NoSplash.splashFactory : null,
        highlightColor: isDesktopPlatform ? Colors.transparent : null,
        onTap: onTap,
        child: AnimatedContainer(
          duration: AppDuration.fast,
          curve: AppCurves.standard,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.sm,
          ),
          decoration: BoxDecoration(
            color: backgroundColor,
            borderRadius: AppRadius.circularMd,
            border: Border.all(
              color: isActive
                  ? colorScheme.primary.withValues(alpha: 0.22)
                  : Colors.transparent,
            ),
          ),
          child: Row(
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  color: iconBackground,
                  borderRadius: AppRadius.circularSm,
                ),
                child: SizedBox.square(
                  dimension: AppSpacing.xxl,
                  child: Icon(
                    Icons.chat_bubble_outline_rounded,
                    size: 18,
                    color: iconColor,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      conversation.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: textColor,
                        fontWeight: isActive
                            ? FontWeight.w700
                            : FontWeight.w500,
                        letterSpacing: 0,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      _formatDate(conversation.updatedAt, l10n),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: supportingColor,
                        letterSpacing: 0,
                      ),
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

  String _formatDate(DateTime dateTime, AppLocalizations l10n) {
    final now = DateTime.now();
    final diff = now.difference(dateTime);
    if (diff.inMinutes < 1) return l10n.chatTimeJustNow;
    if (diff.inHours < 1) return l10n.chatTimeMinutesAgo(diff.inMinutes);
    if (diff.inDays < 1) return l10n.chatTimeHoursAgo(diff.inHours);
    if (diff.inDays < 7) return l10n.chatTimeDaysAgo(diff.inDays);
    return '${dateTime.month}/${dateTime.day}';
  }
}
