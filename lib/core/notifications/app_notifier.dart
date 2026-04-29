import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_notification.dart';

// Re-export so callers importing only `app_notifier.dart` also see
// `AppNotification`, `NotificationAction`, `NotificationSeverity`.
export 'app_notification.dart';

/// Default auto-dismiss durations per severity, tuned for legibility.
///
/// Errors stay longest because the user typically needs to read & act;
/// success messages are shortest because they confirm an action the user
/// just initiated.
const _defaultDurations = <NotificationSeverity, Duration>{
  NotificationSeverity.error: Duration(seconds: 6),
  NotificationSeverity.warning: Duration(seconds: 5),
  NotificationSeverity.info: Duration(seconds: 4),
  NotificationSeverity.success: Duration(seconds: 3),
};

/// Maximum number of notifications rendered concurrently.  Excess entries
/// are queued; the oldest visible entry rotates out as soon as a slot frees.
const int kMaxVisibleNotifications = 3;

/// Centralised app-wide notification queue.
///
/// All user-visible toast / snackbar style feedback in the application
/// flows through this single notifier; **direct calls to
/// `ScaffoldMessenger.showSnackBar` are forbidden** outside the
/// `lib/core/notifications/` package (see CODING_STANDARDS.md).
///
/// Riverpod [Notifier] (not StateNotifier) is used so that read access
/// from other notifiers via `ref.read(appNotifierProvider.notifier)` is
/// idiomatic and the state surface stays minimal.
class AppNotifier extends Notifier<List<AppNotification>> {
  /// Monotonically increasing id seed.  The seed is fine grained enough
  /// (microseconds + counter) to avoid collisions within a single isolate
  /// even if hundreds of notifications are scheduled per second.
  int _idCounter = 0;
  Timer? _ticker;

  @override
  List<AppNotification> build() {
    ref.onDispose(_disposeTicker);
    return const [];
  }

  // ── Public API ────────────────────────────────────────────────────────

  /// Show an error notification.  See [_show] for parameter semantics.
  String error(
    String message, {
    String? title,
    String? details,
    NotificationAction? action,
    Duration? duration,
  }) =>
      _show(
        severity: NotificationSeverity.error,
        message: message,
        title: title,
        details: details,
        action: action,
        duration: duration,
      );

  /// Show a warning notification.
  String warning(
    String message, {
    String? title,
    String? details,
    NotificationAction? action,
    Duration? duration,
  }) =>
      _show(
        severity: NotificationSeverity.warning,
        message: message,
        title: title,
        details: details,
        action: action,
        duration: duration,
      );

  /// Show a success notification.
  String success(
    String message, {
    String? title,
    String? details,
    NotificationAction? action,
    Duration? duration,
  }) =>
      _show(
        severity: NotificationSeverity.success,
        message: message,
        title: title,
        details: details,
        action: action,
        duration: duration,
      );

  /// Show an info notification.
  String info(
    String message, {
    String? title,
    String? details,
    NotificationAction? action,
    Duration? duration,
  }) =>
      _show(
        severity: NotificationSeverity.info,
        message: message,
        title: title,
        details: details,
        action: action,
        duration: duration,
      );

  /// Dismiss the notification with [id].  No-op if already dismissed.
  void dismiss(String id) {
    final next = state.where((n) => n.id != id).toList(growable: false);
    if (next.length != state.length) {
      state = next;
      _maybeStopTicker();
    }
  }

  /// Dismiss every pending notification.
  void dismissAll() {
    if (state.isEmpty) return;
    state = const [];
    _maybeStopTicker();
  }

  /// Restart the auto-dismiss timer for [id].
  ///
  /// Used by the overlay widget when the user lifts their finger / pointer
  /// after pressing-and-holding the card to keep it on screen.  The
  /// notification's [AppNotification.createdAt] is rebased to "now" so the
  /// remaining duration reflects the original full duration.
  void resumeTimer(String id) {
    final idx = state.indexWhere((n) => n.id == id);
    if (idx == -1) return;
    final n = state[idx];
    if (n.isPersistent) return;
    final updated = [...state];
    updated[idx] = n.copyWith(createdAt: DateTime.now());
    state = updated;
  }

  // ── Internals ─────────────────────────────────────────────────────────

  String _show({
    required NotificationSeverity severity,
    required String message,
    String? title,
    String? details,
    NotificationAction? action,
    Duration? duration,
  }) {
    final id = _nextId();
    final entry = AppNotification(
      id: id,
      severity: severity,
      message: message,
      title: title,
      details: details,
      action: action,
      createdAt: DateTime.now(),
      duration: duration ?? _defaultDurations[severity]!,
    );
    state = [...state, entry];
    _ensureTicker();
    return id;
  }

  String _nextId() {
    _idCounter += 1;
    return '${DateTime.now().microsecondsSinceEpoch}-$_idCounter';
  }

  /// Drives auto-dismissal.  We use a single low-frequency ticker (every
  /// 250 ms) shared across all live notifications instead of one Timer
  /// per entry — bounded memory, deterministic ordering, and trivial to
  /// pause when the queue is empty.
  void _ensureTicker() {
    if (_ticker != null) return;
    _ticker = Timer.periodic(const Duration(milliseconds: 250), (_) {
      _expireDueNotifications();
    });
  }

  void _maybeStopTicker() {
    if (state.isEmpty) _disposeTicker();
  }

  void _disposeTicker() {
    _ticker?.cancel();
    _ticker = null;
  }

  void _expireDueNotifications() {
    if (state.isEmpty) {
      _disposeTicker();
      return;
    }
    final now = DateTime.now();
    final retained = <AppNotification>[];
    var changed = false;
    for (final n in state) {
      if (n.isPersistent) {
        retained.add(n);
        continue;
      }
      if (now.difference(n.createdAt) >= n.duration) {
        changed = true;
        continue;
      }
      retained.add(n);
    }
    if (changed) {
      state = retained;
      _maybeStopTicker();
    }
  }
}

/// Global provider — read this from any widget or Notifier:
///
/// ```dart
/// ref.read(appNotifierProvider.notifier).error('Something failed');
/// ```
final appNotifierProvider =
    NotifierProvider<AppNotifier, List<AppNotification>>(AppNotifier.new);

/// Convenience for non-Riverpod code paths that already hold a [Ref].
extension AppNotifierRefX on Ref {
  AppNotifier get notify => read(appNotifierProvider.notifier);
}

/// Same convenience for [WidgetRef] consumers.
extension AppNotifierWidgetRefX on WidgetRef {
  AppNotifier get notify => read(appNotifierProvider.notifier);
}

@visibleForTesting
Map<NotificationSeverity, Duration> get debugDefaultDurations =>
    Map.unmodifiable(_defaultDurations);
