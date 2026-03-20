import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Describes a single download progress event emitted by the native layer.
sealed class DownloadEvent {}

class DownloadProgress extends DownloadEvent {
  DownloadProgress(this.progress, this.downloadId);
  /// 0–100, or -1 when total size is unknown.
  final int progress;
  final double downloadId;
}

class DownloadComplete extends DownloadEvent {
  DownloadComplete(this.downloadId);
  final double downloadId;
}

class DownloadFailed extends DownloadEvent {
  DownloadFailed(this.error);
  final String error;
}

/// Flutter-side wrapper around the Android [AppUpdatePlugin] native channels.
///
/// On non-Android platforms all methods are no-ops / return safe defaults so
/// callers do not need platform guards.
class ApkInstaller {
  static const _methodChannel =
      MethodChannel('com.chat.chat_agent/app_update');
  static const _eventChannel =
      EventChannel('com.chat.chat_agent/download_progress');

  /// Starts an APK download via the Android DownloadManager.
  ///
  /// Returns the native download ID, or -1.0 on failure/non-Android.
  Future<double> startDownload(String url, String fileName) async {
    if (!Platform.isAndroid) return -1.0;
    try {
      final id = await _methodChannel.invokeMethod<double>(
        'startDownload',
        {'url': url, 'fileName': fileName},
      );
      return id ?? -1.0;
    } on PlatformException {
      return -1.0;
    }
  }

  /// Triggers the system APK installer for the file identified by [downloadId].
  ///
  /// If the "install unknown apps" permission is missing, redirects the user to
  /// the system settings page instead.
  Future<void> installApk(double downloadId) async {
    if (!Platform.isAndroid) return;
    final canInstall = await canInstallPackages();
    if (!canInstall) {
      await requestInstallPermission();
      return;
    }
    try {
      await _methodChannel.invokeMethod<bool>(
        'installApk',
        {'downloadId': downloadId},
      );
    } on PlatformException {
      // Silently ignore — user will see system error dialog.
    }
  }

  /// Returns true when the app is allowed to install APKs from unknown sources
  /// (always true on Android < 8.0).
  Future<bool> canInstallPackages() async {
    if (!Platform.isAndroid) return false;
    try {
      return await _methodChannel.invokeMethod<bool>('canInstallPackages') ??
          false;
    } on PlatformException {
      return false;
    }
  }

  /// Opens the system "Install unknown apps" settings page for this app.
  Future<void> requestInstallPermission() async {
    if (!Platform.isAndroid) return;
    try {
      await _methodChannel.invokeMethod<bool>('requestInstallPermission');
    } on PlatformException {
      // Ignore.
    }
  }

  /// Cancels the active download.
  Future<void> cancelDownload() async {
    if (!Platform.isAndroid) return;
    try {
      await _methodChannel.invokeMethod<bool>('cancelDownload');
    } on PlatformException {
      // Ignore.
    }
  }

  /// A broadcast [Stream] of [DownloadEvent]s emitted by the native layer.
  ///
  /// Each subscription creates a new EventChannel listener.
  Stream<DownloadEvent> get downloadEvents {
    if (!Platform.isAndroid) return const Stream.empty();
    return _eventChannel.receiveBroadcastStream().map((event) {
      final map = Map<String, dynamic>.from(event as Map);
      final type = map['type'] as String? ?? '';
      switch (type) {
        case 'progress':
          return DownloadProgress(
            (map['progress'] as num?)?.toInt() ?? 0,
            (map['downloadId'] as num?)?.toDouble() ?? -1.0,
          );
        case 'complete':
          return DownloadComplete(
            (map['downloadId'] as num?)?.toDouble() ?? -1.0,
          );
        case 'failed':
        default:
          return DownloadFailed(map['error'] as String? ?? 'Unknown error');
      }
    });
  }
}

final apkInstallerProvider = Provider<ApkInstaller>((ref) => ApkInstaller());
