import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../constants/app_constants.dart';
import '../auth/token_refresh_manager.dart';
import 'desktop_secure_storage.dart';
import '../../features/chat/data/conversation_repository.dart';

/// Registered at app startup to invalidate [authHasTokenProvider] when tokens
/// are cleared. This avoids a circular provider dependency between
/// [tokenRefreshManagerProvider] and [authHasTokenProvider].
VoidCallback? onTokensClearedHook;

/// Intercepts every Dio request to attach the Bearer token and transparently
/// refreshes it on 401 responses.
///
/// Refresh concurrency is handled by [TokenRefreshManager.refreshToken]:
/// only one network call is made per expiry event even when multiple requests
/// get 401 simultaneously.
class AuthInterceptor extends Interceptor {
  AuthInterceptor(this._manager, this._dio);

  final TokenRefreshManager _manager;
  final Dio _dio;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final token = await _manager.getAccessToken();
    if (token != null) {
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
      // Delegate to the manager — concurrent 401s share a single refresh call.
      final newToken = await _manager.refreshToken();
      if (newToken != null) {
        // Retry the original request with the freshly acquired token.
        final options = err.requestOptions;
        options.headers['Authorization'] = 'Bearer $newToken';
        try {
          final retryResponse = await _dio.fetch(options);
          return handler.resolve(retryResponse);
        } catch (retryErr) {
          // Retry itself failed — forward the new error.
          if (retryErr is DioException) {
            return handler.next(retryErr);
          }
          return handler.next(err);
        }
      }
      // refreshToken() returned null → session cleared, propagate the 401.
    }
    handler.next(err);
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

/// Generates a short 8-char request ID for cross-service log correlation.
/// Used by [RequestIdInterceptor] and SSE streaming Dio instances.
String generateRequestId() => const Uuid().v4().substring(0, 8);

/// Injects a unique `X-Request-Id` header into every outgoing request for
/// cross-service log correlation.  The ID is a short 8-char UUID prefix —
/// compact enough for log grep yet sufficient for per-request uniqueness.
class RequestIdInterceptor extends Interceptor {
  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    options.headers['X-Request-Id'] ??= generateRequestId();
    handler.next(options);
  }
}

final dioProvider = Provider<Dio>((ref) {
  final manager = ref.read(tokenRefreshManagerProvider);
  final dio = Dio(
    BaseOptions(
      baseUrl: AppConstants.effectiveBaseUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 10),
      headers: {'Content-Type': 'application/json'},
    ),
  );
  dio.interceptors.addAll([
    RequestIdInterceptor(),
    ErrorInterceptor(),
    AuthInterceptor(manager, dio),
  ]);
  return dio;
});

final secureStorageProvider = Provider<FlutterSecureStorage>(
  (ref) => DesktopSafeStorage(ref.read(sharedPreferencesProvider)),
);

/// Singleton [TokenRefreshManager] — one instance per app lifecycle.
/// The [onTokensCleared] callback is wired here to avoid a circular
/// dependency between this provider and [authHasTokenProvider].
final tokenRefreshManagerProvider = Provider<TokenRefreshManager>((ref) {
  final storage = ref.read(secureStorageProvider);
  final manager = TokenRefreshManager(
    storage: storage,
    businessBaseUrl: AppConstants.effectiveBaseUrl,
    onTokensCleared: () => onTokensClearedHook?.call(),
  );
  return manager;
});

/// A Dio instance targeting the Python agent service.
/// Automatically injects the user's JWT (when available) for endpoints that
/// require authentication (e.g. POST /api/v1/models/list).
final agentDioProvider = Provider<Dio>((ref) {
  final manager = ref.read(tokenRefreshManagerProvider);
  final dio = Dio(
    BaseOptions(
      baseUrl: AppConstants.effectiveAgentBaseUrl,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 30),
      headers: {'Content-Type': 'application/json'},
    ),
  );
  dio.interceptors.addAll([
    RequestIdInterceptor(),
    ErrorInterceptor(),
    AuthInterceptor(manager, dio),
  ]);
  return dio;
});
