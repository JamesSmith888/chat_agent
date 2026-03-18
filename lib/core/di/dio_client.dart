import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../constants/app_constants.dart';

/// Registered at app startup to invalidate [authHasTokenProvider] when tokens
/// are cleared by [AuthInterceptor]. This avoids a circular provider dependency.
VoidCallback? onTokensClearedHook;

class AuthInterceptor extends Interceptor {
  AuthInterceptor(this._storage, this._dio, {this.onTokensCleared});

  final FlutterSecureStorage _storage;
  final Dio _dio;
  final VoidCallback? onTokensCleared;

  /// In-memory cache so we only hit the Keychain / EncryptedSharedPreferences
  /// once per interceptor lifetime instead of on every HTTP request.
  /// Cleared on logout or failed refresh; updated after a successful refresh.
  String? _cachedToken;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    // Read from secure storage only on the first call; reuse the cached value
    // afterwards to avoid the ~100-500 ms Keychain / ESP overhead per request.
    _cachedToken ??= await _storage.read(key: AppConstants.accessTokenKey);
    final token = _cachedToken;
    if (token != null && token.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    if (err.response?.statusCode == 401) {
      final refreshToken =
          await _storage.read(key: AppConstants.refreshTokenKey);

      if (refreshToken != null && refreshToken.isNotEmpty) {
        try {
          final refreshDio = Dio(BaseOptions(
            baseUrl: AppConstants.baseUrl,
            connectTimeout: const Duration(seconds: 10),
            receiveTimeout: const Duration(seconds: 10),
            headers: {'Content-Type': 'application/json'},
          ));

          final refreshResponse = await refreshDio.post(
            '${AppConstants.apiPrefix}/auth/refresh',
            data: {'refreshToken': refreshToken},
          );

          final data = (refreshResponse.data as Map<String, dynamic>)['data']
              as Map<String, dynamic>;
          final newAccessToken = data['accessToken'] as String;
          final newRefreshToken = data['refreshToken'] as String;

          await _storage.write(
              key: AppConstants.accessTokenKey, value: newAccessToken);
          await _storage.write(
              key: AppConstants.refreshTokenKey, value: newRefreshToken);
          // Update in-memory cache so subsequent requests use the new token.
          _cachedToken = newAccessToken;

          // Retry the original request with the new token.
          final options = err.requestOptions;
          options.headers['Authorization'] = 'Bearer $newAccessToken';

          final retryResponse = await _dio.fetch(options);
          return handler.resolve(retryResponse);
        } catch (_) {
          // Refresh failed — clear tokens so the user is treated as logged out.
          await _clearTokens();
        }
      } else {
        await _clearTokens();
      }
    }

    handler.next(err);
  }

  Future<void> _clearTokens() async {
    _cachedToken = null;
    await _storage.delete(key: AppConstants.accessTokenKey);
    await _storage.delete(key: AppConstants.refreshTokenKey);
    await _storage.delete(key: AppConstants.usernameKey);
    await _storage.delete(key: AppConstants.emailKey);
    onTokensCleared?.call();
  }
}

class ErrorInterceptor extends Interceptor {
  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final statusCode = err.response?.statusCode;
    final message = switch (statusCode) {
      400 => 'Bad request',
      401 => 'Unauthorized',
      403 => 'Forbidden',
      404 => 'Resource not found',
      409 => 'Conflict',
      422 => 'Validation error',
      500 => 'Server error',
      _ => err.message ?? 'Unknown error',
    };
    handler.next(
      DioException(
        requestOptions: err.requestOptions,
        response: err.response,
        type: err.type,
        error: message,
        message: message,
      ),
    );
  }
}

final dioProvider = Provider<Dio>((ref) {
  final storage = ref.read(secureStorageProvider);
  final dio = Dio(BaseOptions(
    baseUrl: AppConstants.baseUrl,
    connectTimeout: const Duration(seconds: 10),
    receiveTimeout: const Duration(seconds: 10),
    headers: {'Content-Type': 'application/json'},
  ));
  dio.interceptors.addAll([
    ErrorInterceptor(),
    AuthInterceptor(
      storage,
      dio,
      onTokensCleared: () => onTokensClearedHook?.call(),
    ),
  ]);
  return dio;
});

final secureStorageProvider = Provider<FlutterSecureStorage>(
  (_) => const FlutterSecureStorage(),
);

/// A Dio instance targeting the Python agent service.
/// Automatically injects the user's JWT (when available) for endpoints that
/// require authentication (e.g. POST /api/v1/models/list).
final agentDioProvider = Provider<Dio>((ref) {
  final storage = ref.read(secureStorageProvider);
  final dio = Dio(BaseOptions(
    baseUrl: AppConstants.agentBaseUrl,
    connectTimeout: const Duration(seconds: 15),
    receiveTimeout: const Duration(seconds: 30),
    headers: {'Content-Type': 'application/json'},
  ));
  dio.interceptors.addAll([
    ErrorInterceptor(),
    AuthInterceptor(
      storage,
      dio,
      onTokensCleared: () => onTokensClearedHook?.call(),
    ),
  ]);
  return dio;
});
