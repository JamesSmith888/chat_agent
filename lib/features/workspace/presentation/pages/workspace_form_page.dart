import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/notifications/app_notifier.dart';
import '../../../../core/responsive/responsive_center.dart';
import '../../../../core/services/desktop_tool_executor.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../chat/presentation/chat_notifier.dart';
import '../../data/workspace_repository.dart';
import '../../domain/workspace.dart';
import '../workspace_notifier.dart';

/// Create / edit page for an Agent Workspace.
///
/// Pass the workspace `id` via go_router `extra` to edit an existing record.
/// Omit `extra` to create a new workspace.
class WorkspaceFormPage extends ConsumerStatefulWidget {
  const WorkspaceFormPage({super.key, this.workspaceId});

  final String? workspaceId;

  @override
  ConsumerState<WorkspaceFormPage> createState() => _WorkspaceFormPageState();
}

class _WorkspaceFormPageState extends ConsumerState<WorkspaceFormPage> {
  final _nameCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _imageSrcCtrl = TextEditingController();
  final _outputCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  final _providerCtrl = TextEditingController();
  final _modelCtrl = TextEditingController();
  final List<String> _rootPaths = [];
  bool _saving = false;
  Workspace? _editing;

  /// Storage tier selected in the form.  Immutable once a workspace has been
  /// created (the picker is shown read-only in edit mode).
  WorkspaceStorageKind _storageKind = WorkspaceStorageKind.local;

  @override
  void initState() {
    super.initState();
    if (widget.workspaceId != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _load());
    }
  }

  Future<void> _load() async {
    final repo = ref.read(workspaceRepositoryProvider);
    final ws = await repo.getById(widget.workspaceId!);
    if (ws == null || !mounted) return;
    setState(() {
      _editing = ws;
      _storageKind = ws.storageKind;
      _nameCtrl.text = ws.name;
      _descCtrl.text = ws.description;
      _imageSrcCtrl.text = ws.imageSourcePath;
      _outputCtrl.text = ws.outputPath;
      _notesCtrl.text = ws.notes;
      _providerCtrl.text = ws.preferredModelProvider;
      _modelCtrl.text = ws.preferredModel;
      _rootPaths
        ..clear()
        ..addAll(ws.rootPaths);
    });
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    _imageSrcCtrl.dispose();
    _outputCtrl.dispose();
    _notesCtrl.dispose();
    _providerCtrl.dispose();
    _modelCtrl.dispose();
    super.dispose();
  }

  /// In edit mode the platform is fixed; in create mode it is auto-detected
  /// from the current execution environment (desktop host or remote PC worker
  /// → PC, otherwise Android).
  WorkspacePlatformKind _resolvePlatformKind() {
    if (_editing != null) return _editing!.platformKind;
    final hasTarget = ref.read(chatProvider).targetDeviceId != null;
    final desktopReachable = DesktopToolExecutor.isSupported || hasTarget;
    return currentExecutionKind(desktopReachable: desktopReachable);
  }

  Future<void> _addRoot() async {
    final l10n = AppLocalizations.of(context)!;
    if (_rootPaths.length >= 8) {
      ref.notify.warning(l10n.workspaceFormRootPaths);
      return;
    }
    final picked = await FilePicker.platform.getDirectoryPath();
    if (picked == null || picked.isEmpty) return;
    if (_rootPaths.contains(picked)) return;
    setState(() => _rootPaths.add(picked));
  }

  Future<void> _pickPath(TextEditingController ctrl) async {
    final picked = await FilePicker.platform.getDirectoryPath();
    if (picked == null || picked.isEmpty) return;
    ctrl.text = picked;
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context)!;
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      ref.notify.warning(l10n.workspaceFormNameRequired);
      return;
    }
    setState(() => _saving = true);
    try {
      final notifier = ref.read(workspaceNotifierProvider.notifier);
      if (_editing != null) {
        await notifier.update(_editing!.copyWith(
          name: name,
          description: _descCtrl.text.trim(),
          rootPaths: List.unmodifiable(_rootPaths),
          imageSourcePath: _imageSrcCtrl.text.trim(),
          outputPath: _outputCtrl.text.trim(),
          notes: _notesCtrl.text.trim(),
          preferredModelProvider: _providerCtrl.text.trim(),
          preferredModel: _modelCtrl.text.trim(),
        ));
      } else {
        await notifier.create(
          name: name,
          description: _descCtrl.text.trim(),
          rootPaths: List.unmodifiable(_rootPaths),
          imageSourcePath: _imageSrcCtrl.text.trim(),
          outputPath: _outputCtrl.text.trim(),
          notes: _notesCtrl.text.trim(),
          preferredModelProvider: _providerCtrl.text.trim(),
          preferredModel: _modelCtrl.text.trim(),
          platformKind: _resolvePlatformKind(),
          storageKind: _storageKind,
        );
      }
      if (!mounted) return;
      ref.notify.success(l10n.workspaceFormSaved);
      Navigator.of(context).pop();
    } on WorkspaceValidationError catch (e) {
      ref.notify.error(e.message);
    } on Object catch (e) {
      ref.notify.error(e.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isEdit = widget.workspaceId != null;
    final platformKind = _resolvePlatformKind();

    return Scaffold(
      appBar: AppBar(
        title: Text(isEdit
            ? l10n.workspaceFormTitleEdit
            : l10n.workspaceFormTitleNew),
        actions: [
          TextButton(
            onPressed: _saving ? null : _save,
            child: Text(l10n.commonSave),
          ),
        ],
      ),
      body: ResponsiveCenter(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            _PrimaryCard(
              nameCtrl: _nameCtrl,
              platformKind: platformKind,
              storageKind: _storageKind,
              storageLocked: isEdit,
              onStorageChanged: (k) => setState(() => _storageKind = k),
            ),
            const SizedBox(height: AppSpacing.md),
            _RootSection(
              platformKind: platformKind,
              rootPaths: _rootPaths,
              onAdd: _addRoot,
              onRemove: (p) => setState(() => _rootPaths.remove(p)),
            ),
            const SizedBox(height: AppSpacing.md),
            _AdvancedSection(
              descCtrl: _descCtrl,
              notesCtrl: _notesCtrl,
              imageSrcCtrl: _imageSrcCtrl,
              outputCtrl: _outputCtrl,
              providerCtrl: _providerCtrl,
              modelCtrl: _modelCtrl,
              onPickImageSrc: () => _pickPath(_imageSrcCtrl),
              onPickOutput: () => _pickPath(_outputCtrl),
            ),
            const SizedBox(height: AppSpacing.xxl),
          ],
        ),
      ),
    );
  }
}

// ─── Primary card ───────────────────────────────────────────────────────────

/// Name + read-only platform badge + storage tier selector.
class _PrimaryCard extends StatelessWidget {
  const _PrimaryCard({
    required this.nameCtrl,
    required this.platformKind,
    required this.storageKind,
    required this.storageLocked,
    required this.onStorageChanged,
  });

  final TextEditingController nameCtrl;
  final WorkspacePlatformKind platformKind;
  final WorkspaceStorageKind storageKind;
  final bool storageLocked;
  final ValueChanged<WorkspaceStorageKind> onStorageChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: nameCtrl,
            decoration: InputDecoration(
              labelText: l10n.workspaceFormName,
              hintText: l10n.workspaceFormNameHint,
              border: const OutlineInputBorder(),
            ),
            maxLength: 64,
          ),
          const SizedBox(height: AppSpacing.sm),
          // Platform badge — auto-detected on create, immutable thereafter.
          Row(
            children: [
              Text(
                '${l10n.workspaceFormPlatformLabel}:',
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(width: AppSpacing.sm),
              Chip(
                visualDensity: VisualDensity.compact,
                avatar: Icon(
                  platformKind.isPc ? Icons.computer : Icons.smartphone,
                  size: 18,
                ),
                label: Text(platformKind.isPc
                    ? l10n.workspacePlatformPc
                    : l10n.workspacePlatformAndroid),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          // Storage selector.
          Text(
            l10n.workspaceFormStorageLabel,
            style: theme.textTheme.titleSmall,
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            children: [
              ChoiceChip(
                label: Text(l10n.workspaceStorageLocal),
                selected: storageKind == WorkspaceStorageKind.local,
                onSelected: storageLocked
                    ? null
                    : (_) => onStorageChanged(WorkspaceStorageKind.local),
              ),
              // Cloud is planned — kept visible but always disabled.
              ChoiceChip(
                label: Text(l10n.workspaceStorageCloud),
                selected: storageKind == WorkspaceStorageKind.cloud,
                onSelected: null,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            l10n.workspaceFormStorageCloudComingSoon,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Root-folder section ─────────────────────────────────────────────────────

/// PC: interactive folder list + add button.
/// Android: informational note (root is app-managed, auto-provisioned).
class _RootSection extends StatelessWidget {
  const _RootSection({
    required this.platformKind,
    required this.rootPaths,
    required this.onAdd,
    required this.onRemove,
  });

  final WorkspacePlatformKind platformKind;
  final List<String> rootPaths;
  final VoidCallback onAdd;
  final ValueChanged<String> onRemove;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    if (platformKind.isAndroid) {
      return AppCard(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Row(
          children: [
            Icon(Icons.info_outline,
                size: 20, color: theme.colorScheme.onSurfaceVariant),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                l10n.workspaceFormAndroidRootInfo,
                style: theme.textTheme.bodySmall,
              ),
            ),
          ],
        ),
      );
    }

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.workspaceFormRootPaths,
              style: theme.textTheme.titleSmall),
          const SizedBox(height: AppSpacing.sm),
          ...rootPaths.map(
            (path) => ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.folder_outlined),
              title:
                  Text(path, maxLines: 1, overflow: TextOverflow.ellipsis),
              trailing: IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => onRemove(path),
              ),
            ),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              onPressed: rootPaths.length >= 8 ? null : onAdd,
              icon: const Icon(Icons.add),
              label: Text(l10n.workspaceFormAddRoot),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Advanced section ────────────────────────────────────────────────────────

/// Collapsed [ExpansionTile] grouping description, notes, asset/output dirs
/// and the preferred model override.  Hidden by default to reduce cognitive
/// load for users who only need a name + root folder.
class _AdvancedSection extends StatelessWidget {
  const _AdvancedSection({
    required this.descCtrl,
    required this.notesCtrl,
    required this.imageSrcCtrl,
    required this.outputCtrl,
    required this.providerCtrl,
    required this.modelCtrl,
    required this.onPickImageSrc,
    required this.onPickOutput,
  });

  final TextEditingController descCtrl;
  final TextEditingController notesCtrl;
  final TextEditingController imageSrcCtrl;
  final TextEditingController outputCtrl;
  final TextEditingController providerCtrl;
  final TextEditingController modelCtrl;
  final VoidCallback onPickImageSrc;
  final VoidCallback onPickOutput;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return AppCard(
      padding: EdgeInsets.zero,
      child: Theme(
        // Remove the default divider so the tile blends with AppCard.
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding:
              const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          childrenPadding: const EdgeInsets.fromLTRB(
              AppSpacing.lg, 0, AppSpacing.lg, AppSpacing.lg),
          title: Text(l10n.workspaceFormAdvanced),
          children: [
            TextField(
              controller: descCtrl,
              decoration: InputDecoration(
                labelText: l10n.workspaceFormDescription,
                hintText: l10n.workspaceFormDescriptionHint,
                border: const OutlineInputBorder(),
              ),
              maxLength: 512,
              maxLines: 2,
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: notesCtrl,
              decoration: InputDecoration(
                labelText: l10n.workspaceFormNotes,
                hintText: l10n.workspaceFormNotesHint,
                border: const OutlineInputBorder(),
              ),
              maxLines: 4,
              maxLength: 4096,
            ),
            const SizedBox(height: AppSpacing.md),
            _PathField(
              controller: imageSrcCtrl,
              label: l10n.workspaceFormImageSourcePath,
              onPick: onPickImageSrc,
            ),
            const SizedBox(height: AppSpacing.md),
            _PathField(
              controller: outputCtrl,
              label: l10n.workspaceFormOutputPath,
              onPick: onPickOutput,
            ),
            const SizedBox(height: AppSpacing.md),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(l10n.workspaceFormPreferredModel,
                  style: Theme.of(context).textTheme.titleSmall),
            ),
            const SizedBox(height: AppSpacing.sm),
            TextField(
              controller: providerCtrl,
              decoration: InputDecoration(
                labelText: l10n.workspaceFormProvider,
                border: const OutlineInputBorder(),
              ),
              maxLength: 64,
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: modelCtrl,
              decoration: InputDecoration(
                labelText: l10n.workspaceFormModel,
                border: const OutlineInputBorder(),
              ),
              maxLength: 200,
            ),
          ],
        ),
      ),
    );
  }
}

class _PathField extends StatelessWidget {
  const _PathField({
    required this.controller,
    required this.label,
    required this.onPick,
  });

  final TextEditingController controller;
  final String label;
  final VoidCallback onPick;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: controller,
            decoration: InputDecoration(
              labelText: label,
              border: const OutlineInputBorder(),
            ),
            maxLength: 512,
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        IconButton(
          icon: const Icon(Icons.folder_open_outlined),
          onPressed: onPick,
        ),
      ],
    );
  }
}
