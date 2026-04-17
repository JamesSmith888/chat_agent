import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_markdown_style.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../chat/presentation/chat_notifier.dart';
import '../../data/subscription_repository.dart';
import '../../domain/notification_content.dart';
import '../subscription_notifier.dart';
import '../../../../core/responsive/responsive_center.dart';

/// Inbox page that lists scheduled content push notifications.
class NotificationInboxPage extends ConsumerWidget {
  const NotificationInboxPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final state = ref.watch(inboxNotifierProvider);
    final notifier = ref.read(inboxNotifierProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.inboxTitle),
        actions: [
          if (state is InboxLoaded && state.result.unreadCount > 0)
            TextButton(
              onPressed: notifier.markAllRead,
              child: Text(l10n.markAllRead),
            ),
        ],
      ),
      body: ResponsiveCenter(
        child: switch (state) {
        InboxLoading() => const Center(child: CircularProgressIndicator()),
        InboxError(:final message) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(message),
              const SizedBox(height: 12),
              TextButton(onPressed: notifier.load, child: Text(l10n.retry)),
            ],
          ),
        ),
        InboxLoaded(:final result, :final isLoadingMore) =>
          result.items.isEmpty
              ? _EmptyInbox(l10n: l10n)
              : RefreshIndicator(
                  onRefresh: notifier.load,
                  child: NotificationListener<ScrollNotification>(
                    onNotification: (notification) {
                      if (notification is ScrollEndNotification &&
                          notification.metrics.extentAfter < 200 &&
                          !isLoadingMore) {
                        notifier.loadMore();
                      }
                      return false;
                    },
                    child: ListView.separated(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      itemCount: result.items.length + (isLoadingMore ? 1 : 0),
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        if (index == result.items.length) {
                          return const Padding(
                            padding: EdgeInsets.all(16),
                            child: Center(child: CircularProgressIndicator()),
                          );
                        }
                        return _InboxItemTile(
                          item: result.items[index],
                          onTap: () => _openDetail(
                            context,
                            result.items[index],
                            l10n,
                            notifier,
                          ),
                        );
                      },
                    ),
                  ),
                ),
      },
      ),
    );
  }

  void _openDetail(
    BuildContext context,
    NotificationContent item,
    AppLocalizations l10n,
    InboxNotifier notifier,
  ) {
    if (!item.isRead) notifier.markRead(item.id);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _InboxDetailSheet(item: item, l10n: l10n),
    );
  }
}

class _EmptyInbox extends StatelessWidget {
  const _EmptyInbox({required this.l10n});
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.inbox_outlined,
            size: 64,
            color: Theme.of(context).colorScheme.outline,
          ),
          const SizedBox(height: 16),
          Text(l10n.inboxEmpty, style: Theme.of(context).textTheme.bodyLarge),
        ],
      ),
    );
  }
}

class _InboxItemTile extends StatelessWidget {
  const _InboxItemTile({required this.item, required this.onTap});
  final NotificationContent item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListTile(
      onTap: onTap,
      leading: item.isRead
          ? const Icon(Icons.mail_outline)
          : Icon(
              Icons.mark_email_unread_outlined,
              color: theme.colorScheme.primary,
            ),
      title: Text(
        item.title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: item.isRead
            ? null
            : theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.bold),
      ),
      subtitle: Text(
        item.summary ?? item.content,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: theme.textTheme.bodySmall,
      ),
      trailing: Text(
        _formatDate(item.createdAt),
        style: theme.textTheme.labelSmall,
      ),
    );
  }

  String _formatDate(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inMinutes < 60) return '${diff.inMinutes}分钟前';
    if (diff.inHours < 24) return '${diff.inHours}小时前';
    return '${dt.month}月${dt.day}日';
  }
}

// ── Detail sheet ─────────────────────────────────────────────────────────────

/// Shows the full content of a notification item in a bottom sheet.
///
/// On open it fetches the complete record via [SubscriptionRepository.getDetail]
/// so the user always sees the full Markdown body (the list endpoint only
/// returns a 200-char summary).  While loading a spinner is shown; if the
/// network call fails the cached summary is shown as a graceful fallback.
class _InboxDetailSheet extends ConsumerStatefulWidget {
  const _InboxDetailSheet({required this.item, required this.l10n});
  final NotificationContent item;
  final AppLocalizations l10n;

  @override
  ConsumerState<_InboxDetailSheet> createState() => _InboxDetailSheetState();
}

class _InboxDetailSheetState extends ConsumerState<_InboxDetailSheet> {
  NotificationContent? _fullItem;
  bool _isLoading = true;
  Object? _loadError;

  @override
  void initState() {
    super.initState();
    _loadDetail();
  }

  Future<void> _loadDetail() async {
    try {
      final detail = await ref
          .read(subscriptionRepositoryProvider)
          .getDetail(widget.item.id);
      if (mounted) {
        setState(() {
          _fullItem = detail;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _loadError = e;
        });
      }
    }
  }

  /// Opens the notification content inside a new chat conversation so the user
  /// can ask follow-up questions about the article.
  void _continueInChat(BuildContext context) {
    final item = _fullItem ?? widget.item;
    // Capture the router reference before pop() unmounts this widget's context.
    final router = GoRouter.of(context);
    ref
        .read(chatProvider.notifier)
        .openNotificationInChat(
          id: item.id,
          title: item.title,
          content: item.content.isNotEmpty
              ? item.content
              : (item.summary ?? ''),
          citations: item.citations
              .map(
                (c) => {'title': c.title, 'url': c.url, 'snippet': c.snippet},
              )
              .toList(),
          subscriptionName: item.subscriptionName,
        );
    Navigator.of(context).pop();
    router.go(AppConstants.homePath);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = widget.l10n;
    final displayItem = _fullItem ?? widget.item;

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.85,
      minChildSize: 0.5,
      maxChildSize: 1.0,
      builder: (ctx, scrollCtrl) {
        return Column(
          children: [
            // Drag handle
            const SizedBox(height: 8),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: theme.colorScheme.outlineVariant,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: ListView(
                controller: scrollCtrl,
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                children: [
                  Text(displayItem.title, style: theme.textTheme.headlineSmall),
                  const SizedBox(height: 4),
                  Text(
                    _formatFullDate(displayItem.createdAt),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.outline,
                    ),
                  ),
                  const SizedBox(height: 16),
                  // ── Content area ─────────────────────────────────────────
                  if (_isLoading)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 32),
                        child: CircularProgressIndicator(),
                      ),
                    )
                  else if (_loadError != null)
                    // Graceful degradation: show cached summary on error.
                    Text(
                      displayItem.summary ?? '',
                      style: theme.textTheme.bodyMedium,
                    )
                  else
                    MarkdownBody(
                      data: displayItem.content.isNotEmpty
                          ? displayItem.content
                          : (displayItem.summary ?? ''),
                      selectable: true,
                      styleSheet: buildAppMarkdownStyleSheet(context).copyWith(
                        p: theme.textTheme.bodyMedium,
                      ),
                      onTapLink: (text, href, title) async {
                        if (href == null) return;
                        final uri = Uri.tryParse(href);
                        if (uri != null) {
                          await launchUrl(
                            uri,
                            mode: LaunchMode.inAppBrowserView,
                          );
                        }
                      },
                    ),
                  // ── Citations ────────────────────────────────────────────
                  if (displayItem.citations.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    Text(
                      l10n.sources,
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: theme.colorScheme.outline,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ...displayItem.citations.map(
                      (c) => _CitationTile(citation: c),
                    ),
                  ],
                  // ── Continue in chat ──────────────────────────────────────
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _isLoading
                          ? null
                          : () => _continueInChat(context),
                      icon: const Icon(Icons.chat_outlined),
                      label: Text(l10n.continueInChat),
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  String _formatFullDate(DateTime dt) {
    return '${dt.year}-${dt.month.toString().padLeft(2, "0")}-'
        '${dt.day.toString().padLeft(2, "0")} '
        '${dt.hour.toString().padLeft(2, "0")}:${dt.minute.toString().padLeft(2, "0")}';
  }
}

class _CitationTile extends StatelessWidget {
  const _CitationTile({required this.citation});
  final CitationSource citation;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: () async {
        final uri = Uri.tryParse(citation.url);
        if (uri != null)
          await launchUrl(uri, mode: LaunchMode.inAppBrowserView);
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.link, size: 16, color: theme.colorScheme.primary),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    citation.title,
                    style: TextStyle(
                      color: theme.colorScheme.primary,
                      fontSize: 13,
                      decoration: TextDecoration.underline,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (citation.snippet.isNotEmpty)
                    Text(
                      citation.snippet,
                      style: theme.textTheme.bodySmall,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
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
