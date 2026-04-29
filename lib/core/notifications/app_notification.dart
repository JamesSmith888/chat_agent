import 'package:flutter/widgets.dart';

/// Severity level for an [AppNotification].
///
/// Drives the colour scheme, default icon, and default auto-dismiss duration
/// of the rendered toast.
enum NotificationSeverity {
  error,
  warning,
  success,
  info,
}

/// Optional inline action rendered as a button on the notification card.
///
/// The [onPressed] callback is invoked on tap; the notification is then
/// automatically dismissed unless [dismissOnPressed] is `false`.
@immutable
class NotificationAction {
  const NotificationAction({
    required this.label,
    required this.onPressed,
    this.dismissOnPressed = true,
  });

  final String label;
  final VoidCallback onPressed;
  final bool dismissOnPressed;
}

/// Immutable representation of a single in-app notification.
///
/// Created via the public [AppNotifier] API (`error()`, `warning()`,
/// `success()`, `info()`).  Identity is provided by [id]; equality and
/// hashing follow Dart defaults so list diffing in the overlay relies on
/// reference identity, which is sufficient because notifications are only
/// ever replaced by `copyWith` (which produces a new instance with the same
/// [id]).
@immutable
class AppNotification {
  const AppNotification({
    required this.id,
    required this.severity,
    required this.message,
    required this.createdAt,
    required this.duration,
    this.title,
    this.details,
    this.action,
  });

  /// Stable opaque identifier — used for dismissal and de-duplication.
  final String id;

  final NotificationSeverity severity;

  /// Optional short title rendered above [message] in bold.
  final String? title;

  /// Primary user-visible body.  May be the raw error message, a localised
  /// summary, or a one-line description of the event.
  final String message;

  /// Optional multi-line / verbose detail rendered behind a "View details"
  /// disclosure when present.  Use this for stack-trace excerpts, raw
  /// upstream payloads, or any text the user is unlikely to want by default.
  final String? details;

  /// Optional tap-action exposed as a labelled button.
  final NotificationAction? action;

  /// Wall-clock time the notification was created.  The auto-dismiss timer
  /// is computed against this stamp so a notification that has been
  /// "paused" (held in user's finger) still dismisses cleanly when released.
  final DateTime createdAt;

  /// Auto-dismiss duration.  `Duration.zero` means **never auto-dismiss**;
  /// the user must dismiss manually or via [AppNotifier.dismiss].
  final Duration duration;

  bool get hasDetails => details != null && details!.trim().isNotEmpty;
  bool get isPersistent => duration == Duration.zero;

  AppNotification copyWith({
    DateTime? createdAt,
    Duration? duration,
  }) {
    return AppNotification(
      id: id,
      severity: severity,
      message: message,
      createdAt: createdAt ?? this.createdAt,
      duration: duration ?? this.duration,
      title: title,
      details: details,
      action: action,
    );
  }
}
