import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/di/dio_client.dart';
import '../domain/user_api_config.dart';

// Python agent cache-invalidation endpoint (full URL, overrides Dio baseUrl).
final _invalidateCacheUrl =
    '${AppConstants.effectiveAgentBaseUrl}/api/v1/apiconfig/invalidate-cache';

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
    final data =
        (response.data as Map<String, dynamic>)['data'] as Map<String, dynamic>;
    final configs = data['configs'] as List<dynamic>;
    return configs
        .map((c) => UserApiConfig.fromJson(c as Map<String, dynamic>))
        .toList();
  }

  /// Create a new API config. Does **not** auto-activate — caller must call
  /// [activate] explicitly if the new config should become active.
  Future<UserApiConfig> create({
    required String provider,
    required String apiKey,
    String? model,
    String? baseUrl,
    String? label,
    bool supportsVision = true,
    bool enableThinking = false,
    String? visionModel,
    int? contextWindow,
  }) async {
    final response = await _dio.post(
      '${AppConstants.apiPrefix}/apiconfig/create',
      data: {
        'provider': provider,
        'apiKey': apiKey,
        if (model != null && model.isNotEmpty) 'model': model,
        if (baseUrl != null && baseUrl.isNotEmpty) 'baseUrl': baseUrl,
        if (label != null && label.isNotEmpty) 'label': label,
        'supportsVision': supportsVision,
        'enableThinking': enableThinking,
        if (visionModel != null && visionModel.isNotEmpty)
          'visionModel': visionModel,
        if (contextWindow != null) 'contextWindow': contextWindow,
      },
    );
    final data =
        (response.data as Map<String, dynamic>)['data'] as Map<String, dynamic>;
    _invalidateAgentCache();
    return UserApiConfig.fromJson(data);
  }

  /// Update an existing API config by [id].  All fields except [provider] are
  /// optional — pass null to keep the existing value.
  ///
  /// **Context window semantics**:
  /// - [contextWindow] = `null` → keep the existing value (default).
  /// - [contextWindow] = positive int → user-supplied override.
  /// - [clearContextWindow] = `true` → revert to auto-resolution by the
  ///   Python agent (sends `0` as the explicit-clear sentinel; backend
  ///   stores `null`).  When set, [contextWindow] is ignored.
  Future<UserApiConfig> update({
    required String id,
    String? apiKey,
    String? model,
    String? baseUrl,
    String? label,
    bool? supportsVision,
    bool? enableThinking,
    String? visionModel,
    int? contextWindow,
    bool clearContextWindow = false,
  }) async {
    final response = await _dio.post(
      '${AppConstants.apiPrefix}/apiconfig/update',
      data: {
        'id': id,
        if (apiKey != null && apiKey.isNotEmpty) 'apiKey': apiKey,
        if (model != null) 'model': model,
        if (baseUrl != null) 'baseUrl': baseUrl,
        if (label != null) 'label': label,
        if (supportsVision != null) 'supportsVision': supportsVision,
        if (enableThinking != null) 'enableThinking': enableThinking,
        if (visionModel != null) 'visionModel': visionModel,
        // 0 is the backend sentinel for "explicitly clear & revert to auto".
        if (clearContextWindow) 'contextWindow': 0
        else if (contextWindow != null) 'contextWindow': contextWindow,
      },
    );
    final data =
        (response.data as Map<String, dynamic>)['data'] as Map<String, dynamic>;
    _invalidateAgentCache();
    return UserApiConfig.fromJson(data);
  }

  Future<UserApiConfig> activate(String id) async {
    final response = await _dio.post(
      '${AppConstants.apiPrefix}/apiconfig/activate',
      data: {'id': id},
    );
    final data =
        (response.data as Map<String, dynamic>)['data'] as Map<String, dynamic>;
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
