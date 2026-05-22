import 'dart:async';
import 'dart:convert';

import 'package:chat_agent/core/auth/token_refresh_manager.dart';
import 'package:chat_agent/core/constants/app_constants.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

/// In-memory [FlutterSecureStorage] suitable for unit-testing
/// [TokenRefreshManager] without touching the platform keychain.
///
/// Only the four methods the manager actually calls (`read` / `write` /
/// `delete` / `deleteAll`) are wired; everything else is a no-op or throws
/// [UnimplementedError] so accidental new dependencies fail loudly.
class _FakeSecureStorage implements FlutterSecureStorage {
  final Map<String, String> _data = <String, String>{};

  /// When non-null, every call to [read] for [forgetKey] returns null
  /// regardless of what was written — simulates the macOS-legacy /
  /// Windows-DPAPI partial-persist failure mode.
  String? forgetKey;

  @override
  Future<String?> read({
    required String key,
    IOSOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    MacOsOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    if (forgetKey == key) return null;
    return _data[key];
  }

  @override
  Future<void> write({
    required String key,
    required String? value,
    IOSOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    MacOsOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    if (value == null) {
      _data.remove(key);
    } else {
      _data[key] = value;
    }
  }

  @override
  Future<void> delete({
    required String key,
    IOSOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    MacOsOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    _data.remove(key);
  }

  @override
  Future<void> deleteAll({
    IOSOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    MacOsOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    _data.clear();
  }

  @override
  Future<Map<String, String>> readAll({
    IOSOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    MacOsOptions? mOptions,
    WindowsOptions? wOptions,
  }) async => Map<String, String>.from(_data);

  @override
  Future<bool> containsKey({
    required String key,
    IOSOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    MacOsOptions? mOptions,
    WindowsOptions? wOptions,
  }) async => _data.containsKey(key);

  // Unused options/listeners — required by the interface only.
  @override
  IOSOptions get iOptions => IOSOptions.defaultOptions;
  @override
  AndroidOptions get aOptions => AndroidOptions.defaultOptions;
  @override
  LinuxOptions get lOptions => LinuxOptions.defaultOptions;
  @override
  WebOptions get webOptions => WebOptions.defaultOptions;
  @override
  MacOsOptions get mOptions => MacOsOptions.defaultOptions;
  @override
  WindowsOptions get wOptions => WindowsOptions.defaultOptions;

  @override
  Future<bool> isCupertinoProtectedDataAvailable() async => true;
  @override
  Stream<bool> get onCupertinoProtectedDataAvailabilityChanged =>
      const Stream<bool>.empty();
  @override
  void registerListener({
    required String key,
    required ValueChanged<String?> listener,
  }) {}
  @override
  void unregisterListener({
    required String key,
    required ValueChanged<String?> listener,
  }) {}
  @override
  void unregisterAllListenersForKey({required String key}) {}
  @override
  void unregisterAllListeners() {}
}

/// Builds a syntactically valid JWT whose `exp` claim is [secondsFromNow]
/// seconds in the future (or past, if negative).  Signature is not verified
/// by the manager — only the payload is decoded for the expiry guard.
String _makeJwt({required int secondsFromNow}) {
  final exp =
      DateTime.now().millisecondsSinceEpoch ~/ 1000 + secondsFromNow;
  String b64(Map<String, dynamic> m) =>
      base64Url.encode(utf8.encode(json.encode(m))).replaceAll('=', '');
  final header = b64(<String, dynamic>{'alg': 'HS256', 'typ': 'JWT'});
  final payload = b64(<String, dynamic>{'sub': '42', 'exp': exp});
  return '$header.$payload.signature';
}

void main() {
  group('TokenRefreshManager.bootstrap', () {
    test('returns signedOut when storage is empty', () async {
      final storage = _FakeSecureStorage();
      final mgr = TokenRefreshManager(
        storage: storage,
        businessBaseUrl: 'http://localhost:8080',
      );
      final result = await mgr.bootstrap();
      expect(result, AuthBootState.signedOut);
      expect(mgr.hasToken, isFalse);
    });

    test('returns signedIn when both tokens are present and valid', () async {
      final storage = _FakeSecureStorage();
      await storage.write(
        key: AppConstants.accessTokenKey,
        value: _makeJwt(secondsFromNow: 600),
      );
      await storage.write(
        key: AppConstants.refreshTokenKey,
        value: 'refresh-secret',
      );
      final mgr = TokenRefreshManager(
        storage: storage,
        businessBaseUrl: 'http://localhost:8080',
      );
      final result = await mgr.bootstrap();
      expect(result, AuthBootState.signedIn);
      expect(mgr.hasToken, isTrue);
    });

    test('scrubs orphan access token when refresh token is missing', () async {
      // The exact production-bug scenario: access token persisted but the
      // refresh-token write was lost (macOS legacy keychain race / DPAPI
      // partial-persist).  Bootstrap MUST detect this and clear the session
      // up-front instead of declaring signed-in and letting the next
      // foreground refresh do it with a confusing "No refresh token" log.
      final storage = _FakeSecureStorage();
      await storage.write(
        key: AppConstants.accessTokenKey,
        value: _makeJwt(secondsFromNow: 600),
      );
      // Note: no refresh token written.
      final mgr = TokenRefreshManager(
        storage: storage,
        businessBaseUrl: 'http://localhost:8080',
      );
      bool clearedCallbackFired = false;
      mgr.onTokensCleared = () => clearedCallbackFired = true;

      final result = await mgr.bootstrap();

      expect(result, AuthBootState.signedOut);
      expect(mgr.hasToken, isFalse);
      // bootstrap() purposely does NOT fire onTokensCleared — the app has
      // never been "signed-in" from the router's perspective.  The callback
      // is reserved for transitions from a previously-emitted signed-in
      // state.  Routers / providers initialise from hasToken == false.
      expect(clearedCallbackFired, isFalse);
      // Diagnostic counter must be bumped so the Settings debug panel
      // surfaces the underlying storage corruption.
      expect(
        mgr.storageHealthCounters['bootstrap_missing_refresh_token'],
        1,
      );
      // Storage must be scrubbed so the next bootstrap cannot re-discover
      // the orphan and loop.
      expect(
        await storage.read(key: AppConstants.accessTokenKey),
        isNull,
      );
    });

    test('scrubs expired access token even if refresh token is present',
        () async {
      final storage = _FakeSecureStorage();
      await storage.write(
        key: AppConstants.accessTokenKey,
        value: _makeJwt(secondsFromNow: -600),
      );
      await storage.write(
        key: AppConstants.refreshTokenKey,
        value: 'refresh-secret',
      );
      final mgr = TokenRefreshManager(
        storage: storage,
        businessBaseUrl: 'http://localhost:8080',
      );
      final result = await mgr.bootstrap();
      expect(result, AuthBootState.signedOut);
      expect(
        mgr.storageHealthCounters['bootstrap_expired_token_cleared'],
        1,
      );
    });

    test('is idempotent — second call returns the cached state', () async {
      final storage = _FakeSecureStorage();
      await storage.write(
        key: AppConstants.accessTokenKey,
        value: _makeJwt(secondsFromNow: 600),
      );
      await storage.write(
        key: AppConstants.refreshTokenKey,
        value: 'r',
      );
      final mgr = TokenRefreshManager(
        storage: storage,
        businessBaseUrl: 'http://localhost:8080',
      );
      expect(await mgr.bootstrap(), AuthBootState.signedIn);
      // Even if storage is emptied between calls, the second bootstrap()
      // short-circuits on the in-memory cache.
      await storage.deleteAll();
      expect(await mgr.bootstrap(), AuthBootState.signedIn);
    });
  });

  group('TokenRefreshManager._persistTokens', () {
    test('updateTokens persists both tokens sequentially and verifies',
        () async {
      final storage = _FakeSecureStorage();
      final mgr = TokenRefreshManager(
        storage: storage,
        businessBaseUrl: 'http://localhost:8080',
      );
      await mgr.updateTokens('access-1', 'refresh-1');
      expect(
        await storage.read(key: AppConstants.accessTokenKey),
        'access-1',
      );
      expect(
        await storage.read(key: AppConstants.refreshTokenKey),
        'refresh-1',
      );
      expect(mgr.hasToken, isTrue);
      // No verification-mismatch counter should be set in the happy path.
      expect(
        mgr.storageHealthCounters[
            'persist_verify_mismatch_${AppConstants.accessTokenKey}'],
        isNull,
      );
    });
  });
}
