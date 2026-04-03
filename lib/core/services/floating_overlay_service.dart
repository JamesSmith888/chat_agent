import 'dart:io';

import 'package:flutter/services.dart';

/// Dart wrapper for the native [FloatingOverlayService] and [OverlayPlugin].
///
/// All methods are no-ops on non-Android platforms.
///
/// Usage from chat_notifier:
/// ```dart
/// await FloatingOverlayService.showOverlay();          // start service
/// FloatingOverlayService.updateStatus('Tapping...');   // live status
/// FloatingOverlayService.updateOutput(delta);          // stream text
/// await FloatingOverlayService.showAuthRequest(        // auth prompt on overlay
///   toolName: 'android__tap',
///   description: 'Will tap on the search button',
///   riskLevel: 'low',
/// );
/// await FloatingOverlayService.showCompletion(         // completion panel
///   status: 'completed',
///   summary: '任务执行完成',
/// );
/// await FloatingOverlayService.hideOverlay();          // stop service (hard stop)
/// ```
abstract final class FloatingOverlayService {
  static const _channel = MethodChannel('com.chat.chat_agent/overlay');
  static const _eventChannel = EventChannel(
    'com.chat.chat_agent/overlay_events',
  );

  /// Broadcast stream of overlay events emitted by the native side.
  ///
  /// Currently emits:
  ///   ``{"type": "auth_response", "approved": bool}``
  ///   — fired when the user taps Approve or Deny on the overlay auth panel.
  ///
  /// The stream is a broadcast stream (multiple listeners allowed).
  /// Callers should cancel their subscriptions when no longer needed.
  static Stream<Map<String, dynamic>> get onOverlayEvent {
    if (!Platform.isAndroid) return const Stream.empty();
    return _eventChannel.receiveBroadcastStream().map(
      (event) => Map<String, dynamic>.from(event as Map),
    );
  }

  /// Returns true when the SYSTEM_ALERT_WINDOW permission is granted.
  /// Always false on non-Android platforms.
  static Future<bool> isOverlaySupported() async {
    if (!Platform.isAndroid) return false;
    try {
      return await _channel.invokeMethod<bool>('isOverlaySupported') ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Opens the system settings page where the user can grant the overlay
  /// permission.  No-op on non-Android platforms.
  static Future<void> openOverlayPermissionSettings() async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod<void>('openOverlayPermissionSettings');
    } catch (_) {}
  }

  /// Starts the [FloatingOverlayService] foreground service and shows the
  /// overlay window.  Does nothing if the permission is not granted.
  static Future<void> showOverlay() async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod<void>('showOverlay');
    } catch (_) {}
  }

  /// Stops the [FloatingOverlayService] and removes the overlay window.
  /// This is a hard stop — use [showCompletion] for graceful end-of-turn.
  static Future<void> hideOverlay() async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod<void>('hideOverlay');
    } catch (_) {}
  }

  /// Updates the status label shown in the overlay (e.g. "Tapping search bar").
  /// Fire-and-forget; errors are silently ignored.
  static void updateStatus(String text) {
    if (!Platform.isAndroid) return;
    _channel.invokeMethod<void>('updateStatus', {'text': text}).ignore();
  }

  /// Appends [text] to the scrolling output view in the expanded overlay panel.
  /// Fire-and-forget; errors are silently ignored.
  static void updateOutput(String text) {
    if (!Platform.isAndroid) return;
    _channel.invokeMethod<void>('updateOutput', {'text': text}).ignore();
  }

  /// Switches the overlay to the authorization-request panel.
  ///
  /// Shows [toolName], [description], and a [riskLevel] badge along with
  /// "批准" / "拒绝" buttons.  Button taps are forwarded via [onOverlayEvent].
  ///
  /// This is called instead of [hideOverlay] when an agent interrupt arrives
  /// while the user is in another app (identified by [_suppressBackgroundCancel]
  /// being true in chat_notifier).
  static Future<void> showAuthRequest({
    required String toolName,
    required String description,
    required String riskLevel,
  }) async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod<void>('showAuthRequest', {
        'toolName': toolName,
        'description': description,
        'riskLevel': riskLevel,
      });
    } catch (_) {}
  }

  /// Switches the overlay to the task-completion panel and auto-dismisses
  /// the foreground service after 5 seconds (or when the user taps "关闭").
  ///
  /// [status] is one of: ``"completed"`` | ``"error"`` | ``"interrupted"``.
  /// [summary] is a short (≤ 80 chars) human-readable result description.
  ///
  /// Call this instead of [hideOverlay] at the end of any turn where the
  /// overlay was active so the user can see the outcome before the service stops.
  static Future<void> showCompletion({
    required String status,
    required String summary,
  }) async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod<void>('showCompletion', {
        'status': status,
        'summary': summary,
      });
    } catch (_) {}
  }
}
