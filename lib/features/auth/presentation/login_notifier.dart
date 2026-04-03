import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/auth_repository.dart';
import '../domain/auth_response.dart';

sealed class AuthState {
  const AuthState();
}

class AuthInitial extends AuthState {
  const AuthInitial();
}

class AuthLoading extends AuthState {
  const AuthLoading();
}

class AuthSuccess extends AuthState {
  const AuthSuccess(this.auth);
  final AuthResponse auth;
}

class AuthError extends AuthState {
  const AuthError(this.message);
  final String message;
}

class LoginNotifier extends Notifier<AuthState> {
  @override
  AuthState build() => const AuthInitial();

  Future<void> login(String username, String password) async {
    state = const AuthLoading();
    try {
      final auth = await ref
          .read(authRepositoryProvider)
          .login(username, password);
      state = AuthSuccess(auth);
    } on Exception catch (e) {
      state = AuthError(_parseError(e));
    }
  }

  String _parseError(Exception e) {
    final msg = e.toString().toLowerCase();
    if (msg.contains('401') || msg.contains('unauthorized')) {
      return 'Invalid username or password';
    }
    if (msg.contains('socketexception') || msg.contains('connection')) {
      return 'Network error. Please check your connection';
    }
    return 'Login failed. Please try again';
  }
}

final loginProvider = NotifierProvider<LoginNotifier, AuthState>(
  LoginNotifier.new,
);
