import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../skills/domain/user_skill.dart';
import '../skill_notifier.dart';

class SkillSettingsPage extends ConsumerStatefulWidget {
  const SkillSettingsPage({super.key});

  @override
  ConsumerState<SkillSettingsPage> createState() => _SkillSettingsPageState();
}

class _SkillSettingsPageState extends ConsumerState<SkillSettingsPage> {
  static final _skillNamePattern = RegExp(r'^[a-z][a-z0-9-]*$');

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
            onPressed: () => context.push(
                AppConstants.marketplacePath,
                extra: 'SKILL'),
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
      body: switch (state) {
        SkillLoading() => const Center(child: CircularProgressIndicator()),
        SkillError(:final message) => _ErrorView(
            message: message,
            onRetry: () => ref.read(skillNotifierProvider.notifier).load(),
          ),
        SkillLoaded(:final skills) => skills.isEmpty
            ? _EmptyView(onAdd: () => _showCreateDialog(context))
            : _SkillList(skills: skills),
      },
    );
  }

  // ── Create dialog ─────────────────────────────────────────────────────────

  Future<void> _showCreateDialog(
    BuildContext context, {
    String initialName = '',
    String initialDescription = '',
    String initialBody = '',
  }) async {
    final l10n = AppLocalizations.of(context)!;
    final nameCtrl = TextEditingController(text: initialName);
    final descCtrl = TextEditingController(text: initialDescription);
    final bodyCtrl = TextEditingController(text: initialBody);
    final formKey = GlobalKey<FormState>();

    try {
    final confirmed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (ctx) => Scaffold(
          appBar: AppBar(
            title: Text(l10n.skillsAddSkill),
            leading: IconButton(
              icon: const Icon(Icons.close),
              onPressed: () => Navigator.pop(ctx, false),
            ),
          ),
          body: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Form(
              key: formKey,
              child: ListView(
                children: [
                  TextFormField(
                    controller: nameCtrl,
                    enabled: initialName.isEmpty, // immutable after creation
                    decoration: InputDecoration(
                      labelText: l10n.skillsSkillName,
                      hintText: l10n.skillsSkillNameHint,
                      border: const OutlineInputBorder(),
                    ),
                    validator: (v) {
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
                  TextFormField(
                    controller: descCtrl,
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
                  Text(
                    l10n.skillsSkillBody,
                    style: Theme.of(ctx).textTheme.labelMedium,
                  ),
                  const SizedBox(height: 4),
                  TextField(
                    controller: bodyCtrl,
                    maxLines: 12,
                    decoration: InputDecoration(
                      hintText: l10n.skillsSkillBodyHint,
                      border: const OutlineInputBorder(),
                    ),
                    style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
                  ),
                  const SizedBox(height: 16),
                  // Script execution note
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Theme.of(ctx).colorScheme.surfaceContainerHighest.withAlpha(128),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.info_outline_rounded,
                          size: 16,
                          color: Theme.of(ctx).colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            l10n.skillsScriptNotSupported,
                            style: Theme.of(ctx).textTheme.bodySmall?.copyWith(
                                  color: Theme.of(ctx).colorScheme.onSurfaceVariant,
                                ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 32),
                  SizedBox(
                    width: double.infinity,
                    child: SafeArea(
                      child: FilledButton(
                        onPressed: () {
                          if (formKey.currentState!.validate()) {
                            Navigator.pop(ctx, true);
                          }
                        },
                        child: Text(l10n.commonConfirm),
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

    if (confirmed == true && context.mounted) {
      final error = await ref.read(skillNotifierProvider.notifier).create(
            name: nameCtrl.text.trim(),
            description: descCtrl.text.trim(),
            body: bodyCtrl.text,
          );
      if (error != null && context.mounted) {
        _showSnackBar(context, error, isError: true);
      }
    }
    } finally {
      nameCtrl.dispose();
      descCtrl.dispose();
      bodyCtrl.dispose();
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
                          '---\nname: my-skill\ndescription: ...\n---\n\n# My Skill\n...',
                      border: const OutlineInputBorder(),
                    ),
                    style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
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
        _showSnackBar(context, l10n.skillsImportInvalidFormat, isError: true);
        return;
      }

      if (context.mounted) {
        // Pre-populate create dialog with parsed values so user can review
        await _showCreateDialog(
          context,
          initialName: parsed.$1,
          initialDescription: parsed.$2,
          initialBody: parsed.$3,
        );
      }
    }
    } finally {
      textCtrl.dispose();
    }
  }

  // ── SKILL.md parser (per the spec: YAML frontmatter + Markdown body) ──────

  /// Returns (name, description, body) or null if parsing fails.
  (String, String, String)? _parseSkillMd(String content) {
    final pattern = RegExp(r'^---\s*\n(.*?)\n---\s*\n?(.*)', dotAll: true);
    final match = pattern.firstMatch(content);
    if (match == null) return null;

    final frontmatter = match.group(1)!;
    final body = match.group(2)!.trim();

    String name = '';
    String description = '';
    for (final line in frontmatter.split('\n')) {
      final kv = RegExp(r'^(\w[\w-]*):\s*(.+)$').firstMatch(line.trim());
      if (kv == null) continue;
      final key = kv.group(1)!;
      final raw = kv.group(2)!.trim();
      final value = (raw.length >= 2 &&
              ((raw.startsWith('"') && raw.endsWith('"')) ||
                  (raw.startsWith("'") && raw.endsWith("'"))))
          ? raw.substring(1, raw.length - 1)
          : raw;
      if (key == 'name') name = value;
      if (key == 'description') description = value;
    }

    if (name.isEmpty || description.isEmpty) return null;
    return (name, description, body);
  }

  void _showSnackBar(BuildContext context, String message,
      {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor:
            isError ? Theme.of(context).colorScheme.error : null,
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Sub-widgets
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
        onTap: () => _showEditDialog(context, ref),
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
                    Text(
                      skill.name,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: skill.enabled
                            ? colorScheme.onSurface
                            : colorScheme.onSurfaceVariant,
                      ),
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
                  ref.read(skillNotifierProvider.notifier).toggle(skill.id, value);
                },
              ),
              IconButton(
                icon: Icon(Icons.delete_outline_rounded,
                    color: colorScheme.error),
                tooltip: l10n.skillsDeleteSkill,
                onPressed: () => _confirmDelete(context, ref, l10n),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showEditDialog(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context)!;
    final descCtrl = TextEditingController(text: skill.description);
    final bodyCtrl = TextEditingController(text: skill.body);
    final formKey = GlobalKey<FormState>();

    try {
    final confirmed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (ctx) => Scaffold(
          appBar: AppBar(
            title: Text(l10n.skillsEditSkill),
            leading: IconButton(
              icon: const Icon(Icons.close),
              onPressed: () => Navigator.pop(ctx, false),
            ),
          ),
          body: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Form(
              key: formKey,
              child: ListView(
                children: [
                  // Name is read-only after creation
                  InputDecorator(
                    decoration: InputDecoration(
                      labelText: l10n.skillsSkillName,
                      enabled: false,
                      border: const OutlineInputBorder(),
                    ),
                    child: Text(
                      skill.name,
                      style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(
                            color: Theme.of(ctx).colorScheme.onSurfaceVariant,
                          ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: descCtrl,
                    maxLength: 1024,
                    decoration: InputDecoration(
                      labelText: l10n.skillsSkillDescription,
                      counterText: '',
                      border: const OutlineInputBorder(),
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? l10n.skillsSkillDescriptionRequired
                        : null,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    l10n.skillsSkillBody,
                    style: Theme.of(ctx).textTheme.labelMedium,
                  ),
                  const SizedBox(height: 4),
                  TextField(
                    controller: bodyCtrl,
                    maxLines: 12,
                    decoration: InputDecoration(
                      hintText: l10n.skillsSkillBodyHint,
                      border: const OutlineInputBorder(),
                    ),
                    style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Theme.of(ctx)
                          .colorScheme
                          .surfaceContainerHighest
                          .withAlpha(128),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.info_outline_rounded,
                          size: 16,
                          color: Theme.of(ctx).colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            l10n.skillsScriptNotSupported,
                            style: Theme.of(ctx).textTheme.bodySmall?.copyWith(
                                  color: Theme.of(ctx)
                                      .colorScheme
                                      .onSurfaceVariant,
                                ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 32),
                  SizedBox(
                    width: double.infinity,
                    child: SafeArea(
                      child: FilledButton(
                        onPressed: () {
                          if (formKey.currentState!.validate()) {
                            Navigator.pop(ctx, true);
                          }
                        },
                        child: Text(l10n.skillsSave),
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

    if (confirmed == true && context.mounted) {
      final error = await ref.read(skillNotifierProvider.notifier).update(
            id: skill.id,
            description: descCtrl.text.trim(),
            body: bodyCtrl.text,
          );
      if (error != null && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    }
    } finally {
      descCtrl.dispose();
      bodyCtrl.dispose();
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
    }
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
            Icon(Icons.psychology_outlined,
                size: 64, color: colorScheme.outlineVariant),
            const SizedBox(height: 16),
            Text(
              l10n.skillsEmptyTitle,
              style: theme.textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              l10n.skillsEmptySubtitle,
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: colorScheme.onSurfaceVariant),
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
          Icon(Icons.error_outline_rounded,
              size: 48, color: colorScheme.error),
          const SizedBox(height: 12),
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 16),
          OutlinedButton(onPressed: onRetry, child: Text(l10n.commonRetry)),
        ],
      ),
    );
  }
}
