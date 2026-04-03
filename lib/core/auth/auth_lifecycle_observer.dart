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

    debugPrint(
      '[AuthLifecycleObserver] App resumed — proactively refreshing token',
    );
    // Fire-and-forget: errors are handled inside TokenRefreshManager.
    // Network failures are silently ignored; a server-side rejection clears
    // the session via the onTokensCleared callback.
    manager.refreshToken().ignore();
  }
}
