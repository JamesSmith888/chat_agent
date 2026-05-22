import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../constants/app_constants.dart';
import '../../features/chat/data/conversation_repository.dart';

/// Riverpod provider for the task-completion OS notification service.
final taskNotificationServiceProvider = Provider<TaskNotificationService>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return TaskNotificationService(prefs);
});

/// Cross-platform service for showing OS-level notifications when Agent tasks
/// complete while the app is in the background.
///
/// Supported platforms: Android (13+), macOS, Windows.
/// iOS is excluded because the app is Android-first; web is excluded.
///
/// All public methods are fail-open: errors are caught and logged via
/// [debugPrint] — notification delivery must never crash the app.
class TaskNotificationService {
  TaskNotificationService(this._prefs);

  final SharedPreferences _prefs;
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static const String _androidChannelId = 'task_completion';
  static const String _androidChannelName = 'Task Completion';
  static const String _androidChannelDescription =
      'Notifications when AI Agent tasks finish';

  bool _initialized = false;

  /// Whether the user has enabled task-completion notifications.
  bool get isEnabled =>
      _prefs.getBool(AppConstants.taskNotificationEnabledKey) ?? true;

  /// Toggle the notification preference.
  Future<void> setEnabled(bool value) async {
    await _prefs.setBool(AppConstants.taskNotificationEnabledKey, value);
  }

  /// Initialize the notification plugin.  Must be called once at app startup.
  Future<void> initialize() async {
    if (_initialized) return;
    try {
      const androidSettings =
          AndroidInitializationSettings('@mipmap/ic_launcher');
      const darwinSettings = DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );
      const initSettings = InitializationSettings(
        android: androidSettings,
        macOS: darwinSettings,
        iOS: darwinSettings,
      );
      await _plugin.initialize(
        initSettings,
        onDidReceiveNotificationResponse: _onNotificationTapped,
      );
      _initialized = true;
      // Eagerly request notification permission on macOS/Android so that
      // the first background-triggered notification is not silently dropped.
      await requestPermission();
    } catch (e) {
      debugPrint('[TaskNotificationService] initialize failed: $e');
    }
  }

  /// Request notification permission (Android 13+ / macOS).
  /// Returns true if permission was granted (or already granted).
  Future<bool> requestPermission() async {
    try {
      if (!kIsWeb && Platform.isAndroid) {
        final android = _plugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
        final granted = await android?.requestNotificationsPermission();
        return granted ?? false;
      }
      if (!kIsWeb && Platform.isMacOS) {
        final macos = _plugin.resolvePlatformSpecificImplementation<
            MacOSFlutterLocalNotificationsPlugin>();
        final granted = await macos?.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        );
        return granted ?? false;
      }
      // Windows does not require explicit permission.
      return true;
    } catch (e) {
      debugPrint('[TaskNotificationService] requestPermission failed: $e');
      return false;
    }
  }

  /// Show a "task completed" notification.
  Future<void> showTaskCompleted({String? title, String? body}) async {
    if (!isEnabled) return;
    await _show(
      title: title ?? '任务完成',
      body: body ?? 'AI Agent 已完成任务',
    );
  }

  /// Show a "task failed" notification.
  Future<void> showTaskFailed({String? title, String? body}) async {
    if (!isEnabled) return;
    await _show(
      title: title ?? '任务异常',
      body: body ?? 'AI Agent 执行出错，请返回查看',
    );
  }

  // ── Private ────────────────────────────────────────────────────────────────

  Future<void> _show({required String title, required String body}) async {
    if (!_initialized) return;
    try {
      const androidDetails = AndroidNotificationDetails(
        _androidChannelId,
        _androidChannelName,
        channelDescription: _androidChannelDescription,
        importance: Importance.high,
        priority: Priority.high,
      );
      const notificationDetails = NotificationDetails(
        android: androidDetails,
        macOS: DarwinNotificationDetails(),
      );
      await _plugin.show(
        DateTime.now().millisecondsSinceEpoch ~/ 1000,
        title,
        body,
        notificationDetails,
      );
    } catch (e) {
      debugPrint('[TaskNotificationService] show failed: $e');
    }
  }

  void _onNotificationTapped(NotificationResponse response) {
    // Tapping the notification brings the app to the foreground automatically
    // via the system's task manager behavior; no explicit navigation needed.
    debugPrint('[TaskNotificationService] notification tapped: ${response.id}');
  }
}
