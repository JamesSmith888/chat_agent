import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/di/dio_client.dart';
import '../domain/user_search_config.dart';

// Python agent cache-invalidation endpoint (full URL, overrides Dio baseUrl).
final _invalidateCacheUrl =
    '${AppConstants.effectiveAgentBaseUrl}/api/v1/websearch/invalidate-cache';

class WebSearchRepository {
  WebSearchRepository(this._dio);

  final Dio _dio;

  /// Returns the currently active search config, or null if none.
  Future<UserSearchConfig?> getActive() async {
    final response = await _dio.post(
      '${AppConstants.apiPrefix}/websearch/active',
    );
    final data = (response.data as Map<String, dynamic>)['data'];
    if (data == null) return null;
    return UserSearchConfig.fromJson(data as Map<String, dynamic>);
  }

  /// List all saved search configs (keys masked).
  Future<List<UserSearchConfig>> list() async {
    final response = await _dio.post(
      '${AppConstants.apiPrefix}/websearch/list',
    );
    final data =
        (response.data as Map<String, dynamic>)['data'] as Map<String, dynamic>;
    final configs = data['configs'] as List<dynamic>;
    return configs
        .map((c) => UserSearchConfig.fromJson(c as Map<String, dynamic>))
        .toList();
  }

  /// Save (upsert) a web search API key for [provider].
  Future<UserSearchConfig> save({
    required String provider,
    required String apiKey,
  }) async {
    final response = await _dio.post(
      '${AppConstants.apiPrefix}/websearch/save',
      data: {'provider': provider, 'apiKey': apiKey},
    );
    final data =
        (response.data as Map<String, dynamic>)['data'] as Map<String, dynamic>;
    _invalidateAgentCache();
    return UserSearchConfig.fromJson(data);
  }

  /// Activate a specific config by ID.
  Future<UserSearchConfig> activate(String id) async {
    final response = await _dio.post(
      '${AppConstants.apiPrefix}/websearch/activate',
      data: {'id': id},
    );
    final data =
        (response.data as Map<String, dynamic>)['data'] as Map<String, dynamic>;
    _invalidateAgentCache();
    return UserSearchConfig.fromJson(data);
  }

  /// Deactivate all configs (revert to free DuckDuckGo).
  Future<void> deactivateAll() async {
    await _dio.post('${AppConstants.apiPrefix}/websearch/deactivate');
    _invalidateAgentCache();
  }

  /// Delete a config by ID.
  Future<void> delete(String id) async {
    await _dio.post(
      '${AppConstants.apiPrefix}/websearch/delete',
      data: {'id': id},
    );
    _invalidateAgentCache();
  }

  /// Fire-and-forget: tell the Python agent to clear its per-user search cache.
  void _invalidateAgentCache() {
    _dio
        .post(_invalidateCacheUrl)
        .catchError(
          (Object _) =>
              Response<dynamic>(requestOptions: RequestOptions(path: '')),
        );
  }
}

final webSearchRepositoryProvider = Provider<WebSearchRepository>((ref) {
  return WebSearchRepository(ref.watch(dioProvider));
});
