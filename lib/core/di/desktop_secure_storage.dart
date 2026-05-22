import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// macOS options: the **modern** Data Protection Keychain.
///
/// Despite older documentation suggesting otherwise, Data Protection Keychain
/// works for ad-hoc-signed Profile builds, Developer-ID-signed Release builds,
/// and MAS distribution \u2014 it does **not** require the Keychain Sharing
/// entitlement.  The legacy file-based Keychain (`useDataProtectionKeyChain:
/// false`) maps to the deprecated `SecKeychain*` APIs and is unreliable for
/// concurrent transactions; production telemetry showed asymmetric loss of
/// the refresh token while the access token persisted, leading to spurious
/// auto-logouts on relaunch.
///
/// `synchronizable: false` is explicit: auth tokens must never cross-device
/// sync via iCloud Keychain.
const MacOsOptions _kModernMacOsOptions = MacOsOptions(
  useDataProtectionKeyChain: true,
  synchronizable: false,
);

/// macOS legacy keychain options \u2014 retained **only** to read forward-migrate
/// values written by older builds that used `useDataProtectionKeyChain: false`.
const MacOsOptions _kLegacyMacOsOptions = MacOsOptions(
  useDataProtectionKeyChain: false,
);

FlutterSecureStorage _createPlatformStorage() {
  if (!kIsWeb && Platform.isMacOS) {
    return const FlutterSecureStorage(mOptions: _kModernMacOsOptions);
  }
  return const FlutterSecureStorage();
}

/// A drop-in replacement for [FlutterSecureStorage] that uses the OS-native
/// secure store on every platform:
///
/// - **iOS / Android**: Keychain / Android Keystore (default behaviour).
/// - **macOS**: Data Protection Keychain (modern, unified across iOS-style
///   apps and macOS) with one-shot silent migration from the legacy
///   file-based Keychain so existing testers do not get force-logged-out.
/// - **Windows**: Windows Credential Manager (DPAPI-backed).
/// - **Linux**: libsecret / GNOME Keyring.
///
/// The [SharedPreferences] parameter is kept for API compatibility but is
/// no longer used for secret storage.  All secrets go through the real
/// [FlutterSecureStorage] on every platform.
class DesktopSafeStorage implements FlutterSecureStorage {
  DesktopSafeStorage(
    // ignore: avoid_unused_constructor_parameters
    SharedPreferences _prefs,
  ) : _real = _createPlatformStorage();

  final FlutterSecureStorage _real;

  /// Lazily-instantiated handle to the legacy macOS keychain backend.  Only
  /// used inside [_readWithMacOsLegacyFallback] to migrate forward; never
  /// written to, never read on non-macOS platforms.
  static const FlutterSecureStorage _legacyMacStorage = FlutterSecureStorage(
    mOptions: _kLegacyMacOsOptions,
  );

  /// Per-process set of keys for which the legacy-\u2192-modern keychain migration
  /// has already been attempted, regardless of outcome.  Guarantees we make
  /// at most **one** legacy-keychain read per key per app run \u2014 the legacy
  /// API is slow and we never want to amplify a flaky path.
  static final Set<String> _macOsMigrationAttempted = <String>{};

  bool get _isMacOs => !kIsWeb && Platform.isMacOS;

  /// macOS-only: if the modern keychain returns null/empty, do exactly one
  /// best-effort read from the legacy keychain.  On a hit, write the value
  /// back to the modern keychain (silent forward migration) and return it.
  /// Failures are non-fatal \u2014 the caller observes `null` as if no migration
  /// path existed.
  Future<String?> _readWithMacOsLegacyFallback(String key) async {
    if (!_isMacOs) return null;
    if (_macOsMigrationAttempted.contains(key)) return null;
    _macOsMigrationAttempted.add(key);
    try {
      final legacy = await _legacyMacStorage.read(key: key);
      if (legacy == null || legacy.isEmpty) return null;
      // Forward-migrate: best-effort write into the modern keychain so the
      // next read no longer hits the legacy path.
      try {
        await _real.write(key: key, value: legacy);
      } on Object {
        // Silent — the in-memory value we return is still correct.
      }
      return legacy;
    } on Object {
      return null;
    }
  }

  // ── read / write / delete ────────────────────────────────────────────────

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
    final modern = await _real.read(key: key);
    if (modern != null && modern.isNotEmpty) return modern;
    if (!_isMacOs) return modern;
    return _readWithMacOsLegacyFallback(key);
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
    await _real.write(key: key, value: value);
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
    await _real.delete(key: key);
  }

  @override
  Future<Map<String, String>> readAll({
    IOSOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    MacOsOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    return _real.readAll();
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
    await _real.deleteAll();
  }

  @override
  Future<bool> containsKey({
    required String key,
    IOSOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    MacOsOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    return _real.containsKey(key: key);
  }

  // ── options getters (unused but required by the interface) ───────────────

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
  // ignore: avoid_setters_without_getters
  set iOptions(IOSOptions _) {}
  @override
  // ignore: avoid_setters_without_getters
  set aOptions(AndroidOptions _) {}
  @override
  // ignore: avoid_setters_without_getters
  set lOptions(LinuxOptions _) {}
  @override
  // ignore: avoid_setters_without_getters
  set webOptions(WebOptions _) {}
  @override
  // ignore: avoid_setters_without_getters
  set mOptions(MacOsOptions _) {}
  @override
  // ignore: avoid_setters_without_getters
  set wOptions(WindowsOptions _) {}

  @override
  Future<bool> isCupertinoProtectedDataAvailable() async => true;
  @override
  Stream<bool> get onCupertinoProtectedDataAvailabilityChanged =>
      const Stream.empty();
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
