import 'dart:async';
import 'dart:convert';
import 'dart:developer' as developer;

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../constants/app_constants.dart';

/// Cold-boot result returned by [TokenRefreshManager.bootstrap].
///
/// Surfaces diagnostic information for the Settings debug panel; the router
/// does not branch on this value — it only watches [TokenRefreshManager.hasToken]
/// (the canonical in-memory truth produced by bootstrap).
enum AuthBootState {
  /// Secure storage held a syntactically valid, non-expired access token
  /// which was loaded into the in-memory cache.
  signedIn,

  /// No token was found, the token was unparseable / already expired, or
  /// secure storage failed to read.  In all three sub-cases storage has been
  /// scrubbed and the cache is empty.
  signedOut,
}

/// Centralized JWT token lifecycle manager.
///
/// Responsibilities:
/// - Caches the access token in memory to avoid repeated Keychain I/O.
/// - Guarantees that **at most one** `/auth/refresh` HTTP call is in flight at
///   any time, regardless of how many concurrent 401 responses arrive.
///   Additional callers await the same [Completer] instead of issuing parallel
///   refresh requests — which would cause the Java backend to revoke all tokens
///   after the first successful refresh and force-logout the user.
/// - Notifies the rest of the app (via [onTokensCleared]) when the session ends
///   so Riverpod providers can be invalidated.
///
/// Instantiated as a singleton via `tokenRefreshManagerProvider` in
/// `dio_client.dart` where all storage providers are available.
class TokenRefreshManager {
  TokenRefreshManager({
    required FlutterSecureStorage storage,
    required String businessBaseUrl,
    this.onTokensCleared,
  }) : _storage = storage,
       _businessBaseUrl = businessBaseUrl;

  final FlutterSecureStorage _storage;
  final String _businessBaseUrl;

  /// Called when tokens are cleared (session ended). Wire this to invalidate
  /// [authHasTokenProvider] so the UI reacts to the logged-out state.
  VoidCallback? onTokensCleared;

  /// In-memory access-token cache.
  /// `null` means "not yet loaded from storage". Empty string means "no token".
  String? _cachedAccessToken;

  /// In-memory refresh-token cache.
  ///
  /// Windows DPAPI occasionally returns from `write()` without error yet
  /// fails to persist the data.  When [refreshToken] reads `null` from
  /// storage it falls back to this cached value before clearing the session,
  /// preventing spurious logouts within the same app run.
  String? _cachedRefreshToken;

  /// Guards against concurrent refresh attempts.
  /// If non-null, a refresh is already in-flight; new callers await this.
  Completer<String?>? _refreshCompleter;

  /// Broadcast stream that emits the canonical sync result of [hasToken]
  /// every time the in-memory cache transitions between "token present" and
  /// "token absent".  Drives [authHasTokenProvider] and the `GoRouter`
  /// `refreshListenable`, so all parts of the app see the same authoritative
  /// signed-in / signed-out state at the same time without anyone re-reading
  /// secure storage.
  Stream<bool> get tokenChangeStream => _tokenChangeController.stream;
  final StreamController<bool> _tokenChangeController =
      StreamController<bool>.broadcast();

  /// Storage health counters — bumped from non-fatal failure paths in
  /// `_safeDelete`, `_verifyStorageCleared`, and `bootstrap`.  Exposed via
  /// the Settings debug panel for production triage on Windows release
  /// builds where `debugPrint` is stripped.
  Map<String, int> get storageHealthCounters =>
      Map<String, int>.unmodifiable(_storageHealth);
  final Map<String, int> _storageHealth = <String, int>{};

  /// True after [bootstrap] has run once.  Tests should call it idempotently;
  /// production `main()` calls it exactly once before `runApp`.
  bool _bootstrapped = false;

  // ── Public API ────────────────────────────────────────────────────────────

  /// Cold-boot: synchronise the in-memory cache with secure storage **before**
  /// the UI tree is built.
  ///
  /// Must be called from `main()` after the `ProviderScope` and dependencies
  /// are ready but before `runApp(...)`.  After this returns, [hasToken] is
  /// the authoritative answer to "is the user signed in?" and the router /
  /// [authHasTokenProvider] derive from it.
  ///
  /// Session presence is defined by the **refresh token** — the
  /// server-authoritative, 180-day sliding credential (an opaque UUID the
  /// client cannot decode locally).  The access token is only a ~15-minute
  /// cache, so its expiry must NEVER end the session.
  ///
  /// Behaviour:
  /// - Refresh token present (read OK) → [AuthBootState.signedIn]; the access
  ///   token is cached even if already expired (the first `getAccessToken()`
  ///   / 401 refreshes it).  A stale refresh token is caught later when the
  ///   first `/auth/refresh` returns 401 and clears the session reactively.
  /// - Refresh-token READ THREW (transient I/O) → session preserved
  ///   optimistically, storage left intact; this is NOT conflated with a
  ///   genuinely-absent key (AGENTS.md constraint #2A).
  /// - Refresh token genuinely absent but an access token is present → a lone
  ///   orphan; storage is scrubbed and [AuthBootState.signedOut] returned so
  ///   a stale access token cannot masquerade as an active session (the
  ///   Windows-release "click-Login does nothing" fix).
  /// - Nothing usable stored → [AuthBootState.signedOut].
  ///
  /// Idempotent: subsequent calls short-circuit and return the cached state
  /// without touching storage.  Never makes a network call.
  Future<AuthBootState> bootstrap() async {
    if (_bootstrapped) {
      return hasToken ? AuthBootState.signedIn : AuthBootState.signedOut;
    }
    _bootstrapped = true;

    // Session presence is defined by the REFRESH token — it is the
    // server-authoritative credential (180-day sliding window, an opaque
    // UUID the client cannot decode locally).  The access token is only a
    // short-lived (~15 min) cache; its expiry says nothing about whether the
    // session is still valid.  Bootstrap must therefore NEVER end a session
    // just because the access token is stale, and must NEVER make a network
    // call — the first `/auth/refresh` (proactive on resume or reactive on a
    // 401) is the authority on refresh-token validity.
    final accessRead = await _readKey(
      AppConstants.accessTokenKey,
      'bootstrap_read_failed',
    );
    final refreshRead = await _readKey(
      AppConstants.refreshTokenKey,
      'bootstrap_refresh_read_failed',
    );

    final accessValue = accessRead.value;
    final refreshValue = refreshRead.value;
    final hasAccess = accessValue != null && accessValue.isNotEmpty;
    final hasRefresh = refreshValue != null && refreshValue.isNotEmpty;

    // 1. A readable, non-empty refresh token means an authenticated session.
    if (hasRefresh) {
      _cachedRefreshToken = refreshValue;
      if (hasAccess) {
        // Keep the access token even if it is already expired — `hasToken`
        // stays true so the router shows the app, and the first
        // `getAccessToken()` / 401 transparently refreshes it.
        _cachedAccessToken = accessValue;
        _emitTokenPresent(true);
        return AuthBootState.signedIn;
      }
      if (accessRead.readFailed) {
        // Refresh present but the access-token read threw: a transient I/O
        // failure must NOT destroy a valid refresh token.  Preserve storage
        // and recover on the next cold start (reads typically succeed then).
        _bumpStorageHealth('bootstrap_access_read_failed_preserved');
        _cachedAccessToken = null;
        _emitTokenPresent(false);
        return AuthBootState.signedOut;
      }
      // Refresh present but access genuinely absent — a rare orphan.  Scrub
      // so the router cannot get stuck without a usable access token.
      _bumpStorageHealth('bootstrap_orphan_refresh_only');
      developer.log(
        'bootstrap: refresh token present but access token missing — '
        'scrubbing orphan session',
        name: 'auth.token_refresh',
        level: 800, // INFO
      );
      await _clearStorageOnly();
      return AuthBootState.signedOut;
    }

    // 2. The refresh-token READ THREW (transient secure-storage failure).
    //    This is NOT the same as a genuinely-absent key (AGENTS.md #2A):
    //    preserve the session optimistically and let the first refresh be the
    //    authority — never scrub on a read exception.
    if (refreshRead.readFailed) {
      _bumpStorageHealth('bootstrap_refresh_read_failed_preserved');
      developer.log(
        'bootstrap: refresh-token read failed (transient) — preserving '
        'session, deferring validity check to first /auth/refresh',
        name: 'auth.token_refresh',
        level: 800, // INFO
      );
      if (hasAccess) {
        _cachedAccessToken = accessValue;
        _emitTokenPresent(true);
        return AuthBootState.signedIn;
      }
      _cachedAccessToken = null;
      _emitTokenPresent(false);
      return AuthBootState.signedOut;
    }

    // 3. The refresh token is genuinely absent (read succeeded, returned
    //    null/empty).
    if (hasAccess) {
      // Lone access token with no refresh token — an orphan (typical cause:
      // partial-persist on macOS legacy Keychain / Windows DPAPI).  Scrub it
      // so a stale access token can never masquerade as an active session.
      _bumpStorageHealth('bootstrap_missing_refresh_token');
      developer.log(
        'bootstrap: access token present but refresh token missing — '
        'scrubbing orphan session',
        name: 'auth.token_refresh',
        level: 800, // INFO
      );
      await _clearStorageOnly();
      return AuthBootState.signedOut;
    }

    // 4. Nothing usable stored.
    _cachedAccessToken = null;
    _emitTokenPresent(false);
    return AuthBootState.signedOut;
  }

  /// Returns the current access token from the in-memory cache or secure
  /// storage. Returns `null` if no token is stored.
  ///
  /// If the token is present but expiring within the next 2 minutes, a
  /// background refresh is kicked off without blocking the caller — the
  /// current (still-valid) token is returned immediately so the request
  /// proceeds.  If the token has already expired the request will receive a
  /// 401 and the [AuthInterceptor] will handle the retry via [refreshToken].
  Future<String?> getAccessToken() async {
    // Load from storage on first call only; reuse the cached value afterwards.
    _cachedAccessToken ??= await _storage.read(
      key: AppConstants.accessTokenKey,
    );
    final token = _cachedAccessToken;
    if (token == null || token.isEmpty) return null;

    // Already expired: block on a single (de-duplicated) refresh so the caller
    // receives a usable token instead of a guaranteed 401.  If the refresh
    // fails on the network the tokens are preserved and the (still-expired)
    // token is returned — the [AuthInterceptor] 401 path remains the backstop.
    // If the server rejects the refresh token the session is cleared and
    // `null` is returned, propagating the logged-out state.
    if (_isAlreadyExpired(token)) {
      final refreshed = await refreshToken();
      return refreshed ?? _cachedAccessToken;
    }

    // Proactively refresh if the token is about to expire, without blocking
    // the caller.  The _refreshCompleter guard prevents a double-trigger if a
    // refresh is already in-flight (e.g. started by the lifecycle observer).
    if (_refreshCompleter == null && _isNearExpiry(token)) {
      debugPrint(
        '[TokenRefreshManager] Access token expiring soon — refreshing proactively',
      );
      refreshToken(proactive: true).ignore();
    }

    return token;
  }

  /// Refreshes the access token using the stored refresh token.
  ///
  /// If a refresh is already in progress from a concurrent 401, this call
  /// blocks until that in-flight refresh completes and returns the same result
  /// — only **one** network request is ever made per expiry event.
  ///
  /// Returns the new access token on success, or `null` on failure.
  ///
  /// When [proactive] is `true` (called from [AuthLifecycleObserver] or the
  /// near-expiry path in [getAccessToken]), a server-side rejection (401/403)
  /// will **not** clear the session if the cached access token is still valid.
  /// This prevents a stale refresh token (e.g. after a dev-process restart)
  /// from nuking a perfectly usable access token.  The session will be
  /// cleared later when the access token actually expires and the
  /// [AuthInterceptor] triggers a reactive refresh (proactive = false).
  Future<String?> refreshToken({bool proactive = false}) async {
    // Another 401 handler already started a refresh — join it instead of
    // issuing a second request that would revoke the fresh token on the server.
    if (_refreshCompleter != null) {
      debugPrint('[TokenRefreshManager] Refresh in progress — awaiting result');
      return _refreshCompleter!.future;
    }

    final completer = Completer<String?>();
    _refreshCompleter = completer;

    try {
      var storedRefreshToken = await _storage.read(
        key: AppConstants.refreshTokenKey,
      );

      // Fallback: if DPAPI silently failed to persist the refresh token,
      // use the in-memory cache before giving up.  This prevents spurious
      // session clears when AuthLifecycleObserver triggers a refresh after
      // a window focus change on Windows.
      if (storedRefreshToken == null || storedRefreshToken.isEmpty) {
        if (_cachedRefreshToken != null && _cachedRefreshToken!.isNotEmpty) {
          _bumpStorageHealth('refresh_used_cached_token');
          debugPrint(
            '[TokenRefreshManager] Storage returned null for refresh token '
            '— using in-memory cache',
          );
          storedRefreshToken = _cachedRefreshToken;
        } else {
          // Tracks the rate at which `refreshToken()` is invoked on a session
          // whose refresh token vanished after bootstrap.  With the
          // bootstrap-invariant fix in place this counter should remain at
          // zero in steady state; any non-zero value indicates secure-storage
          // dropped a write between login and the next foreground refresh.
          _bumpStorageHealth('refresh_no_token_post_bootstrap');
          debugPrint('[TokenRefreshManager] No refresh token — clearing session');
          // Clear without recursing: do the work inline, then call the callback.
          await _clearStorageOnly();
          onTokensCleared?.call();
          completer.complete(null);
          return null;
        }
      }

      debugPrint('[TokenRefreshManager] Refreshing access token...');

      // Bare Dio with no interceptors — avoids recursion and racing with the
      // main Dio instance's AuthInterceptor.
      final refreshDio = Dio(
        BaseOptions(
          baseUrl: _businessBaseUrl,
          connectTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 10),
          headers: {'Content-Type': 'application/json'},
        ),
      );

      final response = await refreshDio.post(
        '${AppConstants.apiPrefix}/auth/refresh',
        data: {'refreshToken': storedRefreshToken},
      );

      final data =
          (response.data as Map<String, dynamic>)['data']
              as Map<String, dynamic>;
      final newAccessToken = data['accessToken'] as String;
      final newRefreshToken = data['refreshToken'] as String;

      await _persistTokens(newAccessToken, newRefreshToken);
      debugPrint('[TokenRefreshManager] Token refreshed successfully');

      completer.complete(newAccessToken);
      return newAccessToken;
    } catch (e) {
      // Only clear the session when the server has explicitly rejected the
      // refresh token (HTTP 401 / 403).  Network failures (timeout, DNS,
      // no connectivity) must NOT log the user out — the refresh token is
      // still valid on the server side and will succeed once connectivity is
      // restored.  Returning null lets the caller propagate the error while
      // keeping the stored tokens intact for the next attempt.
      if (e is DioException &&
          e.response != null &&
          (e.response!.statusCode == 401 || e.response!.statusCode == 403)) {
        // Proactive refresh (lifecycle observer / near-expiry) with a valid
        // access token: do NOT destroy the session.  The user can keep
        // working until the access token naturally expires, at which point
        // AuthInterceptor will trigger a reactive refresh that correctly
        // clears the session.
        if (proactive &&
            _cachedAccessToken != null &&
            _cachedAccessToken!.isNotEmpty &&
            !_isAlreadyExpired(_cachedAccessToken!)) {
          debugPrint(
            '[TokenRefreshManager] Proactive refresh rejected '
            '(${e.response!.statusCode}) — access token still valid, '
            'keeping session',
          );
          // Prevent repeated retries with the same stale refresh token.
          _cachedRefreshToken = null;
        } else {
          debugPrint(
            '[TokenRefreshManager] Refresh rejected by server '
            '(${e.response!.statusCode}) — clearing session',
          );
          await _clearStorageOnly();
          onTokensCleared?.call();
        }
      } else {
        debugPrint(
          '[TokenRefreshManager] Refresh failed (network/unknown): $e '
          '— keeping tokens, will retry on next request',
        );
      }

      completer.complete(null);
      return null;
    } finally {
      // Always release the lock so future refresh attempts can proceed.
      _refreshCompleter = null;
    }
  }

  /// Updates the in-memory cache and persists tokens to secure storage.
  /// Call this immediately after a successful login or registration so the
  /// cache stays hot and the next request doesn't need a Keychain read.
  Future<void> updateTokens(String accessToken, String refreshToken) async {
    await _persistTokens(accessToken, refreshToken);
  }

  /// Clears all authentication tokens and user-info from the in-memory cache
  /// and secure storage, then fires [onTokensCleared].
  Future<void> clearTokens() async {
    await _clearStorageOnly();
    onTokensCleared?.call();
  }

  // ── Private helpers ───────────────────────────────────────────────────────

  /// Reads a single secure-storage key, distinguishing a **genuine absence**
  /// from a **transient I/O failure**.
  ///
  /// Returns `(value, readFailed)`:
  /// - `(value, false)` — the read succeeded; `value` may legitimately be
  ///   `null`/empty (key absent).
  /// - `(null, true)`   — the read threw; callers MUST NOT treat this as
  ///   "key absent" and scrub the session (AGENTS.md constraint #2A).
  ///
  /// On failure a named [_storageHealth] counter is bumped for triage.
  Future<({String? value, bool readFailed})> _readKey(
    String key,
    String failTag,
  ) async {
    try {
      return (value: await _storage.read(key: key), readFailed: false);
    } on Object catch (e, st) {
      _bumpStorageHealth(failTag);
      developer.log(
        'bootstrap: secure-storage read failed for $key',
        name: 'auth.token_refresh',
        level: 900, // WARNING
        error: e,
        stackTrace: st,
      );
      return (value: null, readFailed: true);
    }
  }

  Future<void> _persistTokens(String accessToken, String refreshToken) async {
    // In-memory cache is the safety net: populate it FIRST so callers
    // (login / refresh) never observe a "tokens lost" state even if the
    // platform secure-storage layer is misconfigured (e.g. missing
    // `keychain-access-groups` entitlement → -34018, Windows DPAPI session
    // key not yet derived, Linux libsecret service not running).  All
    // disk-persistence calls below are best-effort; failures bump
    // `_storageHealth[]` counters but MUST NOT throw to callers — that would
    // surface "Login failed" UX while the app actually has valid tokens.
    _cachedAccessToken = accessToken;
    _cachedRefreshToken = refreshToken;
    // Sequential writes — `Future.wait` issues two concurrent secure-storage
    // transactions, which on macOS legacy Keychain (and to a lesser extent
    // Windows DPAPI) can race and silently drop one of the writes.  The
    // extra round-trip is negligible (login is already a multi-hundred-ms
    // operation) and the reliability win is substantial.
    await _safeWrite(AppConstants.accessTokenKey, accessToken);
    await _safeWrite(AppConstants.refreshTokenKey, refreshToken);
    // Verify each key independently.  Mismatches surface a one-shot retry
    // and bump `_storageHealth` counters visible in the Settings debug panel.
    await _verifyAndRetryWrite(AppConstants.accessTokenKey, accessToken);
    await _verifyAndRetryWrite(AppConstants.refreshTokenKey, refreshToken);
    _emitTokenPresent(true);
  }

  /// Best-effort persist of a single secure-storage entry.  Never throws —
  /// the in-memory cache populated upstream by [_persistTokens] is the
  /// authoritative safety net for the current process lifetime.  Persistence
  /// failures bump a named [_storageHealth] counter so the Settings debug
  /// panel can surface them.
  Future<void> _safeWrite(String key, String value) async {
    try {
      await _storage.write(key: key, value: value);
    } on Object catch (e, st) {
      _bumpStorageHealth('persist_write_failed_$key');
      developer.log(
        'persistTokens: write($key) failed — relying on in-memory cache',
        name: 'auth.token_refresh',
        level: 900, // WARNING
        error: e,
        stackTrace: st,
      );
    }
  }

  /// Clears the cache and storage without firing [onTokensCleared].
  /// Used internally so the callback is always invoked exactly once by the
  /// calling method, regardless of the code path taken.
  ///
  /// **Windows DPAPI hardening**: `flutter_secure_storage` on Windows
  /// occasionally returns from `delete()` without throwing yet leaves the
  /// entry intact (DPAPI session-key edge case observed in production
  /// release builds).  We therefore:
  ///   1. delete each key behind its own `try/catch` so one bad key does not
  ///      starve the others,
  ///   2. bump a per-key health counter on failure,
  ///   3. schedule a best-effort `_verifyStorageCleared()` re-read that
  ///      retries any residual key once.  If the residual survives even
  ///      that, the next [bootstrap] will catch it via the expired-token
  ///      check and finish the cleanup.
  Future<void> _clearStorageOnly() async {
    _cachedAccessToken = null;
    _cachedRefreshToken = null;
    await _safeDelete(AppConstants.accessTokenKey);
    await _safeDelete(AppConstants.refreshTokenKey);
    await _safeDelete(AppConstants.usernameKey);
    await _safeDelete(AppConstants.emailKey);
    _emitTokenPresent(false);
    unawaited(_verifyStorageCleared());
  }

  Future<void> _safeDelete(String key) async {
    try {
      await _storage.delete(key: key);
    } on Object catch (e, st) {
      _bumpStorageHealth('delete_failed_$key');
      developer.log(
        'clear: delete($key) failed — will retry via verify',
        name: 'auth.token_refresh',
        level: 900, // WARNING
        error: e,
        stackTrace: st,
      );
    }
  }

  Future<void> _verifyStorageCleared() async {
    const keys = <String>[
      AppConstants.accessTokenKey,
      AppConstants.refreshTokenKey,
      AppConstants.usernameKey,
      AppConstants.emailKey,
    ];
    for (final key in keys) {
      try {
        final residual = await _storage.read(key: key);
        if (residual != null && residual.isNotEmpty) {
          _bumpStorageHealth('verify_residual_detected');
          developer.log(
            'clear: residual entry detected for $key after delete — retrying',
            name: 'auth.token_refresh',
            level: 900, // WARNING
          );
          try {
            await _storage.delete(key: key);
          } on Object {
            _bumpStorageHealth('verify_retry_failed');
          }
        }
      } on Object {
        // Read failed — already covered by the counter, swallow.
      }
    }
  }

  /// Reads back a just-written key and retries the write once on mismatch.
  ///
  /// Mirrors the existing [_verifyStorageCleared] / [_safeDelete] pattern but
  /// for writes.  **Never throws** — the in-memory cache is the safety net.
  Future<void> _verifyAndRetryWrite(String key, String expectedValue) async {
    try {
      final readBack = await _storage.read(key: key);
      if (readBack == expectedValue) return;

      // Mismatch or null — retry write once.
      _bumpStorageHealth('persist_verify_mismatch_$key');
      developer.log(
        'persistTokens: read-back mismatch for $key after write — retrying',
        name: 'auth.token_refresh',
        level: 900, // WARNING
      );
      await _storage.write(key: key, value: expectedValue);

      // Best-effort second verification (no further retry).
      final secondRead = await _storage.read(key: key);
      if (secondRead != expectedValue) {
        _bumpStorageHealth('persist_verify_failed_$key');
        developer.log(
          'persistTokens: retry still failed for $key '
          '— in-memory cache is the safety net',
          name: 'auth.token_refresh',
          level: 900,
        );
      }
    } on Object catch (e, st) {
      _bumpStorageHealth('persist_verify_exception_$key');
      developer.log(
        'persistTokens: verify/retry threw for $key',
        name: 'auth.token_refresh',
        level: 900,
        error: e,
        stackTrace: st,
      );
    }
  }

  void _bumpStorageHealth(String tag) {
    _storageHealth[tag] = (_storageHealth[tag] ?? 0) + 1;
  }

  void _emitTokenPresent(bool present) {
    if (_tokenChangeController.isClosed) return;
    _tokenChangeController.add(present);
  }

  // ── Token-expiry helpers ──────────────────────────────────────────────────

  /// Cheap synchronous check: true if an access token is present in the
  /// in-memory cache.  Does NOT read from secure storage; use [getAccessToken]
  /// for the authoritative async result.
  bool get hasToken =>
      _cachedAccessToken != null && _cachedAccessToken!.isNotEmpty;

  /// Returns `true` when the cached access token is missing, near expiry
  /// (within 2 minutes), or already expired.  Used by
  /// [AuthLifecycleObserver] to decide whether a proactive refresh is
  /// actually needed — skipping the refresh when the token is still fresh
  /// avoids a forced logout when the stored refresh token is stale (e.g.
  /// after a dev-environment process restart).
  bool get isAccessTokenNearExpiry {
    final token = _cachedAccessToken;
    if (token == null || token.isEmpty) return true;
    return _isNearExpiry(token) || _isAlreadyExpired(token);
  }

  /// Decodes the JWT access token (no signature verification needed — the
  /// server owns the secret) and returns `true` if the token will expire
  /// within the next [thresholdSeconds] seconds (default: 120 s / 2 min).
  ///
  /// Returns `false` on any parse failure so the caller treats the token as
  /// still valid and lets the server be the final authority.
  bool _isNearExpiry(String token, {int thresholdSeconds = 120}) {
    return _expiryGuard(token, offsetSeconds: thresholdSeconds, future: true);
  }

  /// Returns `true` if the token's `exp` claim is **already in the past**
  /// (with a small clock-skew tolerance).  Unlike [_isNearExpiry], this does
  /// not look forward — it is intended for cold-boot to discard tokens that
  /// the server will reject anyway.
  bool _isAlreadyExpired(String token, {int skewSeconds = 30}) {
    return _expiryGuard(token, offsetSeconds: skewSeconds, future: false);
  }

  /// Shared JWT-`exp` decoder used by [_isNearExpiry] and [_isAlreadyExpired].
  ///
  /// When [future] is true: returns true if `now + offset > exp` (token is
  /// expiring within the lookahead window).  When false: returns true if
  /// `now - offset > exp` (token already expired beyond the skew tolerance).
  bool _expiryGuard(String token, {required int offsetSeconds, required bool future}) {
    try {
      final parts = token.split('.');
      if (parts.length != 3) return false;
      final normalized = base64Url.normalize(parts[1]);
      final decoded = utf8.decode(base64Url.decode(normalized));
      final claims = json.decode(decoded) as Map<String, dynamic>;
      final exp = claims['exp'];
      if (exp == null) return false;
      final expiry = DateTime.fromMillisecondsSinceEpoch((exp as int) * 1000);
      final reference = future
          ? DateTime.now().add(Duration(seconds: offsetSeconds))
          : DateTime.now().subtract(Duration(seconds: offsetSeconds));
      return reference.isAfter(expiry);
    } catch (_) {
      return false;
    }
  }
}
