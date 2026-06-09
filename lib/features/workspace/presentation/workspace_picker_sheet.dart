import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/notifications/app_notifier.dart';
import '../../../core/services/desktop_tool_executor.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../l10n/app_localizations.dart';
import '../../chat/presentation/chat_notifier.dart';
import '../data/workspace_file_service.dart';
import '../domain/workspace.dart';
import 'widgets/workspace_file_tree.dart';
import 'workspace_notifier.dart';

/// Bottom sheet that lets the user pick (or clear) the active workspace
/// for the current conversation **and** preview its file tree inline.
///
/// Replaces the old radio-list picker.  The new layout reserves most of the
/// vertical space for the active workspace's contents so the user can
/// confirm "this is the right project" without navigating to a separate
/// detail page; switching workspaces and creating files happen in place.
/// A header link still jumps to [WorkspaceDetailPage] for the full editor.
Future<void> showWorkspacePicker(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    builder: (ctx) => const _WorkspacePickerSheet(),
  );
}

class _WorkspacePickerSheet extends ConsumerStatefulWidget {
  const _WorkspacePickerSheet();

  @override
  ConsumerState<_WorkspacePickerSheet> createState() =>
      _WorkspacePickerSheetState();
}

class _WorkspacePickerSheetState extends ConsumerState<_WorkspacePickerSheet> {
  // Per-sheet refresh counter handed to WorkspaceFileTree so explicit
  // refreshes / mutations can re-list expanded directories without rebuilding
  // the entire sheet.
  int _refreshToken = 0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final wsState = ref.watch(workspaceNotifierProvider);
    final activeId = ref.watch(
      chatProvider.select((s) => s.activeWorkspaceId),
    );
    final hasTarget = ref.watch(
      chatProvider.select((s) => s.targetDeviceId != null),
    );

    // Capability filter — same rules as before: a device can only USE
    // workspaces whose platformKind matches the surface it can reach.
    final desktopReachable = DesktopToolExecutor.isSupported || hasTarget;
    final currentKind =
        currentExecutionKind(desktopReachable: desktopReachable);
    final visibleWorkspaces = wsState.workspaces
        .where((w) => w.platformKind == currentKind)
        .toList(growable: false);

    Workspace? active;
    if (activeId != null) {
      for (final w in visibleWorkspaces) {
        if (w.id == activeId) {
          active = w;
          break;
        }
      }
    }

    final media = MediaQuery.of(context);
    return DraggableScrollableSheet(
      initialChildSize: 0.7,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, scrollController) {
        return Padding(
          padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
          child: Column(
            children: [
              _Header(
                l10n: l10n,
                active: active,
                onManage: () {
                  Navigator.of(context).pop();
                  context.push(AppConstants.workspaceSettingsPath);
                },
                onOpenDetail: active == null
                    ? null
                    : () {
                        Navigator.of(context).pop();
                        context.push(
                          AppConstants.workspaceDetailPath,
                          extra: active!.id,
                        );
                      },
                onCreate: () {
                  Navigator.of(context).pop();
                  context.push(AppConstants.workspaceFormPath);
                },
                onRefresh: active == null
                    ? null
                    : () => setState(() => _refreshToken++),
              ),
              _ChipRail(
                workspaces: visibleWorkspaces,
                activeId: activeId,
                onSelect: (id) async {
                  if (id == activeId) return;
                  await ref
                      .read(chatProvider.notifier)
                      .bindWorkspaceToConversation(id);
                  if (mounted) setState(() => _refreshToken++);
                },
              ),
              const Divider(height: 1),
              Expanded(
                child: active == null
                    ? _EmptyBody(
                        l10n: l10n,
                        hasAny: visibleWorkspaces.isNotEmpty,
                        scrollController: scrollController,
                      )
                    : _ActiveBody(
                        workspace: active,
                        refreshToken: _refreshToken,
                        scrollController: scrollController,
                        onActionFinished: () =>
                            setState(() => _refreshToken++),
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.l10n,
    required this.active,
    required this.onManage,
    required this.onOpenDetail,
    required this.onCreate,
    required this.onRefresh,
  });

  final AppLocalizations l10n;
  final Workspace? active;
  final VoidCallback onManage;
  final VoidCallback? onOpenDetail;
  final VoidCallback onCreate;
  final VoidCallback? onRefresh;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        0,
        AppSpacing.sm,
        AppSpacing.sm,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.workspacePickerTitle,
                  style: theme.textTheme.titleMedium,
                ),
                if (active != null)
                  Text(
                    active!.description.isEmpty
                        ? active!.name
                        : active!.description,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall
                        ?.copyWith(color: theme.colorScheme.outline),
                  ),
              ],
            ),
          ),
          if (onRefresh != null)
            IconButton(
              icon: const Icon(Icons.refresh_rounded),
              tooltip: l10n.workspaceFileRefresh,
              onPressed: onRefresh,
            ),
          if (onOpenDetail != null)
            IconButton(
              icon: const Icon(Icons.open_in_new_rounded),
              tooltip: l10n.workspaceDetailFilesSection,
              onPressed: onOpenDetail,
            ),
          IconButton(
            icon: const Icon(Icons.tune_rounded),
            tooltip: l10n.workspaceTitle,
            onPressed: onManage,
          ),
          IconButton(
            icon: const Icon(Icons.add_rounded),
            tooltip: l10n.workspaceCreate,
            onPressed: onCreate,
          ),
        ],
      ),
    );
  }
}

class _ChipRail extends StatelessWidget {
  const _ChipRail({
    required this.workspaces,
    required this.activeId,
    required this.onSelect,
  });

  final List<Workspace> workspaces;
  final String? activeId;
  final ValueChanged<String?> onSelect;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          0,
          AppSpacing.lg,
          AppSpacing.sm,
        ),
        itemCount: workspaces.length + 1,
        separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
        itemBuilder: (context, index) {
          if (index == 0) {
            return ChoiceChip(
              label: Text(l10n.workspacePickerNone),
              selected: activeId == null,
              onSelected: (_) => onSelect(null),
            );
          }
          final ws = workspaces[index - 1];
          return ChoiceChip(
            avatar: Icon(
              ws.platformKind.isAndroid
                  ? Icons.phone_android_rounded
                  : Icons.computer_rounded,
              size: 16,
            ),
            label: Text(ws.name),
            selected: ws.id == activeId,
            onSelected: (_) => onSelect(ws.id),
          );
        },
      ),
    );
  }
}

class _EmptyBody extends StatelessWidget {
  const _EmptyBody({
    required this.l10n,
    required this.hasAny,
    required this.scrollController,
  });

  final AppLocalizations l10n;
  final bool hasAny;
  final ScrollController scrollController;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      controller: scrollController,
      padding: const EdgeInsets.all(AppSpacing.xl),
      children: [
        const SizedBox(height: AppSpacing.xl),
        Icon(
          Icons.folder_special_outlined,
          size: 48,
          color: theme.colorScheme.outline,
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          hasAny
              ? l10n.workspacePickerNone
              : l10n.workspacePickerEmptyForPlatform,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium,
        ),
      ],
    );
  }
}

class _ActiveBody extends ConsumerWidget {
  const _ActiveBody({
    required this.workspace,
    required this.refreshToken,
    required this.scrollController,
    required this.onActionFinished,
  });

  final Workspace workspace;
  final int refreshToken;
  final ScrollController scrollController;
  final VoidCallback onActionFinished;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final service = ref.watch(workspaceFileServiceProvider(workspace));
    final root = workspace.rootPaths.isNotEmpty
        ? workspace.rootPaths.first
        : '';

    if (root.isEmpty) {
      return _Placeholder(
        scrollController: scrollController,
        icon: Icons.folder_off_outlined,
        title: l10n.workspaceDetailNoRoot,
        hint: l10n.workspaceDetailNoRootHint,
      );
    }

    if (!service.supportsBrowsing) {
      return _Placeholder(
        scrollController: scrollController,
        icon: Icons.devices_outlined,
        title: l10n.workspaceDetailBrowseUnsupported,
        hint: l10n.workspaceDetailBrowseUnsupportedHint,
      );
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.lg,
            AppSpacing.xs,
          ),
          child: Row(
            children: [
              Icon(
                Icons.folder_rounded,
                size: 18,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  root,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: theme.colorScheme.outline),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.create_new_folder_outlined, size: 20),
                tooltip: l10n.workspaceFileNewFolder,
                visualDensity: VisualDensity.compact,
                onPressed: () =>
                    _createFolder(context, ref, service, root, l10n),
              ),
              IconButton(
                icon: const Icon(Icons.upload_file_outlined, size: 20),
                tooltip: l10n.workspaceFileUpload,
                visualDensity: VisualDensity.compact,
                onPressed: () => _upload(context, ref, service, root, l10n),
              ),
            ],
          ),
        ),
        Expanded(
          child: PrimaryScrollController(
            controller: scrollController,
            child: WorkspaceFileTree(
              key: ValueKey('${workspace.id}:$root:$refreshToken'),
              service: service,
              rootDir: root,
              refreshToken: refreshToken,
              onAction: (entry, action) =>
                  _onAction(context, ref, service, entry, action, l10n),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _onAction(
    BuildContext context,
    WidgetRef ref,
    WorkspaceFileService service,
    WorkspaceFileEntry entry,
    WorkspaceFileAction action,
    AppLocalizations l10n,
  ) async {
    switch (action) {
      case WorkspaceFileAction.newFolder:
        await _createFolder(context, ref, service, entry.path, l10n);
        break;
      case WorkspaceFileAction.uploadHere:
        await _upload(context, ref, service, entry.path, l10n);
        break;
      case WorkspaceFileAction.open:
        await _open(context, ref, service, entry, l10n);
        break;
      case WorkspaceFileAction.rename:
        await _rename(context, ref, service, entry, l10n);
        break;
      case WorkspaceFileAction.delete:
        await _delete(context, ref, service, entry, l10n);
        break;
    }
  }

  Future<void> _createFolder(
    BuildContext context,
    WidgetRef ref,
    WorkspaceFileService service,
    String parentDir,
    AppLocalizations l10n,
  ) async {
    final name = await _promptText(
      context,
      title: l10n.workspaceFileNewFolderTitle,
      hint: l10n.workspaceFileNewFolderHint,
      l10n: l10n,
    );
    if (name == null || name.trim().isEmpty) return;
    try {
      await service.createDirectory(parentDir, name.trim());
      if (!context.mounted) return;
      ref.notify.success(l10n.workspaceFileCreated);
      onActionFinished();
    } on WorkspaceFileException catch (e) {
      if (context.mounted) ref.notify.error(e.message);
    } on Object catch (e) {
      if (context.mounted) ref.notify.error(e.toString());
    }
  }

  Future<void> _upload(
    BuildContext context,
    WidgetRef ref,
    WorkspaceFileService service,
    String destDir,
    AppLocalizations l10n,
  ) async {
    final FilePickerResult? picked;
    try {
      picked = await FilePicker.platform.pickFiles(allowMultiple: true);
    } on Object catch (e) {
      if (context.mounted) ref.notify.error(e.toString());
      return;
    }
    if (picked == null || picked.files.isEmpty) return;
    final paths = picked.files
        .map((f) => f.path)
        .whereType<String>()
        .toList(growable: false);
    if (paths.isEmpty) return;
    try {
      final count = await service.importFiles(destDir, paths);
      if (!context.mounted) return;
      ref.notify.success(l10n.workspaceFileImported(count));
      onActionFinished();
    } on WorkspaceFileException catch (e) {
      if (context.mounted) ref.notify.error(e.message);
    } on Object catch (e) {
      if (context.mounted) ref.notify.error(e.toString());
    }
  }

  Future<void> _rename(
    BuildContext context,
    WidgetRef ref,
    WorkspaceFileService service,
    WorkspaceFileEntry entry,
    AppLocalizations l10n,
  ) async {
    final name = await _promptText(
      context,
      title: l10n.workspaceFileRenameTitle,
      hint: l10n.workspaceFileRenameHint,
      initial: entry.name,
      l10n: l10n,
    );
    if (name == null || name.trim().isEmpty || name.trim() == entry.name) {
      return;
    }
    try {
      await service.rename(entry.path, name.trim());
      if (!context.mounted) return;
      ref.notify.success(l10n.workspaceFileRenamed);
      onActionFinished();
    } on WorkspaceFileException catch (e) {
      if (context.mounted) ref.notify.error(e.message);
    } on Object catch (e) {
      if (context.mounted) ref.notify.error(e.toString());
    }
  }

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    WorkspaceFileService service,
    WorkspaceFileEntry entry,
    AppLocalizations l10n,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.workspaceFileDelete),
        content: Text(
          entry.isDirectory
              ? l10n.workspaceFileDeleteFolderConfirm(entry.name)
              : l10n.workspaceFileDeleteConfirm(entry.name),
        ),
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
    if (confirmed != true) return;
    try {
      await service.delete(entry.path, recursive: entry.isDirectory);
      if (!context.mounted) return;
      ref.notify.success(l10n.workspaceFileDeletedMsg);
      onActionFinished();
    } on WorkspaceFileException catch (e) {
      if (context.mounted) ref.notify.error(e.message);
    } on Object catch (e) {
      if (context.mounted) ref.notify.error(e.toString());
    }
  }

  Future<void> _open(
    BuildContext context,
    WidgetRef ref,
    WorkspaceFileService service,
    WorkspaceFileEntry entry,
    AppLocalizations l10n,
  ) async {
    try {
      await service.openWithDefaultApp(entry.path);
    } on WorkspaceFileException catch (e) {
      if (context.mounted) ref.notify.error(e.message);
    } on Object catch (e) {
      if (context.mounted) ref.notify.error(e.toString());
    }
  }

  Future<String?> _promptText(
    BuildContext context, {
    required String title,
    required String hint,
    required AppLocalizations l10n,
    String? initial,
  }) {
    final controller = TextEditingController(text: initial ?? '');
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(hintText: hint),
          onSubmitted: (v) => Navigator.of(ctx).pop(v),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(controller.text),
            child: Text(l10n.commonConfirm),
          ),
        ],
      ),
    );
  }
}

class _Placeholder extends StatelessWidget {
  const _Placeholder({
    required this.scrollController,
    required this.icon,
    required this.title,
    required this.hint,
  });

  final ScrollController scrollController;
  final IconData icon;
  final String title;
  final String hint;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      controller: scrollController,
      padding: const EdgeInsets.all(AppSpacing.xl),
      children: [
        const SizedBox(height: AppSpacing.xl),
        Icon(icon, size: 48, color: theme.colorScheme.outline),
        const SizedBox(height: AppSpacing.lg),
        Text(
          title,
          textAlign: TextAlign.center,
          style: theme.textTheme.titleMedium,
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          hint,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium
              ?.copyWith(color: theme.colorScheme.outline),
        ),
      ],
    );
  }
}
