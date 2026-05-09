import 'package:flutter/material.dart';

import '../../../../core/theme/app_animation.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_markdown.dart';
import '../../../../l10n/app_localizations.dart';

enum _SkillBodyEditorMode { source, preview }

/// Markdown-aware editor for Skill instruction bodies.
///
/// Source mode stays the default so save/import semantics remain unchanged;
/// preview mode renders the same raw controller text with [AppMarkdown].
class SkillBodyEditor extends StatefulWidget {
  const SkillBodyEditor({super.key, required this.controller});

  final TextEditingController controller;

  @override
  State<SkillBodyEditor> createState() => _SkillBodyEditorState();
}

class _SkillBodyEditorState extends State<SkillBodyEditor> {
  _SkillBodyEditorMode _mode = _SkillBodyEditorMode.source;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_handleTextChanged);
  }

  @override
  void didUpdateWidget(SkillBodyEditor oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_handleTextChanged);
      widget.controller.addListener(_handleTextChanged);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_handleTextChanged);
    super.dispose();
  }

  void _handleTextChanged() {
    if (_mode == _SkillBodyEditorMode.preview && mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Text(
                l10n.skillsSkillBody,
                style: theme.textTheme.labelMedium,
              ),
            ),
            SegmentedButton<_SkillBodyEditorMode>(
              showSelectedIcon: false,
              style: SegmentedButton.styleFrom(
                visualDensity: VisualDensity.compact,
              ),
              segments: [
                ButtonSegment(
                  value: _SkillBodyEditorMode.source,
                  icon: const Icon(Icons.code_rounded, size: 16),
                  label: Text(l10n.skillsSkillBodySourceMode),
                ),
                ButtonSegment(
                  value: _SkillBodyEditorMode.preview,
                  icon: const Icon(Icons.visibility_rounded, size: 16),
                  label: Text(l10n.skillsSkillBodyPreviewMode),
                ),
              ],
              selected: {_mode},
              onSelectionChanged: (selection) {
                setState(() => _mode = selection.first);
              },
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        AnimatedSwitcher(
          duration: AppDuration.fast,
          switchInCurve: AppCurves.standard,
          switchOutCurve: AppCurves.emphasized,
          child: _mode == _SkillBodyEditorMode.source
              ? TextField(
                  key: const ValueKey('skill-body-source'),
                  controller: widget.controller,
                  maxLines: 12,
                  decoration: InputDecoration(
                    hintText: l10n.skillsSkillBodyHint,
                    border: const OutlineInputBorder(),
                  ),
                  style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
                )
              : _PreviewPane(
                  key: const ValueKey('skill-body-preview'),
                  markdown: widget.controller.text,
                  emptyText: l10n.skillsSkillBodyPreviewEmpty,
                  colorScheme: colorScheme,
                  theme: theme,
                ),
        ),
      ],
    );
  }
}

class _PreviewPane extends StatelessWidget {
  const _PreviewPane({
    super.key,
    required this.markdown,
    required this.emptyText,
    required this.colorScheme,
    required this.theme,
  });

  final String markdown;
  final String emptyText;
  final ColorScheme colorScheme;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    final trimmed = markdown.trim();
    return Container(
      constraints: const BoxConstraints(minHeight: 276),
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppRadius.xs),
        border: Border.all(color: colorScheme.outline),
      ),
      child: trimmed.isEmpty
          ? Center(
              child: Text(
                emptyText,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            )
          : SelectionArea(
              child: AppMarkdown(
                data: markdown,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurface,
                  height: 1.5,
                ),
              ),
            ),
    );
  }
}
