import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../constants/app_constants.dart';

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

  /// Guards against concurrent refresh attempts.
  /// If non-null, a refresh is already in-flight; new callers await this.
  Completer<String?>? _refreshCompleter;

  // ── Public API ────────────────────────────────────────────────────────────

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

    // Proactively refresh if the token is about to expire, without blocking
    // the caller.  The _refreshCompleter guard prevents a double-trigger if a
    // refresh is already in-flight (e.g. started by the lifecycle observer).
    if (_refreshCompleter == null && _isNearExpiry(token)) {
      debugPrint(
        '[TokenRefreshManager] Access token expiring soon — refreshing proactively',
      );
      refreshToken().ignore();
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
  /// On failure all tokens are cleared and [onTokensCleared] is invoked.
  Future<String?> refreshToken() async {
    // Another 401 handler already started a refresh — join it instead of
    // issuing a second request that would revoke the fresh token on the server.
    if (_refreshCompleter != null) {
      debugPrint('[TokenRefreshManager] Refresh in progress — awaiting result');
      return _refreshCompleter!.future;
    }

    final completer = Completer<String?>();
    _refreshCompleter = completer;

    try {
      final storedRefreshToken = await _storage.read(
        key: AppConstants.refreshTokenKey,
      );

      if (storedRefreshToken == null || storedRefreshToken.isEmpty) {
        debugPrint('[TokenRefreshManager] No refresh token — clearing session');
        // Clear without recursing: do the work inline, then call the callback.
        await _clearStorageOnly();
        onTokensCleared?.call();
        completer.complete(null);
        return null;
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
        // Smart-cast: e is DioException here — no explicit cast needed.
        debugPrint(
          '[TokenRefreshManager] Refresh rejected by server '
          '(${e.response!.statusCode}) — clearing session',
        );
        await _clearStorageOnly();
        onTokensCleared?.call();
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

  Future<void> _persistTokens(String accessToken, String refreshToken) async {
    _cachedAccessToken = accessToken;
    await Future.wait([
      _storage.write(key: AppConstants.accessTokenKey, value: accessToken),
      _storage.write(key: AppConstants.refreshTokenKey, value: refreshToken),
    ]);
  }

  /// Clears the cache and storage without firing [onTokensCleared].
  /// Used internally so the callback is always invoked exactly once by the
  /// calling method, regardless of the code path taken.
  Future<void> _clearStorageOnly() async {
    _cachedAccessToken = null;
    await Future.wait([
      _storage.delete(key: AppConstants.accessTokenKey),
      _storage.delete(key: AppConstants.refreshTokenKey),
      _storage.delete(key: AppConstants.usernameKey),
      _storage.delete(key: AppConstants.emailKey),
    ]);
  }

  // ── Token-expiry helpers ──────────────────────────────────────────────────

  /// Cheap synchronous check: true if an access token is present in the
  /// in-memory cache.  Does NOT read from secure storage; use [getAccessToken]
  /// for the authoritative async result.
  bool get hasToken =>
      _cachedAccessToken != null && _cachedAccessToken!.isNotEmpty;

  /// Decodes the JWT access token (no signature verification needed — the
  /// server owns the secret) and returns `true` if the token will expire
  /// within the next [thresholdSeconds] seconds (default: 120 s / 2 min).
  ///
  /// Returns `false` on any parse failure so the caller treats the token as
  /// still valid and lets the server be the final authority.
  bool _isNearExpiry(String token, {int thresholdSeconds = 120}) {
    try {
      final parts = token.split('.');
      if (parts.length != 3) return false;

      // JWT payload is Base64URL-encoded without padding.
      final normalized = base64Url.normalize(parts[1]);
      final decoded = utf8.decode(base64Url.decode(normalized));
      final claims = json.decode(decoded) as Map<String, dynamic>;

      final exp = claims['exp'];
      if (exp == null) return false;

      final expiry = DateTime.fromMillisecondsSinceEpoch((exp as int) * 1000);
      return DateTime.now()
          .add(Duration(seconds: thresholdSeconds))
          .isAfter(expiry);
    } catch (_) {
      // Unparseable token — let it through; the server will reject it if
      // it is actually expired.
      return false;
    }
  }
}
