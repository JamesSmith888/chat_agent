import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/auth_repository.dart';

// ── State ─────────────────────────────────────────────────────────────────────

sealed class ChangePasswordState {
  const ChangePasswordState();
}

class ChangePasswordIdle extends ChangePasswordState {
  const ChangePasswordIdle();
}

class ChangePasswordLoading extends ChangePasswordState {
  const ChangePasswordLoading();
}

class ChangePasswordSuccess extends ChangePasswordState {
  const ChangePasswordSuccess();
}

class ChangePasswordError extends ChangePasswordState {
  const ChangePasswordError(this.message);
  final String message;
}

// ── Notifier ──────────────────────────────────────────────────────────────────

class ChangePasswordNotifier extends Notifier<ChangePasswordState> {
  @override
  ChangePasswordState build() => const ChangePasswordIdle();

  Future<void> changePassword(
      String currentPassword, String newPassword) async {
    state = const ChangePasswordLoading();
    try {
      await ref
          .read(authRepositoryProvider)
          .changePassword(currentPassword, newPassword);
      state = const ChangePasswordSuccess();
    } catch (e) {
      state = ChangePasswordError(
          e.toString().replaceFirst('Exception: ', ''));
    }
  }

  void reset() => state = const ChangePasswordIdle();
}

final changePasswordProvider =
    NotifierProvider<ChangePasswordNotifier, ChangePasswordState>(
        ChangePasswordNotifier.new);
