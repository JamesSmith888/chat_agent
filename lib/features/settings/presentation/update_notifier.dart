import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';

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

class UpdateError extends UpdateState {
  const UpdateError(this.message);
  final String message;
}

// ─── Notifier ─────────────────────────────────────────────────────────────────

class UpdateNotifier extends Notifier<UpdateState> {
  @override
  UpdateState build() => const UpdateIdle();

  /// Checks Gitee (then GitHub as fallback) for a newer release.
  ///
  /// Transitions: idle/error/upToDate/available → checking → available|upToDate|error.
  /// No-op while already checking.
  Future<void> checkForUpdate() async {
    if (state is UpdateChecking) return;
    state = const UpdateChecking();
    try {
      final info = await PackageInfo.fromPlatform();
      final release = await ref
          .read(updateRepositoryProvider)
          .checkForUpdate(info.version);
      state =
          release != null ? UpdateAvailable(release) : const UpdateUpToDate();
    } on Exception catch (e) {
      state = UpdateError(_friendlyError(e));
    }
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

final updateProvider =
    NotifierProvider<UpdateNotifier, UpdateState>(UpdateNotifier.new);
