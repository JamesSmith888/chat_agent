import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Whether the current platform is a desktop OS (macOS / Windows / Linux).
///
/// On desktop, [FlutterSecureStorage] requires Keychain Sharing + code signing
/// (macOS) or similar native setup. For local-development convenience we fall
/// back to [SharedPreferences] which works out of the box.
bool get _isDesktop =>
    !kIsWeb && (Platform.isMacOS || Platform.isWindows || Platform.isLinux);

/// A drop-in replacement for [FlutterSecureStorage] that delegates to
/// [SharedPreferences] on desktop platforms (where Keychain / credential
/// manager may not be available without a signing identity).
///
/// On mobile (iOS / Android) it delegates to the real [FlutterSecureStorage].
class DesktopSafeStorage implements FlutterSecureStorage {
  DesktopSafeStorage(this._prefs)
    : _real = _isDesktop ? null : const FlutterSecureStorage();

  final SharedPreferences _prefs;
  final FlutterSecureStorage? _real;

  // ── key prefix to avoid collisions with normal SharedPreferences usage ──
  static const _prefix = '_ss_';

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
    if (_real != null) return _real.read(key: key);
    return _prefs.getString('$_prefix$key');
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
    if (_real != null) {
      await _real.write(key: key, value: value);
      return;
    }
    if (value == null) {
      await _prefs.remove('$_prefix$key');
    } else {
      await _prefs.setString('$_prefix$key', value);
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
    if (_real != null) {
      await _real.delete(key: key);
      return;
    }
    await _prefs.remove('$_prefix$key');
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
    if (_real != null) return _real.readAll();
    final result = <String, String>{};
    for (final key in _prefs.getKeys()) {
      if (key.startsWith(_prefix)) {
        final value = _prefs.getString(key);
        if (value != null) {
          result[key.substring(_prefix.length)] = value;
        }
      }
    }
    return result;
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
    if (_real != null) {
      await _real.deleteAll();
      return;
    }
    final keysToRemove = _prefs
        .getKeys()
        .where((k) => k.startsWith(_prefix))
        .toList();
    for (final key in keysToRemove) {
      await _prefs.remove(key);
    }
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
    if (_real != null) return _real.containsKey(key: key);
    return _prefs.containsKey('$_prefix$key');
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
