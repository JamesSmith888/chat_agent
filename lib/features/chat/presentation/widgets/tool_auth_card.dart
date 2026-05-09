import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../l10n/app_localizations.dart';
import '../chat_notifier.dart';

/// Inline card rendered when the agent requests authorization to call a
/// potentially sensitive MCP tool.
///
/// Shown below the last assistant message while a [InterruptData] of type
/// ``"tool_authorization"`` is pending.  The input bar is disabled while
/// this card is visible.
///
/// The user can approve (the tool is executed) or deny (the agent is told to
/// stop and the interrupt is cleared).
class ToolAuthCard extends ConsumerWidget {
  const ToolAuthCard({required this.interrupt, super.key});

  final InterruptData interrupt;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final riskColor = _riskColor(interrupt.riskLevel, colorScheme);
    final riskLabel = _riskLabel(interrupt.riskLevel, l10n);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
      child: Material(
        color: colorScheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(16),
        elevation: 0,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              // ── Header ──────────────────────────────────────────────────────
              Row(
                children: [
                  Icon(
                    Icons.security_rounded,
                    size: 18,
                    color: colorScheme.primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      l10n.interruptToolAuthTitle,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: colorScheme.onSurface,
                      ),
                    ),
                  ),
                  if (riskLabel != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: riskColor.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: riskColor.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Text(
                        riskLabel,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: riskColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),

              // ── Tool name ───────────────────────────────────────────────────
              if (interrupt.toolName != null) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    interrupt.toolName!,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontFamily: 'monospace',
                      color: colorScheme.onSurfaceVariant,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(height: 8),
              ],

              // ── Description ─────────────────────────────────────────────────
              if (interrupt.description != null) ...[
                Text(
                  interrupt.description!,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurface,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 12),
              ],

              // ── Action buttons ──────────────────────────────────────────────
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  OutlinedButton.icon(
                    icon: const Icon(Icons.close_rounded, size: 16),
                    label: Text(l10n.interruptDeny),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: colorScheme.error,
                      side: BorderSide(
                        color: colorScheme.error.withValues(alpha: 0.4),
                      ),
                      visualDensity: VisualDensity.compact,
                    ),
                    onPressed: () => ref
                        .read(chatProvider.notifier)
                        .respondToInterrupt({'approved': false}),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.icon(
                    icon: const Icon(Icons.check_rounded, size: 16),
                    label: Text(l10n.interruptApprove),
                    style: FilledButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                    ),
                    onPressed: () => ref
                        .read(chatProvider.notifier)
                        .respondToInterrupt({'approved': true}),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color _riskColor(String? riskLevel, ColorScheme cs) => switch (riskLevel) {
    'high' => cs.error,
    'medium' => AppColors.riskMedium,
    _ => cs.primary,
  };

  String? _riskLabel(String? riskLevel, AppLocalizations l10n) =>
      switch (riskLevel) {
        'high' => l10n.interruptRiskHigh,
        'medium' => l10n.interruptRiskMedium,
        'low' => l10n.interruptRiskLow,
        _ => null,
      };
}
