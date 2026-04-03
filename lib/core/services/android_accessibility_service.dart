import 'dart:io' show Platform;

import 'package:flutter/services.dart';

/// Dart wrapper around the native ``com.chat.chat_agent/accessibility``
/// MethodChannel and ``com.chat.chat_agent/accessibility_events`` EventChannel
/// on Android.
///
/// All methods are no-ops (returning stub values) on non-Android platforms,
/// so call sites do not need platform guards beyond the Settings UI.
class AndroidAccessibilityService {
  static const _channel = MethodChannel('com.chat.chat_agent/accessibility');
  static const _eventChannel = EventChannel(
    'com.chat.chat_agent/accessibility_events',
  );

  static Stream<String>? _stateStream;

  /// Broadcast stream of connectivity events from the native service.
  ///
  /// Emits `"connected"` when [AgentAccessibilityService] binds and
  /// `"disconnected"` when it unbinds.  Empty stream on non-Android platforms.
  ///
  /// Subscribe in the Settings tile to update the status indicator in real
  /// time without polling.
  static Stream<String> get onStateChanged {
    if (!Platform.isAndroid) return const Stream.empty();
    _stateStream ??= _eventChannel.receiveBroadcastStream().map(
      (event) => event as String,
    );
    return _stateStream!;
  }

  /// True when the Android AccessibilityService is active.
  /// Always returns false on iOS/desktop.
  static Future<bool> isEnabled() async {
    if (!Platform.isAndroid) return false;
    try {
      final result = await _channel.invokeMethod<bool>(
        'isAccessibilityEnabled',
      );
      return result ?? false;
    } on PlatformException {
      return false;
    }
  }

  /// Open the system Accessibility Settings screen so the user can enable
  /// the service.  No-op on non-Android platforms.
  static Future<void> openSettings() async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod<void>('openAccessibilitySettings');
    } on PlatformException {
      // Best-effort — intent may not resolve on some AOSP variants.
    }
  }

  /// Execute an accessibility command and return the raw result map.
  ///
  /// Returns ``{"ok": false, "error": "not_supported"}`` on non-Android
  /// platforms so callers can propagate the error back to the AI agent
  /// without any extra platform checks.
  ///
  /// [command]  One of: screenshot | tap | swipe | type_text | press_key |
  ///                     get_screen_text | find_and_tap | launch_app
  /// [args]     Command-specific arguments (see [AccessibilityPlugin] for schema).
  static Future<Map<String, dynamic>> executeCommand(
    String command, [
    Map<String, dynamic> args = const {},
  ]) async {
    if (!Platform.isAndroid) {
      return {'ok': false, 'data': null, 'error': 'not_supported'};
    }
    try {
      final raw = await _channel.invokeMethod<Map<Object?, Object?>>(
        'executeCommand',
        {'command': command, 'args': args},
      );
      if (raw == null) {
        return {'ok': false, 'data': null, 'error': 'null result from plugin'};
      }
      return raw.map((k, v) => MapEntry(k.toString(), v));
    } on PlatformException catch (e) {
      return {
        'ok': false,
        'data': null,
        'error': e.message ?? 'PlatformException',
      };
    }
  }
}
