import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/notifications/app_notifier.dart';
import '../../../../core/responsive/responsive_center.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../l10n/app_localizations.dart';
import '../../data/workspace_file_service.dart';
import '../../domain/workspace.dart';
import '../workspace_notifier.dart';
import '../widgets/workspace_file_tree.dart';

/// Workspace detail page: shows workspace metadata and a lazily-loaded file
/// browser for its configured root path(s).
///
/// Reachable from [WorkspaceListPage] (tap a workspace card) via
/// [AppConstants.workspaceDetailPath] with the workspace id passed as the
/// route `extra`.
class WorkspaceDetailPage extends ConsumerStatefulWidget {
  const WorkspaceDetailPage({super.key, required this.workspaceId});

  final String workspaceId;

  @override
  ConsumerState<WorkspaceDetailPage> createState() =>
      _WorkspaceDetailPageState();
}

class _WorkspaceDetailPageState extends ConsumerState<WorkspaceDetailPage> {
  int _refreshToken = 0;
  String? _selectedRoot;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final state = ref.watch(workspaceNotifierProvider);
    Workspace? workspace;
    for (final w in state.workspaces) {
      if (w.id == widget.workspaceId) {
        workspace = w;
        break;
      }
    }

    if (workspace == null) {
      return Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: () => Navigator.of(context).pop(),
          ),
          title: Text(l10n.workspaceTitle),
        ),
        body: Center(child: Text(l10n.workspaceNotFound)),
      );
    }
    // Capture as non-nullable local so closures below don't need `!`.
    final Workspace ws = workspace;

    final service = ref.watch(workspaceFileServiceProvider(ws));
    final roots = ws.rootPaths;
    final selectedRoot = _selectedRoot != null && roots.contains(_selectedRoot)
        ? _selectedRoot!
        : (roots.isNotEmpty ? roots.first : '');

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(ws.name),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            tooltip: l10n.commonEdit,
            onPressed: () => context.push(
              AppConstants.workspaceFormPath,
              extra: ws.id,
            ),
          ),
        ],
      ),
      body: ResponsiveCenter(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _InfoCard(workspace: ws),
            _FilesHeader(
              canBrowse: service.supportsBrowsing && selectedRoot.isNotEmpty,
              onRefresh: () => setState(() => _refreshToken++),
              onNewFolder: selectedRoot.isEmpty
                  ? null
                  : () => _createFolder(service, selectedRoot),
              onUpload: selectedRoot.isEmpty
                  ? null
                  : () => _upload(service, selectedRoot),
            ),
            if (roots.length > 1)
              _RootSelector(
                roots: roots,
                selected: selectedRoot,
                onSelected: (r) => setState(() {
                  _selectedRoot = r;
                  _refreshToken++;
                }),
              ),
            Expanded(
              child: _buildBrowser(
                context,
                service: service,
                rootDir: selectedRoot,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBrowser(
    BuildContext context, {
    required WorkspaceFileService service,
    required String rootDir,
  }) {
    final l10n = AppLocalizations.of(context)!;
    if (rootDir.isEmpty) {
      return _Placeholder(
        icon: Icons.folder_off_outlined,
        title: l10n.workspaceDetailNoRoot,
        hint: l10n.workspaceDetailNoRootHint,
      );
    }
    if (!service.supportsBrowsing) {
      return _Placeholder(
        icon: Icons.devices_outlined,
        title: l10n.workspaceDetailBrowseUnsupported,
        hint: l10n.workspaceDetailBrowseUnsupportedHint,
      );
    }
    return WorkspaceFileTree(
      key: ValueKey('${widget.workspaceId}:$rootDir'),
      service: service,
      rootDir: rootDir,
      refreshToken: _refreshToken,
      onAction: (entry, action) => _onAction(service, entry, action),
    );
  }

  Future<void> _onAction(
    WorkspaceFileService service,
    WorkspaceFileEntry entry,
    WorkspaceFileAction action,
  ) async {
    switch (action) {
      case WorkspaceFileAction.newFolder:
        await _createFolder(service, entry.path);
        break;
      case WorkspaceFileAction.uploadHere:
        await _upload(service, entry.path);
        break;
      case WorkspaceFileAction.open:
        await _open(service, entry);
        break;
      case WorkspaceFileAction.rename:
        await _rename(service, entry);
        break;
      case WorkspaceFileAction.delete:
        await _delete(service, entry);
        break;
    }
  }

  Future<void> _createFolder(
      WorkspaceFileService service, String parentDir) async {
    final l10n = AppLocalizations.of(context)!;
    final name = await _promptText(
      title: l10n.workspaceFileNewFolderTitle,
      hint: l10n.workspaceFileNewFolderHint,
    );
    if (name == null || name.trim().isEmpty) return;
    try {
      await service.createDirectory(parentDir, name.trim());
      if (!mounted) return;
      ref.notify.success(l10n.workspaceFileCreated);
      setState(() => _refreshToken++);
    } on WorkspaceFileException catch (e) {
      if (mounted) ref.notify.error(e.message);
    } on Object catch (e) {
      if (mounted) ref.notify.error(e.toString());
    }
  }

  Future<void> _upload(WorkspaceFileService service, String destDir) async {
    final l10n = AppLocalizations.of(context)!;
    final FilePickerResult? picked;
    try {
      picked = await FilePicker.platform.pickFiles(allowMultiple: true);
    } on Object catch (e) {
      if (mounted) ref.notify.error(e.toString());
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
      if (!mounted) return;
      ref.notify.success(l10n.workspaceFileImported(count));
      setState(() => _refreshToken++);
    } on WorkspaceFileException catch (e) {
      if (mounted) ref.notify.error(e.message);
    } on Object catch (e) {
      if (mounted) ref.notify.error(e.toString());
    }
  }

  Future<void> _rename(
      WorkspaceFileService service, WorkspaceFileEntry entry) async {
    final l10n = AppLocalizations.of(context)!;
    final name = await _promptText(
      title: l10n.workspaceFileRenameTitle,
      hint: l10n.workspaceFileRenameHint,
      initial: entry.name,
    );
    if (name == null || name.trim().isEmpty || name.trim() == entry.name) {
      return;
    }
    try {
      await service.rename(entry.path, name.trim());
      if (!mounted) return;
      ref.notify.success(l10n.workspaceFileRenamed);
      setState(() => _refreshToken++);
    } on WorkspaceFileException catch (e) {
      if (mounted) ref.notify.error(e.message);
    } on Object catch (e) {
      if (mounted) ref.notify.error(e.toString());
    }
  }

  Future<void> _delete(
      WorkspaceFileService service, WorkspaceFileEntry entry) async {
    final l10n = AppLocalizations.of(context)!;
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
      if (!mounted) return;
      ref.notify.success(l10n.workspaceFileDeletedMsg);
      setState(() => _refreshToken++);
    } on WorkspaceFileException catch (e) {
      if (mounted) ref.notify.error(e.message);
    } on Object catch (e) {
      if (mounted) ref.notify.error(e.toString());
    }
  }

  Future<void> _open(
      WorkspaceFileService service, WorkspaceFileEntry entry) async {
    try {
      await service.openWithDefaultApp(entry.path);
    } on WorkspaceFileException catch (e) {
      if (mounted) ref.notify.error(e.message);
    } on Object catch (e) {
      if (mounted) ref.notify.error(e.toString());
    }
  }

  Future<String?> _promptText({
    required String title,
    required String hint,
    String? initial,
  }) {
    final l10n = AppLocalizations.of(context)!;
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

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.workspace});
  final Workspace workspace;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return AppCard(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                _Badge(
                  icon: workspace.platformKind.isAndroid
                      ? Icons.phone_android_rounded
                      : Icons.computer_rounded,
                  label: workspace.platformKind.isAndroid
                      ? l10n.workspacePlatformAndroid
                      : l10n.workspacePlatformPc,
                ),
                _Badge(
                  icon: workspace.storageKind.isCloud
                      ? Icons.cloud_outlined
                      : Icons.sd_storage_outlined,
                  label: workspace.storageKind.isCloud
                      ? l10n.workspaceStorageCloud
                      : l10n.workspaceStorageLocal,
                ),
              ],
            ),
            if (workspace.description.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.md),
              Text(workspace.description, style: theme.textTheme.bodyMedium),
            ],
            if (workspace.outputPath.isNotEmpty)
              _InfoRow(
                label: l10n.workspaceFormOutputPath,
                value: workspace.outputPath,
              ),
            if (workspace.imageSourcePath.isNotEmpty)
              _InfoRow(
                label: l10n.workspaceFormImageSourcePath,
                value: workspace.imageSourcePath,
              ),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$label  ',
            style: theme.textTheme.bodySmall
                ?.copyWith(color: theme.colorScheme.outline),
          ),
          Expanded(
            child: Text(
              value,
              style: theme.textTheme.bodySmall,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md, vertical: AppSpacing.xs),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: AppRadius.circularSm,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: theme.colorScheme.primary),
          const SizedBox(width: AppSpacing.xs),
          Text(label, style: theme.textTheme.labelMedium),
        ],
      ),
    );
  }
}

class _FilesHeader extends StatelessWidget {
  const _FilesHeader({
    required this.canBrowse,
    required this.onRefresh,
    required this.onNewFolder,
    required this.onUpload,
  });

  final bool canBrowse;
  final VoidCallback onRefresh;
  final VoidCallback? onNewFolder;
  final VoidCallback? onUpload;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg, AppSpacing.md, AppSpacing.sm, AppSpacing.sm),
      child: Row(
        children: [
          Text(
            l10n.workspaceDetailFilesSection,
            style: theme.textTheme.titleSmall,
          ),
          const Spacer(),
          if (canBrowse) ...[
            IconButton(
              icon: const Icon(Icons.create_new_folder_outlined),
              tooltip: l10n.workspaceFileNewFolder,
              onPressed: onNewFolder,
            ),
            IconButton(
              icon: const Icon(Icons.upload_file_outlined),
              tooltip: l10n.workspaceFileUpload,
              onPressed: onUpload,
            ),
          ],
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: l10n.workspaceFileRefresh,
            onPressed: onRefresh,
          ),
        ],
      ),
    );
  }
}

class _RootSelector extends StatelessWidget {
  const _RootSelector({
    required this.roots,
    required this.selected,
    required this.onSelected,
  });

  final List<String> roots;
  final String selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        itemCount: roots.length,
        separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
        itemBuilder: (context, index) {
          final root = roots[index];
          final name = root.split(RegExp(r'[\\/]')).last;
          return ChoiceChip(
            label: Text(name.isEmpty ? root : name),
            selected: root == selected,
            onSelected: (_) => onSelected(root),
          );
        },
      ),
    );
  }
}

class _Placeholder extends StatelessWidget {
  const _Placeholder({
    required this.icon,
    required this.title,
    required this.hint,
  });

  final IconData icon;
  final String title;
  final String hint;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 48, color: theme.colorScheme.outline),
            const SizedBox(height: AppSpacing.lg),
            Text(title, style: theme.textTheme.titleMedium),
            const SizedBox(height: AppSpacing.sm),
            Text(
              hint,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: theme.colorScheme.outline),
            ),
          ],
        ),
      ),
    );
  }
}
