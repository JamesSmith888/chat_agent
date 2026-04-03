import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../data/apk_installer.dart';
import '../data/update_repository.dart';
import '../domain/app_release.dart';

// ─── State ────────────────────────────────────────────────────────────────────

sealed class UpdateState {
  const UpdateState();
}

class UpdateIdle extends UpdateState {
  const UpdateIdle();
}

class UpdateChecking extends UpdateState {
  const UpdateChecking();
}

class UpdateUpToDate extends UpdateState {
  const UpdateUpToDate();
}

class UpdateAvailable extends UpdateState {
  const UpdateAvailable(this.release);
  final AppRelease release;
}

/// APK is being downloaded. [progress] is 0–100, or -1 when unknown.
class UpdateDownloading extends UpdateState {
  const UpdateDownloading(this.release, this.progress);
  final AppRelease release;
  final int progress;
}

/// Download finished; waiting for the user to tap "Install".
class UpdateReadyToInstall extends UpdateState {
  const UpdateReadyToInstall(this.release, this.downloadId);
  final AppRelease release;
  final double downloadId;
}

class UpdateError extends UpdateState {
  const UpdateError(this.message);
  final String message;
}

// ─── Notifier ─────────────────────────────────────────────────────────────────

class UpdateNotifier extends Notifier<UpdateState> {
  StreamSubscription<DownloadEvent>? _downloadSub;

  @override
  UpdateState build() => const UpdateIdle();

  /// Checks Gitee (then GitHub as fallback) for a newer release.
  Future<void> checkForUpdate() async {
    if (state is UpdateChecking) return;
    state = const UpdateChecking();
    try {
      final info = await PackageInfo.fromPlatform();
      final release = await ref
          .read(updateRepositoryProvider)
          .checkForUpdate(info.version);
      state = release != null
          ? UpdateAvailable(release)
          : const UpdateUpToDate();
    } on Exception catch (e) {
      state = UpdateError(_friendlyError(e));
    }
  }

  /// Starts downloading the APK for the current [UpdateAvailable] release.
  ///
  /// Transitions: UpdateAvailable → UpdateDownloading → UpdateReadyToInstall
  /// (or UpdateError on failure).
  Future<void> startDownload() async {
    final current = state;
    if (current is! UpdateAvailable) return;
    final release = current.release;
    final apkUrl = release.apkDownloadUrl;
    if (apkUrl == null) return;

    state = UpdateDownloading(release, 0);

    final installer = ref.read(apkInstallerProvider);
    final versionName = release.tagName.replaceFirst(RegExp(r'^v'), '');
    final fileName = 'chat_agent-$versionName.apk';

    final downloadId = await installer.startDownload(apkUrl, fileName);
    if (downloadId < 0) {
      state = UpdateError('Failed to start download');
      return;
    }

    _downloadSub?.cancel();
    _downloadSub = installer.downloadEvents.listen(
      (event) {
        switch (event) {
          case DownloadProgress(:final progress):
            if (state is UpdateDownloading) {
              final rel = (state as UpdateDownloading).release;
              state = UpdateDownloading(rel, progress < 0 ? 0 : progress);
            }
          case DownloadComplete(:final downloadId):
            _downloadSub?.cancel();
            _downloadSub = null;
            if (state is UpdateDownloading) {
              final rel = (state as UpdateDownloading).release;
              state = UpdateReadyToInstall(rel, downloadId);
            }
          case DownloadFailed(:final error):
            _downloadSub?.cancel();
            _downloadSub = null;
            state = UpdateError(error);
        }
      },
      onError: (Object e) {
        _downloadSub?.cancel();
        _downloadSub = null;
        state = UpdateError(e.toString());
      },
    );
  }

  /// Triggers the system APK installer for the downloaded file.
  Future<void> installApk() async {
    final current = state;
    if (current is! UpdateReadyToInstall) return;
    await ref.read(apkInstallerProvider).installApk(current.downloadId);
  }

  /// Cancels an in-progress download and returns to [UpdateAvailable].
  Future<void> cancelDownload() async {
    final current = state;
    if (current is! UpdateDownloading) return;
    _downloadSub?.cancel();
    _downloadSub = null;
    await ref.read(apkInstallerProvider).cancelDownload();
    state = UpdateAvailable(current.release);
  }

  String _friendlyError(Exception e) {
    final msg = e.toString().toLowerCase();
    if (msg.contains('socketexception') ||
        msg.contains('failed host lookup') ||
        msg.contains('network')) {
      return 'Network error. Please check your connection';
    }
    if (msg.contains('timeout')) {
      return 'Request timed out. Please try again';
    }
    if (msg.contains('404') ||
        msg.contains('not found') ||
        msg.contains('403') ||
        msg.contains('forbidden')) {
      return 'Release repository not accessible. Please ensure the repo is public on Gitee';
    }
    return 'Failed to check for updates. Please try again';
  }
}

final updateProvider = NotifierProvider<UpdateNotifier, UpdateState>(
  UpdateNotifier.new,
);
