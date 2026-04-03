import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/services.dart';

/// Dart wrapper around the native `com.chat.chat_agent/pip` MethodChannel
/// and `com.chat.chat_agent/pip_events` EventChannel on Android.
///
/// All methods are no-ops (returning stub values) on non-Android platforms.
class PipService {
  static const _method = MethodChannel('com.chat.chat_agent/pip');
  static const _event = EventChannel('com.chat.chat_agent/pip_events');

  static Stream<bool>? _pipStream;

  /// Stream that emits `true` when the app enters PiP and `false` when it
  /// exits.  Returns an empty stream on non-Android platforms.
  static Stream<bool> get onPipModeChanged {
    if (!Platform.isAndroid) return const Stream.empty();
    _pipStream ??= _event.receiveBroadcastStream().map(
      (event) => event as bool,
    );
    return _pipStream!;
  }

  /// Whether the device supports Picture-in-Picture mode.
  /// Always returns `false` on non-Android platforms.
  static Future<bool> isPipSupported() async {
    if (!Platform.isAndroid) return false;
    try {
      final result = await _method.invokeMethod<bool>('isPipSupported');
      return result ?? false;
    } on PlatformException {
      return false;
    }
  }

  /// Request to enter PiP mode.  Returns `true` if the system accepted.
  /// No-op (returns `false`) on non-Android platforms.
  static Future<bool> enterPipMode() async {
    if (!Platform.isAndroid) return false;
    try {
      final result = await _method.invokeMethod<bool>('enterPipMode');
      return result ?? false;
    } on PlatformException {
      return false;
    }
  }
}
