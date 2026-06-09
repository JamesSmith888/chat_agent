import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/notifications/app_notifier.dart';
import '../../../../core/responsive/responsive_center.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/workspace.dart';
import '../workspace_notifier.dart';

/// Workspace list / settings page.  Reachable from the main settings page
/// via [AppConstants.workspaceSettingsPath].
class WorkspaceListPage extends ConsumerWidget {
  const WorkspaceListPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final state = ref.watch(workspaceNotifierProvider);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(l10n.workspaceTitle),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_rounded),
            tooltip: l10n.workspaceCreate,
            onPressed: () =>
                context.push(AppConstants.workspaceFormPath),
          ),
        ],
      ),
      body: ResponsiveCenter(
        child: state.loading
            ? const Center(child: CircularProgressIndicator())
            : state.workspaces.isEmpty
                ? _EmptyView(
                    onAdd: () =>
                        context.push(AppConstants.workspaceFormPath),
                  )
                : _WorkspaceList(items: state.workspaces),
      ),
    );
  }
}

class _EmptyView extends StatelessWidget {
  const _EmptyView({required this.onAdd});
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.folder_special_outlined,
              size: 56,
              color: Theme.of(context).colorScheme.outline,
            ),
            const SizedBox(height: 16),
            Text(l10n.workspaceEmptyTitle,
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(
              l10n.workspaceEmptyHint,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: onAdd,
              icon: const Icon(Icons.add),
              label: Text(l10n.workspaceCreate),
            ),
          ],
        ),
      ),
    );
  }
}

class _WorkspaceList extends ConsumerWidget {
  const _WorkspaceList({required this.items});
  final List<Workspace> items;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final w = items[index];
        return AppCard(
          child: ListTile(
            title: Text(w.name),
            subtitle: w.description.isEmpty
                ? Text(l10n.workspaceNoDescription)
                : Text(
                    w.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
            trailing: PopupMenuButton<String>(
              onSelected: (action) async {
                switch (action) {
                  case 'edit':
                    context.push(
                      AppConstants.workspaceFormPath,
                      extra: w.id,
                    );
                    break;
                  case 'delete':
                    final confirmed = await _confirmDelete(context, w);
                    if (confirmed == true) {
                      try {
                        await ref
                            .read(workspaceNotifierProvider.notifier)
                            .delete(w.id);
                        if (context.mounted) {
                          ref.notify.success(l10n.workspaceDeleted);
                        }
                      } on Object catch (e) {
                        if (context.mounted) {
                          ref.notify.error(e.toString());
                        }
                      }
                    }
                    break;
                }
              },
              itemBuilder: (context) => [
                PopupMenuItem(value: 'edit', child: Text(l10n.commonEdit)),
                PopupMenuItem(
                    value: 'delete', child: Text(l10n.commonDelete)),
              ],
            ),
            onTap: () => context.push(
              AppConstants.workspaceDetailPath,
              extra: w.id,
            ),
          ),
        );
      },
    );
  }

  Future<bool?> _confirmDelete(BuildContext context, Workspace w) {
    final l10n = AppLocalizations.of(context)!;
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.workspaceDeleteTitle),
        content: Text(l10n.workspaceDeleteConfirm(w.name)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton.tonal(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.commonDelete),
          ),
        ],
      ),
    );
  }
}
