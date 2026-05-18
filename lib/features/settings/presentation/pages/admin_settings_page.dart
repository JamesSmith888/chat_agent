import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/notifications/app_notifier.dart';
import '../../../../core/responsive/breakpoints.dart';
import '../../../../core/responsive/responsive_center.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../l10n/app_localizations.dart';
import '../../data/system_settings_repository.dart';

/// Loads all system settings from the Java admin endpoint.
final _systemSettingsProvider =
    FutureProvider<List<SystemSettingItem>>((ref) async {
  return ref.watch(systemSettingsRepositoryProvider).listAll();
});

/// Admin-only page for managing global system settings (Tier 2 runtime knobs).
///
/// Settings are grouped by ``category`` and rendered with type-aware editors:
/// - **int / float**: text field with numeric keyboard
/// - **bool**: switch
/// - **enum**: dropdown
/// - **string**: text field
class AdminSettingsPage extends ConsumerStatefulWidget {
  const AdminSettingsPage({super.key});

  @override
  ConsumerState<AdminSettingsPage> createState() => _AdminSettingsPageState();
}

class _AdminSettingsPageState extends ConsumerState<AdminSettingsPage> {
  /// Tracks pending edits: key → new value string.
  final _edits = <String, String>{};
  bool _saving = false;

  // ── Category display order ───────────────────────────────────────────────
  static const _categoryOrder = [
    'agent_loop',
    'tools',
    'plan',
    'draft',
    'approval',
    'checkpoint',
    'subagent',
    'context',
  ];

  /// Localised category label; falls back to the raw category string.
  static String _categoryLabel(AppLocalizations l10n, String category) {
    return switch (category) {
      'agent_loop'  => l10n.adminCatAgentLoop,
      'tools'       => l10n.adminCatTools,
      'plan'        => l10n.adminCatPlan,
      'draft'       => l10n.adminCatDraft,
      'approval'    => l10n.adminCatApproval,
      'checkpoint'  => l10n.adminCatCheckpoint,
      'subagent'    => l10n.adminCatSubagent,
      'context'     => l10n.adminCatContext,
      _             => category,
    };
  }

  /// Localised display name for a setting key.
  static String _settingName(AppLocalizations l10n, String key) {
    return switch (key) {
      'max_tool_rounds'                      => l10n.adminKeyMaxToolRounds,
      'non_plan_max_tool_rounds'             => l10n.adminKeyNonPlanMaxToolRounds,
      'web_search_max_concurrent'            => l10n.adminKeyWebSearchMaxConcurrent,
      'tool_deny_rules'                      => l10n.adminKeyToolDenyRules,
      'skill_context_tool_narrowing_enabled' => l10n.adminKeySkillContextToolNarrowingEnabled,
      'tool_output_compression_enabled'      => l10n.adminKeyToolOutputCompressionEnabled,
      'tool_output_compression_level'        => l10n.adminKeyToolOutputCompressionLevel,
      'plan_step_failed_action'              => l10n.adminKeyPlanStepFailedAction,
      'plan_step_tool_budget_simple'         => l10n.adminKeyPlanStepToolBudgetSimple,
      'plan_step_tool_budget_medium'         => l10n.adminKeyPlanStepToolBudgetMedium,
      'plan_step_tool_budget_complex'        => l10n.adminKeyPlanStepToolBudgetComplex,
      'plan_end_state_eval_enabled'          => l10n.adminKeyPlanEndStateEvalEnabled,
      'draft_max_continuations'              => l10n.adminKeyDraftMaxContinuations,
      'default_approval_mode'                => l10n.adminKeyDefaultApprovalMode,
      'hitl_pending_ttl_seconds'             => l10n.adminKeyHitlPendingTtlSeconds,
      'checkpoint_ttl_hours'                 => l10n.adminKeyCheckpointTtlHours,
      'subagent_enabled'                     => l10n.adminKeySubagentEnabled,
      'subagent_max_iterations'              => l10n.adminKeySubagentMaxIterations,
      'subagent_timeout_seconds'             => l10n.adminKeySubagentTimeoutSeconds,
      'context_window_slide_threshold'       => l10n.adminKeyContextWindowSlideThreshold,
      'context_window_critical_threshold'    => l10n.adminKeyContextWindowCriticalThreshold,
      _ => _humanizeKey(key),
    };
  }

  /// Localised description for a setting key; falls back to DB description.
  static String _settingDesc(AppLocalizations l10n, String key, String dbDesc) {
    return switch (key) {
      'max_tool_rounds'                      => l10n.adminDescMaxToolRounds,
      'non_plan_max_tool_rounds'             => l10n.adminDescNonPlanMaxToolRounds,
      'web_search_max_concurrent'            => l10n.adminDescWebSearchMaxConcurrent,
      'tool_deny_rules'                      => l10n.adminDescToolDenyRules,
      'skill_context_tool_narrowing_enabled' => l10n.adminDescSkillContextToolNarrowingEnabled,
      'tool_output_compression_enabled'      => l10n.adminDescToolOutputCompressionEnabled,
      'tool_output_compression_level'        => l10n.adminDescToolOutputCompressionLevel,
      'plan_step_failed_action'              => l10n.adminDescPlanStepFailedAction,
      'plan_step_tool_budget_simple'         => l10n.adminDescPlanStepToolBudgetSimple,
      'plan_step_tool_budget_medium'         => l10n.adminDescPlanStepToolBudgetMedium,
      'plan_step_tool_budget_complex'        => l10n.adminDescPlanStepToolBudgetComplex,
      'plan_end_state_eval_enabled'          => l10n.adminDescPlanEndStateEvalEnabled,
      'draft_max_continuations'              => l10n.adminDescDraftMaxContinuations,
      'default_approval_mode'                => l10n.adminDescDefaultApprovalMode,
      'hitl_pending_ttl_seconds'             => l10n.adminDescHitlPendingTtlSeconds,
      'checkpoint_ttl_hours'                 => l10n.adminDescCheckpointTtlHours,
      'subagent_enabled'                     => l10n.adminDescSubagentEnabled,
      'subagent_max_iterations'              => l10n.adminDescSubagentMaxIterations,
      'subagent_timeout_seconds'             => l10n.adminDescSubagentTimeoutSeconds,
      'context_window_slide_threshold'       => l10n.adminDescContextWindowSlideThreshold,
      'context_window_critical_threshold'    => l10n.adminDescContextWindowCriticalThreshold,
      _ => dbDesc,
    };
  }

  /// Localised detailed help text for a setting key; returns null for unknown.
  static String? _settingHelp(AppLocalizations l10n, String key) {
    return switch (key) {
      'max_tool_rounds'                      => l10n.adminHelpMaxToolRounds,
      'non_plan_max_tool_rounds'             => l10n.adminHelpNonPlanMaxToolRounds,
      'web_search_max_concurrent'            => l10n.adminHelpWebSearchMaxConcurrent,
      'tool_deny_rules'                      => l10n.adminHelpToolDenyRules,
      'skill_context_tool_narrowing_enabled' => l10n.adminHelpSkillContextToolNarrowingEnabled,
      'tool_output_compression_enabled'      => l10n.adminHelpToolOutputCompressionEnabled,
      'tool_output_compression_level'        => l10n.adminHelpToolOutputCompressionLevel,
      'plan_step_failed_action'              => l10n.adminHelpPlanStepFailedAction,
      'plan_step_tool_budget_simple'         => l10n.adminHelpPlanStepToolBudgetSimple,
      'plan_step_tool_budget_medium'         => l10n.adminHelpPlanStepToolBudgetMedium,
      'plan_step_tool_budget_complex'        => l10n.adminHelpPlanStepToolBudgetComplex,
      'plan_end_state_eval_enabled'          => l10n.adminHelpPlanEndStateEvalEnabled,
      'draft_max_continuations'              => l10n.adminHelpDraftMaxContinuations,
      'default_approval_mode'                => l10n.adminHelpDefaultApprovalMode,
      'hitl_pending_ttl_seconds'             => l10n.adminHelpHitlPendingTtlSeconds,
      'checkpoint_ttl_hours'                 => l10n.adminHelpCheckpointTtlHours,
      'subagent_enabled'                     => l10n.adminHelpSubagentEnabled,
      'subagent_max_iterations'              => l10n.adminHelpSubagentMaxIterations,
      'subagent_timeout_seconds'             => l10n.adminHelpSubagentTimeoutSeconds,
      'context_window_slide_threshold'       => l10n.adminHelpContextWindowSlideThreshold,
      'context_window_critical_threshold'    => l10n.adminHelpContextWindowCriticalThreshold,
      _ => null,
    };
  }

  /// Shows a help dialog (desktop) or bottom sheet (mobile) for a setting.
  static void _showSettingHelp(
    BuildContext context,
    String title,
    String helpText,
  ) {
    final l10n = AppLocalizations.of(context)!;
    if (isDesktopPlatform) {
      showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(title),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: SingleChildScrollView(
              child: Text(helpText),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(l10n.adminHelpClose),
            ),
          ],
        ),
      );
    } else {
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppSpacing.lg),
          ),
        ),
        builder: (ctx) => DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.5,
          minChildSize: 0.3,
          maxChildSize: 0.85,
          builder: (ctx, scrollController) => Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.lg,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 32,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: AppSpacing.md),
                    decoration: BoxDecoration(
                      color: Theme.of(ctx)
                          .colorScheme
                          .onSurfaceVariant
                          .withValues(alpha: 0.4),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                Text(
                  title,
                  style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                ),
                const SizedBox(height: AppSpacing.md),
                Expanded(
                  child: SingleChildScrollView(
                    controller: scrollController,
                    child: Text(
                      helpText,
                      style: Theme.of(ctx).textTheme.bodyMedium,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }
  }

  // ── Enum value options (must stay in sync with Java SystemSettingService) ─
  static const _enumValues = {
    'tool_output_compression_level': ['off', 'basic', 'aggressive'],
    'plan_step_failed_action': ['abort', 'skip', 'retry_once'],
    'default_approval_mode': ['manual', 'conservative', 'permissive'],
  };

  Future<void> _saveAll() async {
    if (_edits.isEmpty || _saving) return;
    setState(() => _saving = true);
    final l10n = AppLocalizations.of(context)!;
    final repo = ref.read(systemSettingsRepositoryProvider);
    try {
      for (final entry in _edits.entries) {
        await repo.update(entry.key, entry.value);
      }
      // Notify Python agent to re-fetch admin settings immediately and wait
      // before surfacing success. Fire-and-forget created a race where the UI
      // said "saved" while the next chat turn still used Python's stale cache.
      final refreshed = await repo.refreshAgentSettings();
      _edits.clear();
      ref.invalidate(_systemSettingsProvider);
      if (!mounted) return;
      if (refreshed) {
        ref.notify.success(l10n.adminSettingsSaved);
      } else {
        ref.notify.warning(l10n.adminSettingsSavedAgentRefreshFailed);
      }
    } catch (e) {
      if (!mounted) return;
      ref.notify.error(l10n.adminSettingsSaveFailed(e.toString()));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String _effectiveValue(SystemSettingItem item) {
    return _edits[item.key] ?? item.value;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final settingsAsync = ref.watch(_systemSettingsProvider);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.pop(),
        ),
        title: Text(l10n.adminSettingsTitle),
        actions: [
          if (_edits.isNotEmpty)
            TextButton.icon(
              onPressed: _saving ? null : _saveAll,
              icon: _saving
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save_rounded),
              label: Text(l10n.adminSettingsSaveButton),
            ),
        ],
      ),
      body: settingsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Text(
              l10n.adminSettingsLoadError(err.toString()),
              textAlign: TextAlign.center,
            ),
          ),
        ),
        data: (items) {
          // Group by category.
          final grouped = <String, List<SystemSettingItem>>{};
          for (final item in items) {
            grouped.putIfAbsent(item.category, () => []).add(item);
          }

          // Build sections in defined order; unknown categories appended.
          final orderedCategories = [
            ..._categoryOrder.where(grouped.containsKey),
            ...grouped.keys
                .where((k) => !_categoryOrder.contains(k))
                .toList()
              ..sort(),
          ];

          return ResponsiveCenter(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
              itemCount: orderedCategories.length,
              itemBuilder: (context, i) {
                final category = orderedCategories[i];
                final categoryItems = grouped[category]!;
                return _buildCategorySection(
                  context,
                  category,
                  categoryItems,
                  theme,
                  colorScheme,
                );
              },
            ),
          );
        },
      ),
    );
  }

  Widget _buildCategorySection(
    BuildContext context,
    String category,
    List<SystemSettingItem> items,
    ThemeData theme,
    ColorScheme colorScheme,
  ) {
    final l10n = AppLocalizations.of(context)!;
    final label = _categoryLabel(l10n, category);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            AppSpacing.xs,
          ),
          child: Text(
            label,
            style: theme.textTheme.labelLarge?.copyWith(
              color: colorScheme.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        AppCard(
          child: Column(
            children: [
              for (int j = 0; j < items.length; j++) ...[
                if (j > 0) const Divider(indent: 16, endIndent: 16, height: 1),
                _buildSettingTile(items[j], theme, colorScheme),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSettingTile(
    SystemSettingItem item,
    ThemeData theme,
    ColorScheme colorScheme,
  ) {
    final l10n = AppLocalizations.of(context)!;
    final current = _effectiveValue(item);
    final title = _settingName(l10n, item.key);
    final desc = _settingDesc(l10n, item.key, item.description);
    final helpText = _settingHelp(l10n, item.key);

    Widget titleWidget = Text(title);
    if (helpText != null) {
      titleWidget = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(child: Text(title)),
          const SizedBox(width: 4),
          GestureDetector(
            onTap: () => _showSettingHelp(context, title, helpText),
            child: Icon(
              Icons.help_outline_rounded,
              size: 18,
              color: colorScheme.onSurfaceVariant.withValues(alpha: 0.6),
            ),
          ),
        ],
      );
    }

    switch (item.valueType) {
      case 'bool':
        final isOn = current.toLowerCase() == 'true';
        return SwitchListTile(
          title: titleWidget,
          subtitle: Text(
            desc,
            style: theme.textTheme.bodySmall
                ?.copyWith(color: colorScheme.onSurfaceVariant),
          ),
          value: isOn,
          onChanged: (val) {
            setState(() => _edits[item.key] = val.toString());
          },
        );

      case 'enum':
        final options = _enumValues[item.key] ?? [current];
        return ListTile(
          title: titleWidget,
          subtitle: Text(
            desc,
            style: theme.textTheme.bodySmall
                ?.copyWith(color: colorScheme.onSurfaceVariant),
          ),
          trailing: DropdownButton<String>(
            value: options.contains(current) ? current : options.first,
            underline: const SizedBox.shrink(),
            onChanged: (val) {
              if (val != null) setState(() => _edits[item.key] = val);
            },
            items: options
                .map((o) => DropdownMenuItem(value: o, child: Text(o)))
                .toList(),
          ),
        );

      case 'int':
        return _NumberTile(
          item: item,
          titleWidget: titleWidget,
          description: desc,
          current: current,
          isFloat: false,
          onChanged: (val) => setState(() => _edits[item.key] = val),
        );

      case 'float':
        return _NumberTile(
          item: item,
          titleWidget: titleWidget,
          description: desc,
          current: current,
          isFloat: true,
          onChanged: (val) => setState(() => _edits[item.key] = val),
        );

      default: // 'string' or unknown
        return _StringTile(
          item: item,
          titleWidget: titleWidget,
          description: desc,
          current: current,
          onChanged: (val) => setState(() => _edits[item.key] = val),
        );
    }
  }

  /// Convert ``max_tool_rounds`` → ``Max Tool Rounds`` (fallback for unknown keys).
  static String _humanizeKey(String key) {
    return key
        .split('_')
        .map((w) => w.isEmpty ? '' : '${w[0].toUpperCase()}${w.substring(1)}')
        .join(' ');
  }
}

// ── Number editor (int / float) ────────────────────────────────────────────
class _NumberTile extends StatefulWidget {
  const _NumberTile({
    required this.item,
    required this.titleWidget,
    required this.description,
    required this.current,
    required this.isFloat,
    required this.onChanged,
  });

  final SystemSettingItem item;
  final Widget titleWidget;
  final String description;
  final String current;
  final bool isFloat;
  final ValueChanged<String> onChanged;

  @override
  State<_NumberTile> createState() => _NumberTileState();
}

class _NumberTileState extends State<_NumberTile> {
  late final TextEditingController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.current);
  }

  @override
  void didUpdateWidget(_NumberTile old) {
    super.didUpdateWidget(old);
    if (old.current != widget.current && _ctrl.text != widget.current) {
      _ctrl.text = widget.current;
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return ListTile(
      title: widget.titleWidget,
      subtitle: Text(
        widget.description,
        style: theme.textTheme.bodySmall
            ?.copyWith(color: colorScheme.onSurfaceVariant),
      ),
      trailing: SizedBox(
        width: 80,
        child: TextField(
          controller: _ctrl,
          keyboardType: TextInputType.numberWithOptions(
            decimal: widget.isFloat,
          ),
          inputFormatters: [
            if (!widget.isFloat)
              FilteringTextInputFormatter.digitsOnly
            else
              FilteringTextInputFormatter.allow(RegExp(r'[\d.]')),
          ],
          textAlign: TextAlign.end,
          decoration: const InputDecoration(
            isDense: true,
            border: OutlineInputBorder(),
            contentPadding: EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.sm,
            ),
          ),
          onChanged: widget.onChanged,
        ),
      ),
    );
  }
}

// ── String editor ──────────────────────────────────────────────────────────
class _StringTile extends StatefulWidget {
  const _StringTile({
    required this.item,
    required this.titleWidget,
    required this.description,
    required this.current,
    required this.onChanged,
  });

  final SystemSettingItem item;
  final Widget titleWidget;
  final String description;
  final String current;
  final ValueChanged<String> onChanged;

  @override
  State<_StringTile> createState() => _StringTileState();
}

class _StringTileState extends State<_StringTile> {
  late final TextEditingController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.current);
  }

  @override
  void didUpdateWidget(_StringTile old) {
    super.didUpdateWidget(old);
    if (old.current != widget.current && _ctrl.text != widget.current) {
      _ctrl.text = widget.current;
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return ListTile(
      title: widget.titleWidget,
      subtitle: Text(
        widget.description,
        style: theme.textTheme.bodySmall
            ?.copyWith(color: colorScheme.onSurfaceVariant),
      ),
      trailing: SizedBox(
        width: 160,
        child: TextField(
          controller: _ctrl,
          textAlign: TextAlign.end,
          decoration: const InputDecoration(
            isDense: true,
            border: OutlineInputBorder(),
            contentPadding: EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.sm,
            ),
          ),
          onChanged: widget.onChanged,
        ),
      ),
    );
  }
}
