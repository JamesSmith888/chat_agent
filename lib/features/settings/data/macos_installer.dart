import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'apk_installer.dart'; // reuse DownloadEvent, DownloadProgress, DownloadComplete, DownloadFailed

/// Flutter-side installer for macOS DMG/PKG updates.
///
/// Downloads the update package to [Directory.systemTemp] using Dio, reports
/// progress via [downloadEvents], and opens the file with the system `open`
/// command when ready — mounting the DMG and presenting the standard
/// drag-to-Applications install flow.
///
/// On non-macOS platforms all operations are no-ops so callers need no
/// platform guards.
class MacOsInstaller {
  MacOsInstaller();

  final _controller = StreamController<DownloadEvent>.broadcast();
  CancelToken? _cancelToken;
  String? _filePath;

  /// Path to the fully downloaded file; populated after a [DownloadComplete]
  /// event is emitted. Null otherwise.
  String? get filePath => _filePath;

  /// A broadcast [Stream] of [DownloadEvent]s emitted during the download.
  Stream<DownloadEvent> get downloadEvents => _controller.stream;

  /// Begins downloading [url] to `<temp>/<fileName>` in the background.
  ///
  /// Emits [DownloadProgress] events (0–100, or -1 when total size unknown),
  /// followed by [DownloadComplete] or [DownloadFailed]. Returns immediately;
  /// subscribe to [downloadEvents] before calling to receive all events.
  Future<void> startDownload(String url, String fileName) async {
    if (!Platform.isMacOS) return;

    _filePath = null;
    _cancelToken?.cancel('Restarted');
    _cancelToken = CancelToken();

    final destPath = '${Directory.systemTemp.path}/$fileName';

    // Remove stale file from a previous failed attempt.
    final existing = File(destPath);
    if (existing.existsSync()) {
      try {
        existing.deleteSync();
      } catch (_) {}
    }

    final dio = Dio(
      BaseOptions(
        receiveTimeout: const Duration(minutes: 15),
        headers: {
          'User-Agent': 'chat-agent-macos-updater',
          'Accept': '*/*',
        },
      ),
    );

    try {
      await dio.download(
        url,
        destPath,
        cancelToken: _cancelToken,
        onReceiveProgress: (received, total) {
          if (_controller.isClosed) return;
          final progress = total > 0 ? ((received / total) * 100).toInt() : -1;
          _controller.add(DownloadProgress(progress, 0.0));
        },
      );

      _filePath = destPath;
      if (!_controller.isClosed) {
        _controller.add(DownloadComplete(0.0));
      }
    } on DioException catch (e) {
      if (_controller.isClosed) return;
      if (CancelToken.isCancel(e)) {
        _controller.add(DownloadFailed('Download cancelled'));
      } else {
        final msg = e.message ?? e.error?.toString() ?? 'Download failed';
        _controller.add(DownloadFailed(msg));
      }
    } catch (e) {
      if (!_controller.isClosed) {
        _controller.add(DownloadFailed(e.toString()));
      }
    }
  }

  /// Opens [path] with the macOS `open` command.
  ///
  /// For `.dmg` files this mounts the disk image and brings the Finder
  /// window to the foreground so the user can drag the app to Applications.
  Future<void> openFile(String path) async {
    if (!Platform.isMacOS) return;
    await Process.run('open', [path]);
  }

  /// Cancels the active download and clears the download state.
  void cancelDownload() {
    _cancelToken?.cancel('Cancelled by user');
    _cancelToken = null;
    _filePath = null;
  }

  /// Releases resources. Must be called when the installer is no longer needed.
  void dispose() {
    _cancelToken?.cancel();
    if (!_controller.isClosed) _controller.close();
  }
}

final macOsInstallerProvider = Provider<MacOsInstaller>((ref) {
  final installer = MacOsInstaller();
  ref.onDispose(installer.dispose);
  return installer;
});
