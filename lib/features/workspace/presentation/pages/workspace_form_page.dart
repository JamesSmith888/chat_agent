import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/notifications/app_notifier.dart';
import '../../../../core/responsive/responsive_center.dart';
import '../../../../l10n/app_localizations.dart';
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
          padding: const EdgeInsets.all(16),
          children: [
            TextField(
              controller: _nameCtrl,
              decoration: InputDecoration(
                labelText: l10n.workspaceFormName,
                hintText: l10n.workspaceFormNameHint,
                border: const OutlineInputBorder(),
              ),
              maxLength: 64,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _descCtrl,
              decoration: InputDecoration(
                labelText: l10n.workspaceFormDescription,
                hintText: l10n.workspaceFormDescriptionHint,
                border: const OutlineInputBorder(),
              ),
              maxLength: 512,
              maxLines: 2,
            ),
            const SizedBox(height: 16),
            Text(l10n.workspaceFormRootPaths,
                style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 8),
            ..._rootPaths.map(
              (path) => ListTile(
                dense: true,
                leading: const Icon(Icons.folder_outlined),
                title: Text(path,
                    maxLines: 1, overflow: TextOverflow.ellipsis),
                trailing: IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => setState(() => _rootPaths.remove(path)),
                ),
              ),
            ),
            OutlinedButton.icon(
              onPressed: _rootPaths.length >= 8 ? null : _addRoot,
              icon: const Icon(Icons.add),
              label: Text(l10n.workspaceFormAddRoot),
            ),
            const SizedBox(height: 16),
            _PathField(
              controller: _imageSrcCtrl,
              label: l10n.workspaceFormImageSourcePath,
              onPick: () => _pickPath(_imageSrcCtrl),
            ),
            const SizedBox(height: 12),
            _PathField(
              controller: _outputCtrl,
              label: l10n.workspaceFormOutputPath,
              onPick: () => _pickPath(_outputCtrl),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _notesCtrl,
              decoration: InputDecoration(
                labelText: l10n.workspaceFormNotes,
                hintText: l10n.workspaceFormNotesHint,
                border: const OutlineInputBorder(),
              ),
              maxLines: 4,
              maxLength: 4096,
            ),
            const SizedBox(height: 16),
            Text(l10n.workspaceFormPreferredModel,
                style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 8),
            TextField(
              controller: _providerCtrl,
              decoration: InputDecoration(
                labelText: l10n.workspaceFormProvider,
                border: const OutlineInputBorder(),
              ),
              maxLength: 64,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _modelCtrl,
              decoration: InputDecoration(
                labelText: l10n.workspaceFormModel,
                border: const OutlineInputBorder(),
              ),
              maxLength: 200,
            ),
            const SizedBox(height: 32),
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
        const SizedBox(width: 8),
        IconButton(
          icon: const Icon(Icons.folder_open_outlined),
          onPressed: onPick,
        ),
      ],
    );
  }
}
