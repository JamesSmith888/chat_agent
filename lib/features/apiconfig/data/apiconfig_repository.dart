import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/di/dio_client.dart';
import '../domain/user_api_config.dart';

// Python agent cache-invalidation endpoint (full URL, overrides Dio baseUrl).
const _invalidateCacheUrl =
    '${AppConstants.agentBaseUrl}/api/v1/apiconfig/invalidate-cache';

class ApiConfigRepository {
  ApiConfigRepository(this._dio);

  final Dio _dio;

  Future<UserApiConfig?> getActive() async {
    final response = await _dio.post(
      '${AppConstants.apiPrefix}/apiconfig/active',
    );
    final data = (response.data as Map<String, dynamic>)['data'];
    if (data == null) return null;
    return UserApiConfig.fromJson(data as Map<String, dynamic>);
  }

  Future<List<UserApiConfig>> list() async {
    final response = await _dio.post(
      '${AppConstants.apiPrefix}/apiconfig/list',
    );
    final data = (response.data as Map<String, dynamic>)['data'] as Map<String, dynamic>;
    final configs = data['configs'] as List<dynamic>;
    return configs
        .map((c) => UserApiConfig.fromJson(c as Map<String, dynamic>))
        .toList();
  }

  Future<UserApiConfig> save({
    required String provider,
    String? apiKey,           // null = keep existing key (edit mode)
    required String model,
    String? baseUrl,
    String? displayName,
    bool supportsVision = true,
  }) async {
    final response = await _dio.post(
      '${AppConstants.apiPrefix}/apiconfig/save',
      data: {
        'provider': provider,
        if (apiKey != null && apiKey.isNotEmpty) 'apiKey': apiKey,
        'model': model,
        if (baseUrl != null && baseUrl.isNotEmpty) 'baseUrl': baseUrl,
        if (displayName != null && displayName.isNotEmpty) 'displayName': displayName,
        'supportsVision': supportsVision,
      },
    );
    final data = (response.data as Map<String, dynamic>)['data'] as Map<String, dynamic>;
    _invalidateAgentCache();
    return UserApiConfig.fromJson(data);
  }

  Future<UserApiConfig> activate(String id) async {
    final response = await _dio.post(
      '${AppConstants.apiPrefix}/apiconfig/activate',
      data: {'id': id},
    );
    final data = (response.data as Map<String, dynamic>)['data'] as Map<String, dynamic>;
    _invalidateAgentCache();
    return UserApiConfig.fromJson(data);
  }

  Future<void> delete(String id) async {
    await _dio.post(
      '${AppConstants.apiPrefix}/apiconfig/delete',
      data: {'id': id},
    );
    _invalidateAgentCache();
  }

  Future<void> deactivate() async {
    await _dio.post('${AppConstants.apiPrefix}/apiconfig/deactivate');
    _invalidateAgentCache();
  }

  /// Fire-and-forget: notify the Python agent to evict this user's API config cache.
  /// Uses the same [_dio] instance so [AuthInterceptor] injects the JWT.
  /// Errors are silently swallowed — a stale cache is better than a crash.
  void _invalidateAgentCache() {
    _dio.post(_invalidateCacheUrl).ignore();
  }
}

final apiConfigRepositoryProvider = Provider<ApiConfigRepository>((ref) {
  return ApiConfigRepository(ref.watch(dioProvider));
});
