import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Creates a [FlutterSecureStorage] instance with appropriate platform options.
///
/// On macOS, [MacOsOptions.useDataProtectionKeyChain] is set to `false` so
/// that the app can read/write the Keychain without the Keychain Sharing
/// entitlement (which requires a Team ID / provisioning profile and is not
/// available in unsigned development builds).  All other platforms use the
/// defaults.
FlutterSecureStorage _createPlatformStorage() {
  if (!kIsWeb && Platform.isMacOS) {
    return const FlutterSecureStorage(
      // ignore: avoid_redundant_argument_values
      mOptions: MacOsOptions(useDataProtectionKeyChain: false),
    );
  }
  return const FlutterSecureStorage();
}

/// A drop-in replacement for [FlutterSecureStorage] that uses the OS-native
/// secure store on every platform:
///
/// - **iOS / Android**: Keychain / Android Keystore (default behaviour).
/// - **macOS**: Keychain without the Keychain Sharing entitlement.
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
    return _real.read(key: key);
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
