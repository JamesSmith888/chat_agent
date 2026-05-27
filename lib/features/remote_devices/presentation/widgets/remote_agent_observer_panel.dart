import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/services/desktop_worker_service.dart'
    show RemoteAgentEvent, RemoteObserverState, remoteAgentEventsProvider;
import '../../../../core/services/device_authorization_handler.dart'
    show remoteControlActiveProvider;
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_markdown.dart';
import '../../../../l10n/app_localizations.dart';

// ---------------------------------------------------------------------------
// Remote Agent Observer — strip + detail panel
//
// Shown on the PC when a mobile client is targeting this device.
// Renders a compact strip with a live summary and a tap-to-expand panel
// that lists all forwarded Agent SSE events in reverse-chronological order.
//
// Constraint ref: ai-chat-agent AGENTS.md constraint #70 (execution_environment
// + desktop worker real-time observer) and Phase E of remote-control feature.
// ---------------------------------------------------------------------------

/// Compact strip displayed in the chat area on the PC.
///
/// Shows a single summary line while [remoteControlActiveProvider] is true.
/// Tapping opens [RemoteObserverPanel] as a bottom sheet.
class RemoteObserverStrip extends ConsumerWidget {
  const RemoteObserverStrip({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isActive = ref.watch(remoteControlActiveProvider);
    if (!isActive) return const SizedBox.shrink();

    final observerState = ref.watch(remoteAgentEventsProvider);
    if (observerState.isEmpty) return const SizedBox.shrink();

    final l10n = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;
    final ts = Theme.of(context).textTheme;

    final summary = _buildStripSummary(observerState);

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      child: Material(
        color: cs.secondaryContainer,
        borderRadius: BorderRadius.circular(AppSpacing.sm),
        elevation: 1,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppSpacing.sm),
          onTap: () => _openPanel(context, ref),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm + 4,
              vertical: AppSpacing.xs + 2,
            ),
            child: Row(
              children: [
                Icon(
                  Icons.visibility_rounded,
                  size: 14,
                  color: cs.onSecondaryContainer,
                ),
                const SizedBox(width: AppSpacing.xs + 2),
                Expanded(
                  child: Text(
                    '${l10n.remoteObserverPanelTitle} · $summary',
                    style: ts.labelSmall?.copyWith(
                      color: cs.onSecondaryContainer,
                      fontWeight: FontWeight.w500,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Icon(
                  Icons.expand_more_rounded,
                  size: 16,
                  color: cs.onSecondaryContainer.withValues(alpha: 0.6),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openPanel(BuildContext context, WidgetRef ref) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.65,
      ),
      builder: (_) => ProviderScope(
        parent: ProviderScope.containerOf(context),
        child: const RemoteObserverPanel(),
      ),
    );
  }
}

/// Full event log panel shown as a bottom sheet.
class RemoteObserverPanel extends ConsumerWidget {
  const RemoteObserverPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final observerState = ref.watch(remoteAgentEventsProvider);
    final l10n = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;
    final ts = Theme.of(context).textTheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Handle bar
        Padding(
          padding: const EdgeInsets.only(top: 12, bottom: 8),
          child: Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: cs.onSurfaceVariant.withValues(alpha: 0.4),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ),
        // Title row
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.xs,
          ),
          child: Row(
            children: [
              Icon(Icons.visibility_rounded, size: 20, color: cs.secondary),
              const SizedBox(width: AppSpacing.xs + 2),
              Text(
                l10n.remoteObserverPanelTitle,
                style: ts.titleSmall?.copyWith(fontWeight: FontWeight.w600),
              ),
              const Spacer(),
              if (observerState.isNotEmpty)
                TextButton(
                  onPressed: () =>
                      ref.read(remoteAgentEventsProvider.notifier).clear(),
                  child: Text(l10n.clearAll),
                ),
            ],
          ),
        ),
        const Divider(height: 1),
        // Content
        if (observerState.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 48),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.visibility_off_outlined,
                  size: 48,
                  color: cs.onSurfaceVariant.withValues(alpha: 0.3),
                ),
                const SizedBox(height: 12),
                Text(
                  l10n.remoteObserverEmpty,
                  style: ts.bodyMedium
                      ?.copyWith(color: cs.onSurfaceVariant),
                ),
              ],
            ),
          )
        else
          // Bug 2 fix: show streaming text as AppMarkdown + compact tiles for
          // non-text metadata events, instead of a list of truncated raw tiles.
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // ── Accumulated Agent text ───────────────────────────────────
                  // text_delta/text events are no longer shown as tiles; their
                  // content is merged into accumulatedText and rendered here as
                  // a single flowing paragraph with a streaming caret while
                  // the remote session is still active.
                  if (observerState.accumulatedText.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.md,
                        AppSpacing.sm,
                        AppSpacing.md,
                        AppSpacing.sm,
                      ),
                      child: AppMarkdown(
                        data: observerState.accumulatedText,
                        isStreaming: observerState.isSessionActive,
                      ),
                    ),
                  // ── Non-text metadata event tiles ──────────────────────────
                  if (observerState.events.isNotEmpty) ...
                  [
                    if (observerState.accumulatedText.isNotEmpty)
                      const Divider(height: 1),
                    for (var i = 0; i < observerState.events.length; i++) ...
                    [
                      _RemoteAgentEventTile(event: observerState.events[i]),
                      if (i < observerState.events.length - 1)
                        const Divider(height: 1, indent: 48),
                    ],
                  ],
                  const SizedBox(height: AppSpacing.sm),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// A single row in the event log.
class _RemoteAgentEventTile extends StatelessWidget {
  const _RemoteAgentEventTile({required this.event});

  final RemoteAgentEvent event;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final ts = Theme.of(context).textTheme;
    final timeLabel = _formatTime(event.receivedAt);
    final (icon, iconColor, text) = _eventDisplay(event, cs);

    return ListTile(
      dense: true,
      leading: Icon(icon, size: 18, color: iconColor),
      title: Text(
        text,
        style: ts.bodySmall?.copyWith(color: cs.onSurface),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: Text(
        timeLabel,
        style: ts.labelSmall?.copyWith(
          color: cs.onSurfaceVariant.withValues(alpha: 0.6),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Helpers
// ---------------------------------------------------------------------------

/// Returns a short summary for the observer strip, preferring the accumulated
/// Agent text over metadata event-type names when text is available.
///
/// Root-cause context: before Bug 2 was fixed, the strip showed
/// ``_eventSummary(events.first)`` which could produce "text_delta" or a
/// raw 60-char chunk from the first delta; now it shows the latest portion
/// of the coherent accumulated text instead.
String _buildStripSummary(RemoteObserverState state) {
  if (state.accumulatedText.isNotEmpty) {
    final text = state.accumulatedText.trim().replaceAll('\n', ' ');
    return text.length > 60 ? '${text.substring(0, 57)}…' : text;
  }
  if (state.events.isNotEmpty) {
    return _eventSummary(state.events.first);
  }
  return '…';
}

/// One-line summary for the strip (shows the most recent non-text event).
String _eventSummary(RemoteAgentEvent event) {
  final p = event.payload;
  switch (event.eventType) {
    case 'text_delta':
    case 'text':
      final content = (p['content'] ?? p['text'] ?? '') as String;
      final trimmed = content.trim().replaceAll('\n', ' ');
      return trimmed.length > 60
          ? '${trimmed.substring(0, 57)}…'
          : trimmed.isNotEmpty
              ? trimmed
              : event.eventType;
    case 'tool_summary':
      final name = (p['tool_name'] ?? '') as String;
      return name.isNotEmpty ? name : 'tool_summary';
    case 'plan_update':
      final steps = p['steps'];
      if (steps is List && steps.isNotEmpty) {
        final running = steps.firstWhere(
          (s) => (s as Map<String, dynamic>)['status'] == 'running',
          orElse: () => null,
        );
        if (running != null) {
          final title = (running as Map<String, dynamic>)['title'] ?? '';
          return title.toString().isNotEmpty ? title.toString() : 'plan running';
        }
      }
      return 'plan_update';
    case 'warning':
      return (p['message'] ?? 'warning') as String;
    case 'workflow_step':
      return (p['step'] ?? 'workflow_step') as String;
    case 'plan_summary':
      return (p['summary'] ?? 'plan_summary') as String;
    case 'context_pressure':
      final pct = p['utilization'];
      return pct != null ? 'context ${(pct * 100).round()}%' : 'context_pressure';
    default:
      return event.eventType;
  }
}

/// Returns (icon, iconColor, displayText) for a list tile.
(IconData, Color, String) _eventDisplay(
  RemoteAgentEvent event,
  ColorScheme cs,
) {
  final p = event.payload;
  switch (event.eventType) {
    case 'text_delta':
    case 'text':
      final content = (p['content'] ?? p['text'] ?? '') as String;
      final trimmed = content.trim().replaceAll('\n', ' ');
      final display = trimmed.length > 120
          ? '${trimmed.substring(0, 117)}…'
          : trimmed.isNotEmpty
              ? trimmed
              : '(empty text)';
      return (Icons.chat_bubble_outline_rounded, cs.secondary, display);

    case 'tool_summary':
      final name = (p['tool_name'] ?? 'unknown tool') as String;
      final brief = (p['brief'] ?? '') as String;
      final display = brief.isNotEmpty ? '$name · $brief' : name;
      return (Icons.build_outlined, cs.tertiary, display);

    case 'plan_update':
      final steps = p['steps'];
      String stepInfo = 'plan updating';
      if (steps is List && steps.isNotEmpty) {
        final running = steps.firstWhere(
          (s) => (s as Map<String, dynamic>)['status'] == 'running',
          orElse: () => null,
        );
        if (running != null) {
          stepInfo =
              (running as Map<String, dynamic>)['title']?.toString() ??
              'running';
        }
      }
      return (Icons.account_tree_outlined, cs.primary, stepInfo);

    case 'warning':
      final msg = (p['message'] ?? 'warning') as String;
      return (Icons.warning_amber_rounded, cs.error, msg);

    case 'workflow_step':
      final step = (p['step'] ?? '') as String;
      final phase = (p['phase'] ?? '') as String;
      final display = [step, phase].where((s) => s.isNotEmpty).join(' · ');
      return (Icons.sync_rounded, cs.secondary, display.isNotEmpty ? display : 'workflow');

    case 'plan_summary':
      final summary = (p['summary'] ?? 'Plan completed') as String;
      return (Icons.check_circle_outline_rounded, cs.primary, summary);

    case 'context_pressure':
      final pct = p['utilization'] as num?;
      final level = (p['level'] ?? '') as String;
      final display = pct != null
          ? 'Context window ${(pct * 100).round()}% · $level'
          : 'Context pressure: $level';
      return (Icons.memory_rounded, cs.outline, display);

    default:
      return (Icons.info_outline_rounded, cs.outline, event.eventType);
  }
}

/// Format a DateTime as HH:mm:ss for the tile trailing.
String _formatTime(DateTime dt) {
  final h = dt.hour.toString().padLeft(2, '0');
  final m = dt.minute.toString().padLeft(2, '0');
  final s = dt.second.toString().padLeft(2, '0');
  return '$h:$m:$s';
}
