import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../l10n/app_localizations.dart';
import '../../data/workspace_file_service.dart';

/// Per-node action emitted by [WorkspaceFileTree] to its owner.
enum WorkspaceFileAction { newFolder, uploadHere, open, rename, delete }

/// An indented, lazily-loaded directory tree backed by a
/// [WorkspaceFileService].
///
/// Each directory node fetches its immediate children on first expansion
/// (`service.list(dir)`), so arbitrarily deep / large hierarchies never load
/// eagerly.  Expansion state is preserved across [refreshToken] bumps — a
/// refresh re-fetches the contents of every currently-expanded directory
/// while keeping the visual tree open.
///
/// All mutating operations (create folder, upload, rename, delete, open) are
/// delegated to [onAction]; the owning page is responsible for confirmation
/// dialogs, calling the service, surfacing notifications, and then bumping
/// [refreshToken] to reflect the change.
class WorkspaceFileTree extends StatefulWidget {
  const WorkspaceFileTree({
    super.key,
    required this.service,
    required this.rootDir,
    required this.onAction,
    this.refreshToken = 0,
  });

  final WorkspaceFileService service;
  final String rootDir;

  /// Invoked when the user triggers an action on [entry] (or, for
  /// [WorkspaceFileAction.newFolder] / [WorkspaceFileAction.uploadHere], on a
  /// directory node — `entry` is the target directory).
  final void Function(WorkspaceFileEntry entry, WorkspaceFileAction action)
      onAction;

  /// Monotonic counter — bump it to force the tree to re-fetch all
  /// currently-expanded directories.
  final int refreshToken;

  @override
  State<WorkspaceFileTree> createState() => _WorkspaceFileTreeState();
}

class _WorkspaceFileTreeState extends State<WorkspaceFileTree> {
  /// `null` => not loaded yet; populated => children of that directory.
  final Map<String, List<WorkspaceFileEntry>> _children = {};
  final Map<String, String> _errors = {};
  final Set<String> _expanded = <String>{};
  final Set<String> _loading = <String>{};

  @override
  void initState() {
    super.initState();
    _expanded.add(widget.rootDir);
    _load(widget.rootDir);
  }

  @override
  void didUpdateWidget(WorkspaceFileTree old) {
    super.didUpdateWidget(old);
    if (old.refreshToken != widget.refreshToken ||
        old.rootDir != widget.rootDir ||
        old.service != widget.service) {
      // Re-fetch every expanded directory; keep expansion intact.
      _children.clear();
      _errors.clear();
      if (old.rootDir != widget.rootDir) {
        _expanded
          ..clear()
          ..add(widget.rootDir);
      }
      _expanded.add(widget.rootDir);
      for (final dir in _expanded) {
        _load(dir);
      }
    }
  }

  Future<void> _load(String dir) async {
    if (_loading.contains(dir)) return;
    setState(() {
      _loading.add(dir);
      _errors.remove(dir);
    });
    try {
      final entries = await widget.service.list(dir);
      if (!mounted) return;
      setState(() {
        _children[dir] = entries;
        _loading.remove(dir);
      });
    } on WorkspaceFileException catch (e) {
      if (!mounted) return;
      setState(() {
        _errors[dir] = e.message;
        _loading.remove(dir);
      });
    } on Object catch (e) {
      if (!mounted) return;
      setState(() {
        _errors[dir] = e.toString();
        _loading.remove(dir);
      });
    }
  }

  void _toggle(WorkspaceFileEntry entry) {
    final dir = entry.path;
    setState(() {
      if (_expanded.contains(dir)) {
        _expanded.remove(dir);
      } else {
        _expanded.add(dir);
        if (!_children.containsKey(dir)) _load(dir);
      }
    });
  }

  /// Depth-first flatten of the currently-expanded tree into renderable rows.
  List<_Row> _flatten() {
    final rows = <_Row>[];
    void walk(String dir, int depth) {
      final children = _children[dir];
      if (children == null) {
        if (_loading.contains(dir)) {
          rows.add(_Row.status(depth, _RowStatus.loading));
        } else if (_errors.containsKey(dir)) {
          rows.add(_Row.status(depth, _RowStatus.error, error: _errors[dir]));
        }
        return;
      }
      if (children.isEmpty) {
        rows.add(_Row.status(depth, _RowStatus.empty));
        return;
      }
      for (final entry in children) {
        rows.add(_Row.entry(entry, depth));
        if (entry.isDirectory && _expanded.contains(entry.path)) {
          walk(entry.path, depth + 1);
        }
      }
    }

    walk(widget.rootDir, 0);
    return rows;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final rows = _flatten();
    if (rows.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Text(l10n.workspaceFilesEmpty),
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      itemCount: rows.length,
      itemBuilder: (context, index) => _buildRow(context, rows[index]),
    );
  }

  Widget _buildRow(BuildContext context, _Row row) {
    final l10n = AppLocalizations.of(context)!;
    final indent = AppSpacing.lg + row.depth * AppSpacing.lg;

    if (row.status != null) {
      final theme = Theme.of(context);
      String text;
      switch (row.status!) {
        case _RowStatus.loading:
          return Padding(
            padding: EdgeInsets.fromLTRB(
                indent, AppSpacing.sm, AppSpacing.lg, AppSpacing.sm),
            child: const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          );
        case _RowStatus.empty:
          text = l10n.workspaceFilesEmpty;
          break;
        case _RowStatus.error:
          text = l10n.workspaceFilesLoadError(row.error ?? '');
          break;
      }
      return Padding(
        padding: EdgeInsets.fromLTRB(
            indent, AppSpacing.sm, AppSpacing.lg, AppSpacing.sm),
        child: Text(
          text,
          style: theme.textTheme.bodySmall?.copyWith(
            color: row.status == _RowStatus.error
                ? theme.colorScheme.error
                : theme.colorScheme.outline,
          ),
        ),
      );
    }

    final entry = row.entry!;
    final isDir = entry.isDirectory;
    final expanded = isDir && _expanded.contains(entry.path);

    return InkWell(
      onTap: isDir
          ? () => _toggle(entry)
          : (widget.service.supportsOpenWithDefaultApp
              ? () => widget.onAction(entry, WorkspaceFileAction.open)
              : null),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
            indent, AppSpacing.sm, AppSpacing.sm, AppSpacing.sm),
        child: Row(
          children: [
            Icon(
              isDir
                  ? (expanded
                      ? Icons.folder_open_rounded
                      : Icons.folder_rounded)
                  : Icons.insert_drive_file_outlined,
              size: 20,
              color: isDir
                  ? Theme.of(context).colorScheme.primary
                  : Theme.of(context).colorScheme.outline,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  if (!isDir && entry.sizeBytes != null)
                    Text(
                      _formatSize(entry.sizeBytes!),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Theme.of(context).colorScheme.outline,
                          ),
                    ),
                ],
              ),
            ),
            _NodeMenu(
              entry: entry,
              canOpen: !isDir && widget.service.supportsOpenWithDefaultApp,
              onAction: widget.onAction,
            ),
          ],
        ),
      ),
    );
  }
}

class _NodeMenu extends StatelessWidget {
  const _NodeMenu({
    required this.entry,
    required this.canOpen,
    required this.onAction,
  });

  final WorkspaceFileEntry entry;
  final bool canOpen;
  final void Function(WorkspaceFileEntry, WorkspaceFileAction) onAction;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isDir = entry.isDirectory;
    return PopupMenuButton<WorkspaceFileAction>(
      icon: const Icon(Icons.more_vert_rounded, size: 20),
      tooltip: '',
      onSelected: (action) => onAction(entry, action),
      itemBuilder: (context) => [
        if (canOpen)
          PopupMenuItem(
            value: WorkspaceFileAction.open,
            child: _menuRow(Icons.open_in_new_rounded, l10n.workspaceFileOpen),
          ),
        if (isDir)
          PopupMenuItem(
            value: WorkspaceFileAction.newFolder,
            child: _menuRow(
                Icons.create_new_folder_outlined, l10n.workspaceFileNewFolder),
          ),
        if (isDir)
          PopupMenuItem(
            value: WorkspaceFileAction.uploadHere,
            child: _menuRow(
                Icons.upload_file_outlined, l10n.workspaceFileUploadHere),
          ),
        PopupMenuItem(
          value: WorkspaceFileAction.rename,
          child: _menuRow(Icons.drive_file_rename_outline,
              l10n.workspaceFileRename),
        ),
        PopupMenuItem(
          value: WorkspaceFileAction.delete,
          child: _menuRow(Icons.delete_outline_rounded,
              l10n.workspaceFileDelete),
        ),
      ],
    );
  }

  Widget _menuRow(IconData icon, String label) {
    return Row(
      children: [
        Icon(icon, size: 18),
        const SizedBox(width: AppSpacing.md),
        Text(label),
      ],
    );
  }
}

enum _RowStatus { loading, empty, error }

class _Row {
  _Row.entry(this.entry, this.depth)
      : status = null,
        error = null;
  _Row.status(this.depth, this.status, {this.error}) : entry = null;

  final WorkspaceFileEntry? entry;
  final int depth;
  final _RowStatus? status;
  final String? error;
}

String _formatSize(int bytes) {
  if (bytes < 1024) return '$bytes B';
  const units = ['KB', 'MB', 'GB', 'TB'];
  double size = bytes / 1024;
  var unit = 0;
  while (size >= 1024 && unit < units.length - 1) {
    size /= 1024;
    unit++;
  }
  return '${size.toStringAsFixed(size >= 100 ? 0 : 1)} ${units[unit]}';
}
