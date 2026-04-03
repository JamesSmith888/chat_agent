import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/auth_repository.dart';
import '../domain/auth_response.dart';

sealed class RegisterState {
  const RegisterState();
}

class RegisterInitial extends RegisterState {
  const RegisterInitial();
}

class RegisterLoading extends RegisterState {
  const RegisterLoading();
}

class RegisterSuccess extends RegisterState {
  const RegisterSuccess(this.auth);
  final AuthResponse auth;
}

class RegisterError extends RegisterState {
  const RegisterError(this.message);
  final String message;
}

class RegisterNotifier extends Notifier<RegisterState> {
  @override
  RegisterState build() => const RegisterInitial();

  Future<void> register(String username, String email, String password) async {
    state = const RegisterLoading();
    try {
      final auth = await ref
          .read(authRepositoryProvider)
          .register(username, email, password);
      state = RegisterSuccess(auth);
    } on Exception catch (e) {
      state = RegisterError(_parseError(e));
    }
  }

  String _parseError(Exception e) {
    final msg = e.toString().toLowerCase();
    if (msg.contains('409') || msg.contains('conflict')) {
      return 'Username or email already exists';
    }
    if (msg.contains('400') || msg.contains('bad request')) {
      return 'Please check your input and try again';
    }
    if (msg.contains('socketexception') || msg.contains('connection')) {
      return 'Network error. Please check your connection';
    }
    return 'Registration failed. Please try again';
  }
}

final registerProvider = NotifierProvider<RegisterNotifier, RegisterState>(
  RegisterNotifier.new,
);
