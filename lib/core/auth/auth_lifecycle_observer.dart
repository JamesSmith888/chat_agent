import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../di/dio_client.dart';

/// Registers a [WidgetsBindingObserver] that proactively refreshes the JWT
/// access token whenever the app returns to the foreground.
///
/// This prevents the common UX failure where a user returns after a
/// background period, the access token has expired, and the very first
/// action they take fails with a 401 before the [AuthInterceptor] can
/// silently retry.  By refreshing eagerly on resume, the new token is
/// ready in memory before any request is made.
///
/// If the refresh itself fails due to a network error, [TokenRefreshManager]
/// keeps the stored tokens intact and returns `null` silently — no logout
/// is triggered.  If the server explicitly rejects the refresh token
/// (401 / 403), the session is cleared and the user is redirected to login
/// through the normal [authHasTokenProvider] invalidation path.
///
/// Usage — instantiate once inside a [ConsumerStatefulWidget.initState] and
/// dispose in [State.dispose]:
/// ```dart
/// late final AuthLifecycleObserver _lifecycleObserver;
///
/// @override
/// void initState() {
///   super.initState();
///   _lifecycleObserver = AuthLifecycleObserver(ref);
///   WidgetsBinding.instance.addObserver(_lifecycleObserver);
/// }
///
/// @override
/// void dispose() {
///   WidgetsBinding.instance.removeObserver(_lifecycleObserver);
///   super.dispose();
/// }
/// ```
class AuthLifecycleObserver extends WidgetsBindingObserver {
  AuthLifecycleObserver(this._ref);

  final WidgetRef _ref;

  /// Minimum interval between two consecutive eager refresh attempts.
  ///
  /// On platforms that fire `AppLifecycleState.resumed` whenever the system
  /// shows a permission dialog (camera / photo / Bluetooth picker on iOS,
  /// runtime permission grant on Android, file picker on desktop), without
  /// debouncing this observer can issue 5–10 refresh requests in the same
  /// second, each consuming an upstream rate-limit slot and (on the
  /// rotating-refresh-token deployment) invalidating the previous token
  /// mid-flight.  60 seconds is a conservative ceiling — the access token
  /// lifetime is 15 minutes by default, so even one refresh per minute
  /// stays comfortably ahead of expiry.
  static const Duration _minRefreshInterval = Duration(seconds: 60);

  /// Wall-clock timestamp of the most recent successful (or attempted)
  /// refresh.  `null` until the first resume.
  DateTime? _lastRefreshAt;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _onResumed();
    }
  }

  void _onResumed() {
    final manager = _ref.read(tokenRefreshManagerProvider);
    // Only attempt a refresh when we know there is an active session.
    // hasToken is a synchronous in-memory check — avoids a Keychain read
    // on every resume for users who are not logged in.
    if (!manager.hasToken) return;

    // ── Near-expiry guard ──────────────────────────────────────────────────
    // Skip the refresh if the access token is still fresh (> 2 min left).
    // After a dev-process restart the stored refresh token may be stale
    // (consumed by the previous process but not re-persisted), while the
    // access token is perfectly valid.  Firing a refresh in that state would
    // cause a 401 → session clear → user forced to re-login despite having
    // a working token.  We only proactively refresh when the token is
    // actually *about to* expire; otherwise, let AuthInterceptor handle it
    // reactively when the server actually rejects the access token.
    if (!manager.isAccessTokenNearExpiry) {
      debugPrint(
        '[AuthLifecycleObserver] App resumed — access token still fresh, '
        'skipping proactive refresh',
      );
      return;
    }

    final now = DateTime.now();
    if (_lastRefreshAt != null &&
        now.difference(_lastRefreshAt!) < _minRefreshInterval) {
      // Debounce: a quick succession of resume callbacks (permission
      // dialog, file picker round-trip, …) must not produce a burst of
      // refresh calls.  See [_minRefreshInterval] doc for rationale.
      debugPrint(
        '[AuthLifecycleObserver] App resumed within '
        '${_minRefreshInterval.inSeconds}s of last refresh — skipping',
      );
      return;
    }
    _lastRefreshAt = now;

    debugPrint(
      '[AuthLifecycleObserver] App resumed — access token near expiry, '
      'proactively refreshing',
    );
    // Fire-and-forget: errors are handled inside TokenRefreshManager.
    // Network failures are silently ignored; a server-side rejection when
    // proactive=true preserves the session if the access token is still
    // valid (defence-in-depth — see TokenRefreshManager.refreshToken docs).
    manager.refreshToken(proactive: true).ignore();
  }
}
