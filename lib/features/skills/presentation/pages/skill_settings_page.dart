import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/notifications/app_notifier.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../marketplace/presentation/marketplace_notifier.dart';
import '../../../skills/domain/skill_file_info.dart';
import '../../../skills/domain/user_skill.dart';
import '../../data/skill_repository.dart';
import '../skill_notifier.dart';
import '../widgets/skill_body_editor.dart';
import '../../../../core/responsive/responsive_center.dart';

class SkillSettingsPage extends ConsumerStatefulWidget {
  const SkillSettingsPage({super.key});

  @override
  ConsumerState<SkillSettingsPage> createState() => _SkillSettingsPageState();
}

class _SkillSettingsPageState extends ConsumerState<SkillSettingsPage> {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final state = ref.watch(skillNotifierProvider);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(l10n.skillsSettingsTitle),
        actions: [
          IconButton(
            icon: const Icon(Icons.storefront_rounded),
            tooltip: l10n.marketplaceBrowseMarket,
            onPressed: () =>
                context.push(AppConstants.marketplacePath, extra: 'SKILL'),
          ),
          IconButton(
            icon: const Icon(Icons.upload_file_rounded),
            tooltip: l10n.skillsImportSkillMd,
            onPressed: () => _showImportDialog(context),
          ),
          IconButton(
            icon: const Icon(Icons.add_rounded),
            tooltip: l10n.skillsAddSkill,
            onPressed: () => _showCreateDialog(context),
          ),
        ],
      ),
      body: ResponsiveCenter(
        child: switch (state) {
          SkillLoading() => const Center(child: CircularProgressIndicator()),
          SkillError(:final message) => _ErrorView(
            message: message,
            onRetry: () => ref.read(skillNotifierProvider.notifier).load(),
          ),
          SkillLoaded(:final skills) =>
            skills.isEmpty
                ? _EmptyView(onAdd: () => _showCreateDialog(context))
                : _SkillList(skills: skills),
        },
      ),
    );
  }

  // ── Create dialog ─────────────────────────────────────────────────────────

  Future<void> _showCreateDialog(
    BuildContext context, {
    String initialName = '',
    String initialDescription = '',
    String initialBody = '',
    String initialLicense = '',
    String initialCompatibility = '',
  }) async {
    final l10n = AppLocalizations.of(context)!;
    final nameCtrl = TextEditingController(text: initialName);
    final descCtrl = TextEditingController(text: initialDescription);
    final bodyCtrl = TextEditingController(text: initialBody);
    final licenseCtrl = TextEditingController(text: initialLicense);
    final compatCtrl = TextEditingController(text: initialCompatibility);
    final allowedToolsCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final pendingFiles = <Map<String, String>>[];
    final deletedFilenames = <String>{};

    try {
      final confirmed = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          fullscreenDialog: true,
          builder: (ctx) => _SkillFormPage(
            title: l10n.skillsAddSkill,
            confirmLabel: l10n.commonConfirm,
            nameCtrl: nameCtrl,
            descCtrl: descCtrl,
            bodyCtrl: bodyCtrl,
            licenseCtrl: licenseCtrl,
            compatCtrl: compatCtrl,
            allowedToolsCtrl: allowedToolsCtrl,
            formKey: formKey,
            nameEnabled: initialName.isEmpty,
            pendingFiles: pendingFiles,
            existingFiles: const [],
            deletedFilenames: deletedFilenames,
            isCreate: true,
          ),
        ),
      );

      if (confirmed == true && context.mounted) {
        final error = await ref
            .read(skillNotifierProvider.notifier)
            .create(
              name: nameCtrl.text.trim(),
              description: descCtrl.text.trim(),
              body: bodyCtrl.text,
              license: licenseCtrl.text.trim().isEmpty
                  ? null
                  : licenseCtrl.text.trim(),
              compatibility: compatCtrl.text.trim().isEmpty
                  ? null
                  : compatCtrl.text.trim(),
              files: pendingFiles.isEmpty ? null : pendingFiles,
            );
        if (error != null && context.mounted) {
          _showNotification(error, isError: true);
        }
      }
    } finally {
      nameCtrl.dispose();
      descCtrl.dispose();
      bodyCtrl.dispose();
      licenseCtrl.dispose();
      compatCtrl.dispose();
      allowedToolsCtrl.dispose();
    }
  }

  // ── Import SKILL.md dialog ────────────────────────────────────────────────

  Future<void> _showImportDialog(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final textCtrl = TextEditingController();

    try {
      final confirmed = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          fullscreenDialog: true,
          builder: (ctx) => Scaffold(
            appBar: AppBar(
              title: Text(l10n.skillsImportSkillMd),
              leading: IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(ctx, false),
              ),
            ),
            body: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.skillsImportSkillMdHint,
                    style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(ctx).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: TextField(
                      controller: textCtrl,
                      maxLines: null,
                      expands: true,
                      textAlignVertical: TextAlignVertical.top,
                      decoration: InputDecoration(
                        hintText:
                            '---\nname: my-skill\ndescription: ...\nlicense: MIT\n---\n\n# My Skill\n...',
                        border: const OutlineInputBorder(),
                      ),
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 12,
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),
                  SizedBox(
                    width: double.infinity,
                    child: SafeArea(
                      child: FilledButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        child: Text(l10n.commonConfirm),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      if (confirmed == true && context.mounted) {
        final content = textCtrl.text.trim();
        if (content.isEmpty) return;

        final parsed = _parseSkillMd(content);
        if (parsed == null) {
          _showNotification(l10n.skillsImportInvalidFormat, isError: true);
          return;
        }

        if (context.mounted) {
          await _showCreateDialog(
            context,
            initialName: parsed.name,
            initialDescription: parsed.description,
            initialBody: parsed.body,
            initialLicense: parsed.license ?? '',
            initialCompatibility: parsed.compatibility ?? '',
          );
        }
      }
    } finally {
      textCtrl.dispose();
    }
  }

  // ── SKILL.md parser (per spec: YAML frontmatter + Markdown body) ──────────

  _ParsedSkill? _parseSkillMd(String content) {
    final pattern = RegExp(r'^---\s*\n(.*?)\n---\s*\n?(.*)', dotAll: true);
    final match = pattern.firstMatch(content);
    if (match == null) return null;

    final frontmatter = match.group(1)!;
    final body = match.group(2)!.trim();

    String name = '';
    String description = '';
    String? license;
    String? compatibility;

    for (final line in frontmatter.split('\n')) {
      final kv = RegExp(r'^([\w-]+):\s*(.+)$').firstMatch(line.trim());
      if (kv == null) continue;
      final key = kv.group(1)!;
      final raw = kv.group(2)!.trim();
      final value =
          (raw.length >= 2 &&
              ((raw.startsWith('"') && raw.endsWith('"')) ||
                  (raw.startsWith("'") && raw.endsWith("'"))))
          ? raw.substring(1, raw.length - 1)
          : raw;
      switch (key) {
        case 'name':
          name = value;
        case 'description':
          description = value;
        case 'license':
          license = value;
        case 'compatibility':
          compatibility = value;
      }
    }

    if (name.isEmpty || description.isEmpty) return null;
    return _ParsedSkill(
      name: name,
      description: description,
      body: body,
      license: license,
      compatibility: compatibility,
    );
  }

  void _showNotification(String message, {bool isError = false}) {
    if (isError) {
      ref.notify.error(message);
    } else {
      ref.notify.success(message);
    }
  }
}

// ---------------------------------------------------------------------------
// Shared SkillForm page (create and edit)
// ---------------------------------------------------------------------------

class _SkillFormPage extends StatefulWidget {
  const _SkillFormPage({
    required this.title,
    required this.confirmLabel,
    required this.nameCtrl,
    required this.descCtrl,
    required this.bodyCtrl,
    required this.licenseCtrl,
    required this.compatCtrl,
    required this.allowedToolsCtrl,
    required this.formKey,
    required this.nameEnabled,
    required this.pendingFiles,
    required this.existingFiles,
    required this.deletedFilenames,
    required this.isCreate,
    this.skillId,
    this.skillName,
    this.metadata,
  });

  final String title;
  final String confirmLabel;
  final TextEditingController nameCtrl;
  final TextEditingController descCtrl;
  final TextEditingController bodyCtrl;
  final TextEditingController licenseCtrl;
  final TextEditingController compatCtrl;
  final TextEditingController allowedToolsCtrl;
  final GlobalKey<FormState> formKey;
  final bool nameEnabled;
  final List<Map<String, String>> pendingFiles;
  final List<SkillFileInfo> existingFiles;
  final Set<String> deletedFilenames;
  final bool isCreate;
  final String? skillId;
  final String? skillName;
  final Map<String, dynamic>? metadata;

  @override
  State<_SkillFormPage> createState() => _SkillFormPageState();
}

class _SkillFormPageState extends State<_SkillFormPage> {
  static final _skillNamePattern = RegExp(r'^[a-z][a-z0-9-]*$');
  bool _showOptional = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.pop(context, false),
        ),
      ),
      body: Form(
        key: widget.formKey,
        child: ListView(
          padding: const EdgeInsets.all(24.0),
          children: [
            // ── Name ──
            TextFormField(
              controller: widget.nameCtrl,
              enabled: widget.nameEnabled,
              decoration: InputDecoration(
                labelText: l10n.skillsSkillName,
                hintText: l10n.skillsSkillNameHint,
                border: const OutlineInputBorder(),
              ),
              validator: (v) {
                if (!widget.nameEnabled) return null;
                if (v == null || v.trim().isEmpty) {
                  return l10n.skillsSkillNameRequired;
                }
                if (!_skillNamePattern.hasMatch(v.trim())) {
                  return l10n.skillsSkillNameInvalid;
                }
                return null;
              },
            ),
            const SizedBox(height: 16),

            // ── Description ──
            TextFormField(
              controller: widget.descCtrl,
              maxLength: 1024,
              decoration: InputDecoration(
                labelText: l10n.skillsSkillDescription,
                hintText: l10n.skillsSkillDescriptionHint,
                counterText: '',
                border: const OutlineInputBorder(),
              ),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? l10n.skillsSkillDescriptionRequired
                  : null,
            ),
            const SizedBox(height: 16),

            // ── Body ──
            SkillBodyEditor(controller: widget.bodyCtrl),
            const SizedBox(height: 24),

            // ── Bundled files section ──
            _FilesSection(
              pendingFiles: widget.pendingFiles,
              existingFiles: widget.existingFiles,
              deletedFilenames: widget.deletedFilenames,
              skillId: widget.skillId,
              isCreate: widget.isCreate,
              onChanged: () => setState(() {}),
            ),
            const SizedBox(height: 24),

            // ── Optional frontmatter (collapsible) ──
            InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () => setState(() => _showOptional = !_showOptional),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    Icon(
                      _showOptional
                          ? Icons.expand_less_rounded
                          : Icons.expand_more_rounded,
                      color: colorScheme.primary,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      l10n.skillsOptionalFields,
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: colorScheme.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (_showOptional) ...[
              const SizedBox(height: 8),
              TextField(
                controller: widget.licenseCtrl,
                decoration: InputDecoration(
                  labelText: l10n.skillsLicense,
                  hintText: l10n.skillsLicenseHint,
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: widget.compatCtrl,
                decoration: InputDecoration(
                  labelText: l10n.skillsCompatibility,
                  hintText: l10n.skillsCompatibilityHint,
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: widget.allowedToolsCtrl,
                decoration: InputDecoration(
                  labelText: l10n.skillsAllowedTools,
                  hintText: l10n.skillsAllowedToolsHint,
                  border: const OutlineInputBorder(),
                ),
              ),
              if (widget.metadata != null && widget.metadata!.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text(l10n.skillsMetadata, style: theme.textTheme.labelMedium),
                const SizedBox(height: 4),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerHighest.withAlpha(100),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: colorScheme.outlineVariant),
                  ),
                  child: Text(
                    widget.metadata!.entries
                        .map((e) => '${e.key}: ${e.value}')
                        .join('\n'),
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ],
            const SizedBox(height: 32),

            SizedBox(
              width: double.infinity,
              child: SafeArea(
                child: FilledButton(
                  onPressed: () {
                    if (widget.formKey.currentState!.validate()) {
                      Navigator.pop(context, true);
                    }
                  },
                  child: Text(widget.confirmLabel),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Files section
// ---------------------------------------------------------------------------

class _FilesSection extends StatefulWidget {
  const _FilesSection({
    required this.pendingFiles,
    required this.existingFiles,
    required this.deletedFilenames,
    required this.isCreate,
    required this.onChanged,
    this.skillId,
  });

  final List<Map<String, String>> pendingFiles;
  final List<SkillFileInfo> existingFiles;
  final Set<String> deletedFilenames;
  final bool isCreate;
  final VoidCallback onChanged;
  final String? skillId;

  @override
  State<_FilesSection> createState() => _FilesSectionState();
}

class _FilesSectionState extends State<_FilesSection> {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final theme = Theme.of(context);

    final visibleExisting = widget.existingFiles
        .where((f) => !widget.deletedFilenames.contains(f.filename))
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.skillsFiles, style: theme.textTheme.labelMedium),
                  const SizedBox(height: 2),
                  Text(
                    l10n.skillsFilesHint,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            TextButton.icon(
              onPressed: () => _addFile(context),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: Text(l10n.skillsAddFile),
            ),
          ],
        ),
        if (visibleExisting.isNotEmpty || widget.pendingFiles.isNotEmpty) ...[
          const SizedBox(height: 8),
          ...visibleExisting.map(
            (f) => _ExistingFileRow(
              file: f,
              skillId: widget.skillId,
              pendingFiles: widget.pendingFiles,
              deletedFilenames: widget.deletedFilenames,
              onDelete: () => setState(() {
                widget.deletedFilenames.add(f.filename);
                widget.onChanged();
              }),
              onEdited: () => setState(() {
                widget.onChanged();
              }),
            ),
          ),
          ...widget.pendingFiles.asMap().entries.map((entry) {
            final idx = entry.key;
            final file = entry.value;
            return _PendingFileRow(
              filename: file['filename']!,
              onEdit: () => _editPendingFile(context, idx),
              onDelete: () => setState(() {
                widget.pendingFiles.removeAt(idx);
                widget.onChanged();
              }),
            );
          }),
        ],
      ],
    );
  }

  Future<void> _addFile(BuildContext context) async {
    final result = await _showFileEditorDialog(context);
    if (result != null && context.mounted) {
      setState(() {
        widget.pendingFiles.add(result);
        widget.onChanged();
      });
    }
  }

  Future<void> _editPendingFile(BuildContext context, int idx) async {
    final existing = widget.pendingFiles[idx];
    final result = await _showFileEditorDialog(
      context,
      initialFilename: existing['filename'],
      initialContent: existing['content'],
      filenameEditable: false,
    );
    if (result != null && context.mounted) {
      setState(() {
        widget.pendingFiles[idx] = result;
        widget.onChanged();
      });
    }
  }

  Future<Map<String, String>?> _showFileEditorDialog(
    BuildContext context, {
    String? initialFilename,
    String? initialContent,
    bool filenameEditable = true,
  }) async {
    final l10n = AppLocalizations.of(context)!;
    final filenameCtrl = TextEditingController(text: initialFilename ?? '');
    final contentCtrl = TextEditingController(text: initialContent ?? '');
    final formKey = GlobalKey<FormState>();

    try {
      final confirmed = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          fullscreenDialog: true,
          builder: (ctx) => Scaffold(
            appBar: AppBar(
              title: Text(
                filenameEditable ? l10n.skillsAddFile : l10n.skillsEditFile,
              ),
              leading: IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(ctx, false),
              ),
            ),
            body: Form(
              key: formKey,
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextFormField(
                      controller: filenameCtrl,
                      enabled: filenameEditable,
                      decoration: InputDecoration(
                        labelText: l10n.skillsFileName,
                        hintText: l10n.skillsFileNameHint,
                        border: const OutlineInputBorder(),
                      ),
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) {
                          return l10n.skillsFileNameRequired;
                        }
                        final t = v.trim();
                        if (t.startsWith('/') || t.contains('..')) {
                          return l10n.skillsFileNameInvalid;
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    Text(
                      l10n.skillsFileContent,
                      style: Theme.of(ctx).textTheme.labelMedium,
                    ),
                    const SizedBox(height: 4),
                    Expanded(
                      child: TextFormField(
                        controller: contentCtrl,
                        maxLines: null,
                        expands: true,
                        textAlignVertical: TextAlignVertical.top,
                        decoration: InputDecoration(
                          hintText: l10n.skillsFileContentHint,
                          border: const OutlineInputBorder(),
                          alignLabelWithHint: true,
                        ),
                        style: const TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 12,
                        ),
                        validator: (v) => (v == null || v.isEmpty)
                            ? l10n.skillsFileContentRequired
                            : null,
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: SafeArea(
                        child: FilledButton(
                          onPressed: () {
                            if (formKey.currentState!.validate()) {
                              Navigator.pop(ctx, true);
                            }
                          },
                          child: Text(l10n.skillsFileSaved),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );

      if (confirmed == true) {
        return {
          'filename': filenameCtrl.text.trim(),
          'content': contentCtrl.text,
        };
      }
      return null;
    } finally {
      filenameCtrl.dispose();
      contentCtrl.dispose();
    }
  }
}

class _PendingFileRow extends StatelessWidget {
  const _PendingFileRow({
    required this.filename,
    required this.onEdit,
    required this.onDelete,
  });

  final String filename;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return ListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      leading: Icon(
        Icons.insert_drive_file_outlined,
        size: 20,
        color: colorScheme.primary,
      ),
      title: Text(
        filename,
        style: const TextStyle(fontFamily: 'monospace', fontSize: 13),
      ),
      subtitle: Text(
        '(pending)',
        style: TextStyle(fontSize: 11, color: colorScheme.onSurfaceVariant),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            icon: const Icon(Icons.edit_outlined, size: 18),
            onPressed: onEdit,
          ),
          IconButton(
            icon: Icon(
              Icons.delete_outline_rounded,
              size: 18,
              color: colorScheme.error,
            ),
            onPressed: onDelete,
          ),
        ],
      ),
    );
  }
}

class _ExistingFileRow extends ConsumerWidget {
  const _ExistingFileRow({
    required this.file,
    required this.onDelete,
    required this.onEdited,
    required this.pendingFiles,
    required this.deletedFilenames,
    this.skillId,
  });

  final SkillFileInfo file;
  final VoidCallback onDelete;
  final VoidCallback onEdited;
  final List<Map<String, String>> pendingFiles;
  final Set<String> deletedFilenames;
  final String? skillId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;

    return ListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      leading: Icon(
        Icons.insert_drive_file_outlined,
        size: 20,
        color: colorScheme.secondary,
      ),
      title: Text(
        file.filename,
        style: const TextStyle(fontFamily: 'monospace', fontSize: 13),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (skillId != null)
            IconButton(
              icon: const Icon(Icons.edit_outlined, size: 18),
              tooltip: l10n.skillsEditFile,
              onPressed: () => _editFile(context, ref, skillId!),
            ),
          IconButton(
            icon: Icon(
              Icons.delete_outline_rounded,
              size: 18,
              color: colorScheme.error,
            ),
            tooltip: l10n.skillsFileDeleteConfirm,
            onPressed: onDelete,
          ),
        ],
      ),
    );
  }

  Future<void> _editFile(
    BuildContext context,
    WidgetRef ref,
    String skillId,
  ) async {
    final repo = ref.read(skillRepositoryProvider);
    String content;
    try {
      content = await repo.getFileContent(
        skillId: skillId,
        filename: file.filename,
      );
    } catch (_) {
      if (context.mounted) {
        ProviderScope.containerOf(context)
            .read(appNotifierProvider.notifier)
            .error(AppLocalizations.of(context)!.commonError);
      }
      return;
    }

    if (!context.mounted) return;
    final contentCtrl = TextEditingController(text: content);
    final formKey = GlobalKey<FormState>();
    final l10n = AppLocalizations.of(context)!;

    final confirmed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (ctx) => Scaffold(
          appBar: AppBar(
            title: Text(
              file.filename,
              style: const TextStyle(fontFamily: 'monospace', fontSize: 14),
            ),
            leading: IconButton(
              icon: const Icon(Icons.close),
              onPressed: () => Navigator.pop(ctx, false),
            ),
          ),
          body: Form(
            key: formKey,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: contentCtrl,
                      maxLines: null,
                      expands: true,
                      textAlignVertical: TextAlignVertical.top,
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                      ),
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 12,
                      ),
                      validator: (v) => (v == null || v.isEmpty)
                          ? l10n.skillsFileContentRequired
                          : null,
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: SafeArea(
                      child: FilledButton(
                        onPressed: () {
                          if (formKey.currentState!.validate()) {
                            Navigator.pop(ctx, true);
                          }
                        },
                        child: Text(l10n.skillsFileSaved),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    if (confirmed == true) {
      // Move existing file to pending (edited) + mark old as deleted
      deletedFilenames.add(file.filename);
      pendingFiles.add({
        'filename': file.filename,
        'content': contentCtrl.text,
      });
      onEdited();
    }
    contentCtrl.dispose();
  }
}

// ---------------------------------------------------------------------------
// Value objects
// ---------------------------------------------------------------------------

class _ParsedSkill {
  const _ParsedSkill({
    required this.name,
    required this.description,
    required this.body,
    this.license,
    this.compatibility,
  });
  final String name;
  final String description;
  final String body;
  final String? license;
  final String? compatibility;
}

// ---------------------------------------------------------------------------
// List & card widgets
// ---------------------------------------------------------------------------

class _SkillList extends ConsumerWidget {
  const _SkillList({required this.skills});
  final List<UserSkill> skills;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: skills.length,
      itemBuilder: (context, index) => _SkillCard(skill: skills[index]),
    );
  }
}

class _SkillCard extends ConsumerWidget {
  const _SkillCard({required this.skill});
  final UserSkill skill;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final theme = Theme.of(context);

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _showEditPage(context, ref),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: skill.enabled
                      ? colorScheme.primaryContainer
                      : colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  Icons.psychology_rounded,
                  color: skill.enabled
                      ? colorScheme.primary
                      : colorScheme.onSurfaceVariant,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            skill.name,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: skill.enabled
                                  ? colorScheme.onSurface
                                  : colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                        if (skill.files.isNotEmpty) ...[
                          const SizedBox(width: 6),
                          _SkillBadge(
                            icon: Icons.attach_file_rounded,
                            label: '${skill.files.length}',
                            tooltip: l10n.skillsFiles,
                            color: colorScheme.secondaryContainer,
                            onColor: colorScheme.onSecondaryContainer,
                          ),
                        ],
                        if (skill.allowedTools != null &&
                            skill.allowedTools!.isNotEmpty) ...[
                          const SizedBox(width: 6),
                          _SkillBadge(
                            icon: Icons.build_circle_outlined,
                            label: l10n.skillsAllowedToolsBadge,
                            tooltip: skill.allowedTools!,
                            color: colorScheme.tertiaryContainer,
                            onColor: colorScheme.onTertiaryContainer,
                          ),
                        ],
                        if (skill.metadata != null &&
                            skill.metadata!.isNotEmpty) ...[
                          const SizedBox(width: 6),
                          _SkillBadge(
                            icon: Icons.settings_outlined,
                            label: l10n.skillsMetadataBadge,
                            tooltip: skill.metadata!.keys.join(', '),
                            color: colorScheme.surfaceContainerHighest,
                            onColor: colorScheme.onSurfaceVariant,
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      skill.description,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              Switch(
                value: skill.enabled,
                onChanged: (value) {
                  ref
                      .read(skillNotifierProvider.notifier)
                      .toggle(skill.id, value);
                },
              ),
              IconButton(
                icon: Icon(
                  Icons.delete_outline_rounded,
                  color: colorScheme.error,
                ),
                tooltip: l10n.skillsDeleteSkill,
                onPressed: () => _confirmDelete(context, ref, l10n),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showEditPage(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context)!;
    final descCtrl = TextEditingController(text: skill.description);
    final bodyCtrl = TextEditingController(text: skill.body);
    final licenseCtrl = TextEditingController(text: skill.license ?? '');
    final compatCtrl = TextEditingController(text: skill.compatibility ?? '');
    final nameCtrl = TextEditingController(text: skill.name);
    final allowedToolsCtrl = TextEditingController(
      text: skill.allowedTools ?? '',
    );
    final formKey = GlobalKey<FormState>();
    final pendingFiles = <Map<String, String>>[];
    final deletedFilenames = <String>{};

    try {
      final confirmed = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          fullscreenDialog: true,
          builder: (ctx) => _SkillFormPage(
            title: l10n.skillsEditSkill,
            confirmLabel: l10n.skillsSave,
            nameCtrl: nameCtrl,
            descCtrl: descCtrl,
            bodyCtrl: bodyCtrl,
            licenseCtrl: licenseCtrl,
            compatCtrl: compatCtrl,
            allowedToolsCtrl: allowedToolsCtrl,
            formKey: formKey,
            nameEnabled: false,
            pendingFiles: pendingFiles,
            existingFiles: skill.files,
            deletedFilenames: deletedFilenames,
            isCreate: false,
            skillId: skill.id,
            skillName: skill.name,
            metadata: skill.metadata,
          ),
        ),
      );

      if (confirmed == true && context.mounted) {
        // --- Determine the files payload for full-replace semantics ---
        // Java API: files=null → keep existing; files=[list] → delete all + recreate
        final hasFileChanges =
            pendingFiles.isNotEmpty || deletedFilenames.isNotEmpty;

        List<Map<String, String>>? filesPayload;
        if (hasFileChanges) {
          // Collect retained existing files (those NOT deleted and NOT
          // already overridden by a pending file with the same name).
          final pendingNames = pendingFiles.map((f) => f['filename']!).toSet();
          final retainedExisting = skill.files
              .where(
                (f) =>
                    !deletedFilenames.contains(f.filename) &&
                    !pendingNames.contains(f.filename),
              )
              .toList();

          // Lazy-load content for retained existing files
          final repo = ref.read(skillRepositoryProvider);
          final loadedExisting = <Map<String, String>>[];
          for (final f in retainedExisting) {
            try {
              final content = await repo.getFileContent(
                skillId: skill.id,
                filename: f.filename,
              );
              loadedExisting.add({'filename': f.filename, 'content': content});
            } catch (_) {
              // Skip files that fail to load — best effort
            }
          }

          filesPayload = [...loadedExisting, ...pendingFiles];
        }

        final allowedToolsText = allowedToolsCtrl.text.trim();

        final error = await ref
            .read(skillNotifierProvider.notifier)
            .update(
              id: skill.id,
              description: descCtrl.text.trim(),
              body: bodyCtrl.text,
              license: licenseCtrl.text.trim().isEmpty
                  ? null
                  : licenseCtrl.text.trim(),
              compatibility: compatCtrl.text.trim().isEmpty
                  ? null
                  : compatCtrl.text.trim(),
              metadata: skill.metadata,
              allowedTools: allowedToolsText.isEmpty ? null : allowedToolsText,
              files: filesPayload,
            );
        if (error != null && context.mounted) {
          ProviderScope.containerOf(
            context,
          ).read(appNotifierProvider.notifier).error(error);
        }
      }
    } finally {
      nameCtrl.dispose();
      descCtrl.dispose();
      bodyCtrl.dispose();
      licenseCtrl.dispose();
      compatCtrl.dispose();
      allowedToolsCtrl.dispose();
    }
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.skillsDeleteConfirm),
        content: Text(l10n.skillsDeleteConfirmBody(skill.name)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.commonCancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              l10n.skillsDeleteConfirmYes,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      await ref.read(skillNotifierProvider.notifier).delete(skill.id);
      // Invalidate the marketplace state so the next visit refetches
      // installed IDs from the server — the item reverts to "not installed".
      ref.invalidate(marketplaceNotifierProvider);
    }
  }
}

class _SkillBadge extends StatelessWidget {
  const _SkillBadge({
    required this.icon,
    required this.label,
    required this.tooltip,
    required this.color,
    required this.onColor,
  });

  final IconData icon;
  final String label;
  final String tooltip;
  final Color color;
  final Color onColor;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 10, color: onColor),
            const SizedBox(width: 3),
            Text(
              label,
              style: Theme.of(
                context,
              ).textTheme.labelSmall?.copyWith(color: onColor, fontSize: 10),
            ),
          ],
        ),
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
    final colorScheme = Theme.of(context).colorScheme;
    final theme = Theme.of(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.psychology_outlined,
              size: 64,
              color: colorScheme.outlineVariant,
            ),
            const SizedBox(height: 16),
            Text(
              l10n.skillsEmptyTitle,
              style: theme.textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              l10n.skillsEmptySubtitle,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: onAdd,
              icon: const Icon(Icons.add_rounded),
              label: Text(l10n.skillsAddSkill),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.error_outline_rounded, size: 48, color: colorScheme.error),
          const SizedBox(height: 12),
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 16),
          OutlinedButton(onPressed: onRetry, child: Text(l10n.commonRetry)),
        ],
      ),
    );
  }
}
