import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../../../core/auth/token_refresh_manager.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/di/dio_client.dart';
import '../domain/auth_response.dart';

class AuthRepository {
  AuthRepository(this._dio, this._storage, this._tokenManager);

  final Dio _dio;
  final FlutterSecureStorage _storage;
  final TokenRefreshManager _tokenManager;

  Future<AuthResponse> login(String username, String password) async {
    final response = await _dio.post(
      '${AppConstants.apiPrefix}/auth/login',
      data: {'username': username, 'password': password},
    );
    final data =
        (response.data as Map<String, dynamic>)['data'] as Map<String, dynamic>;
    final auth = AuthResponse.fromJson(data);
    // Sync the manager's cache so the next request is served from memory.
    await _tokenManager.updateTokens(auth.accessToken, auth.refreshToken);
    await _saveUserInfo(auth.user.username, auth.user.email, auth.user.role);
    return auth;
  }

  Future<AuthResponse> register(
    String username,
    String email,
    String password,
  ) async {
    final response = await _dio.post(
      '${AppConstants.apiPrefix}/auth/register',
      data: {'username': username, 'email': email, 'password': password},
    );
    final data =
        (response.data as Map<String, dynamic>)['data'] as Map<String, dynamic>;
    final auth = AuthResponse.fromJson(data);
    await _tokenManager.updateTokens(auth.accessToken, auth.refreshToken);
    await _saveUserInfo(auth.user.username, auth.user.email, auth.user.role);
    return auth;
  }

  Future<void> logout() async {
    // clearTokens() wipes storage + the in-memory cache; skip the callback
    // since the caller will invalidate providers manually.
    await _tokenManager.clearTokens();
  }

  /// Permanently deletes the authenticated user's account.
  /// Requires [password] confirmation. On success, clears all local tokens.
  Future<void> deleteAccount(String password) async {
    await _dio.post(
      '${AppConstants.apiPrefix}/auth/delete-account',
      data: {'password': password},
    );
    await _tokenManager.clearTokens();
  }

  /// Changes the authenticated user's password.
  /// [currentPassword] must match the stored password.
  /// On success the server revokes all refresh tokens; other sessions will be
  /// signed out automatically on their next token refresh.
  Future<void> changePassword(
    String currentPassword,
    String newPassword,
  ) async {
    await _dio.post(
      '${AppConstants.apiPrefix}/auth/change-password',
      data: {'currentPassword': currentPassword, 'newPassword': newPassword},
    );
  }

  Future<bool> hasValidToken() async {
    final token = await _tokenManager.getAccessToken();
    return token != null;
  }

  Future<String?> getUsername() => _storage.read(key: AppConstants.usernameKey);
  Future<String?> getEmail() => _storage.read(key: AppConstants.emailKey);
  Future<String?> getRole() => _storage.read(key: 'user_role');

  Future<void> _saveUserInfo(String username, String email, String role) async {
    await Future.wait([
      _storage.write(key: AppConstants.usernameKey, value: username),
      _storage.write(key: AppConstants.emailKey, value: email),
      _storage.write(key: 'user_role', value: role),
    ]);
  }
}

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(
    ref.read(dioProvider),
    ref.read(secureStorageProvider),
    ref.read(tokenRefreshManagerProvider),
  );
});

/// Global reactive login-state provider. Invalidate after login/logout/register
/// to propagate the change to all watchers across the app.
final authHasTokenProvider = FutureProvider<bool>((ref) async {
  return ref.watch(authRepositoryProvider).hasValidToken();
});
