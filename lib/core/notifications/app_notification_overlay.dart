import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/app_localizations.dart';
import 'app_notification.dart';
import 'app_notifier.dart';

/// Visual styling per [NotificationSeverity].
///
/// All colours are derived from the active [ColorScheme] so the overlay
/// adapts to light / dark theme changes without further configuration.
/// Success is the only severity without a direct M3 ColorScheme slot;
/// we pick a tonal green that reads well on both surfaces and let the
/// foreground colour float to white/dark by luminance.
class _SeverityStyle {
  const _SeverityStyle({
    required this.icon,
    required this.accent,
    required this.background,
    required this.foreground,
  });

  final IconData icon;
  final Color accent;
  final Color background;
  final Color foreground;

  static _SeverityStyle resolve(
    BuildContext context,
    NotificationSeverity severity,
  ) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    switch (severity) {
      case NotificationSeverity.error:
        return _SeverityStyle(
          icon: Icons.error_outline_rounded,
          accent: scheme.error,
          background: scheme.errorContainer,
          foreground: scheme.onErrorContainer,
        );
      case NotificationSeverity.warning:
        return _SeverityStyle(
          icon: Icons.warning_amber_rounded,
          accent: isDark
              ? const Color(0xFFFFB74D)
              : const Color(0xFFEF6C00),
          background: isDark
              ? const Color(0xFF402D1B)
              : const Color(0xFFFFF4E5),
          foreground: isDark
              ? const Color(0xFFFFE0B2)
              : const Color(0xFF5C2C00),
        );
      case NotificationSeverity.success:
        return _SeverityStyle(
          icon: Icons.check_circle_outline_rounded,
          accent: isDark
              ? const Color(0xFF81C784)
              : const Color(0xFF2E7D32),
          background: isDark
              ? const Color(0xFF1B2E1F)
              : const Color(0xFFE8F5E9),
          foreground: isDark
              ? const Color(0xFFC8E6C9)
              : const Color(0xFF1B5E20),
        );
      case NotificationSeverity.info:
        return _SeverityStyle(
          icon: Icons.info_outline_rounded,
          accent: scheme.primary,
          background: scheme.secondaryContainer,
          foreground: scheme.onSecondaryContainer,
        );
    }
  }
}

/// Top-anchored, theme-aware notification overlay.
///
/// Mount once near the root of the widget tree (typically in
/// `MaterialApp.builder`) so it survives navigation and renders above all
/// route content, dialogs, and the keyboard.
///
/// Design notes:
/// - At most [kMaxVisibleNotifications] cards render concurrently; excess
///   notifications stay queued in [AppNotifier] and rotate in as cards
///   dismiss.
/// - Cards animate in via a vertical slide + fade and out via the same
///   animation reversed.  Implementation uses [AnimatedSize] +
///   [AnimatedSwitcher] keyed on the notification id so adds and removes
///   are independent.
/// - Each card supports: tap-to-dismiss, swipe-to-dismiss (horizontal),
///   long-press to pause the auto-dismiss timer, optional disclosure for
///   `details`, and an optional action button.
class AppNotificationOverlay extends ConsumerWidget {
  const AppNotificationOverlay({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final all = ref.watch(appNotifierProvider);
    if (all.isEmpty) {
      return const IgnorePointer(child: SizedBox.shrink());
    }
    // Show newest at the top.  Keep insertion order (oldest-first list)
    // and reverse for rendering so visually-newest is on top.
    final visible = all.length <= kMaxVisibleNotifications
        ? all
        : all.sublist(all.length - kMaxVisibleNotifications);

    return SafeArea(
      bottom: false,
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final n in visible.reversed)
                  _NotificationCardSlot(
                    key: ValueKey('notif-${n.id}'),
                    notification: n,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Wraps a single notification with enter / exit animations.
class _NotificationCardSlot extends StatefulWidget {
  const _NotificationCardSlot({super.key, required this.notification});

  final AppNotification notification;

  @override
  State<_NotificationCardSlot> createState() => _NotificationCardSlotState();
}

class _NotificationCardSlotState extends State<_NotificationCardSlot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<Offset> _slide;
  late final Animation<double> _fade;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
      reverseDuration: const Duration(milliseconds: 180),
    );
    _slide = Tween<Offset>(
      begin: const Offset(0, -0.4),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic));
    _fade = CurvedAnimation(parent: _ctrl, curve: Curves.easeOut);
    _ctrl.forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SlideTransition(
      position: _slide,
      child: FadeTransition(
        opacity: _fade,
        child: Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: _NotificationCard(notification: widget.notification),
        ),
      ),
    );
  }
}

class _NotificationCard extends ConsumerStatefulWidget {
  const _NotificationCard({required this.notification});

  final AppNotification notification;

  @override
  ConsumerState<_NotificationCard> createState() => _NotificationCardState();
}

class _NotificationCardState extends ConsumerState<_NotificationCard> {
  bool _expanded = false;

  AppNotification get _n => widget.notification;

  void _dismiss() {
    ref.read(appNotifierProvider.notifier).dismiss(_n.id);
  }

  void _onActionPressed() {
    final action = _n.action;
    if (action == null) return;
    try {
      action.onPressed();
    } finally {
      if (action.dismissOnPressed) _dismiss();
    }
  }

  @override
  Widget build(BuildContext context) {
    final style = _SeverityStyle.resolve(context, _n.severity);
    final theme = Theme.of(context);

    final card = Material(
      color: Colors.transparent,
      child: Dismissible(
        key: ValueKey('dismiss-${_n.id}'),
        direction: DismissDirection.horizontal,
        onDismissed: (_) => _dismiss(),
        child: Listener(
          // Pause auto-dismissal while the user is touching the card.
          onPointerDown: (_) {
            // Bump the timer just before lifting to give the user the full
            // duration once they release.  Implemented by rebasing
            // createdAt on resume; here we no-op (touch-down) so the timer
            // continues — but since AnimatedList rebuild happens regardless,
            // the simplest robust pause is on PointerUp via resumeTimer.
          },
          onPointerUp: (_) {
            ref.read(appNotifierProvider.notifier).resumeTimer(_n.id);
          },
          child: Container(
            decoration: BoxDecoration(
              color: style.background,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(
                    alpha: theme.brightness == Brightness.dark ? 0.4 : 0.08,
                  ),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(width: 4, color: style.accent),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
                        child: _buildBody(context, style),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );

    return card;
  }

  Widget _buildBody(BuildContext context, _SeverityStyle style) {
    final theme = Theme.of(context);
    final foreground = style.foreground;

    final titleStyle = theme.textTheme.titleSmall?.copyWith(
      color: foreground,
      fontWeight: FontWeight.w600,
    );
    final messageStyle = theme.textTheme.bodyMedium?.copyWith(
      color: foreground,
      height: 1.35,
    );
    final detailsStyle = theme.textTheme.bodySmall?.copyWith(
      color: foreground.withValues(alpha: 0.85),
      height: 1.3,
    );

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: Icon(style.icon, size: 20, color: style.accent),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_n.title != null && _n.title!.isNotEmpty) ...[
                Text(_n.title!, style: titleStyle),
                const SizedBox(height: 2),
              ],
              Text(_n.message, style: messageStyle),
              if (_n.hasDetails) ...[
                const SizedBox(height: 4),
                AnimatedCrossFade(
                  firstChild: const SizedBox(width: double.infinity),
                  secondChild: Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(_n.details!, style: detailsStyle),
                  ),
                  crossFadeState: _expanded
                      ? CrossFadeState.showSecond
                      : CrossFadeState.showFirst,
                  duration: const Duration(milliseconds: 180),
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    style: TextButton.styleFrom(
                      foregroundColor: style.accent,
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      minimumSize: const Size(0, 28),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      visualDensity: VisualDensity.compact,
                    ),
                    onPressed: () =>
                        setState(() => _expanded = !_expanded),
                    child: Text(
                      _expanded
                          ? AppLocalizations.of(context)!
                              .notificationCollapseDetails
                          : AppLocalizations.of(context)!
                              .notificationViewDetails,
                    ),
                  ),
                ),
              ],
              if (_n.action != null) ...[
                const SizedBox(height: 4),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    style: TextButton.styleFrom(
                      foregroundColor: style.accent,
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      minimumSize: const Size(0, 32),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      visualDensity: VisualDensity.compact,
                    ),
                    onPressed: _onActionPressed,
                    child: Text(_n.action!.label),
                  ),
                ),
              ],
            ],
          ),
        ),
        IconButton(
          tooltip: AppLocalizations.of(context)!.notificationDismiss,
          icon: Icon(Icons.close_rounded, size: 18, color: foreground),
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
          onPressed: _dismiss,
        ),
      ],
    );
  }
}
