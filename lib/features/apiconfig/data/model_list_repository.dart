import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/di/dio_client.dart';
import '../domain/model_info.dart';

class ModelListRepository {
  ModelListRepository(this._agentDio);

  final Dio _agentDio;
  final Map<String, _CachedModelList> _cache = <String, _CachedModelList>{};
  final Map<String, Future<List<ModelInfo>>> _inFlight =
      <String, Future<List<ModelInfo>>>{};

  static const Duration _cacheTtl = Duration(minutes: 5);
  static const int _maxCacheEntries = 24;

  /// Fetches the available models for the given [provider].
  /// Pass [provider] = `'platform'` to list the server's own configured models
  /// (no [apiKey] required — the server uses its own key).
  /// [apiKey] is optional for other providers — when null the server uses the user's stored active config.
  /// [baseUrl] is required for the `custom` provider.
  ///
  /// Returns a list of [ModelInfo] on success, or throws on network / auth error.
  Future<List<ModelInfo>> listModels({
    required String provider,
    String? apiKey,
    String? baseUrl,
    String? configId,
    bool forceRefresh = false,
  }) async {
    final key = _cacheKey(
      provider: provider,
      apiKey: apiKey,
      baseUrl: baseUrl,
      configId: configId,
    );
    final now = DateTime.now();
    final cached = _cache[key];
    if (!forceRefresh &&
        cached != null &&
        now.difference(cached.storedAt) < _cacheTtl) {
      return List<ModelInfo>.unmodifiable(cached.models);
    }

    final existing = _inFlight[key];
    if (!forceRefresh && existing != null) {
      return existing;
    }

    final future = _fetchAndCacheModels(
      key: key,
      provider: provider,
      apiKey: apiKey,
      baseUrl: baseUrl,
      configId: configId,
    );
    _inFlight[key] = future;
    try {
      return await future;
    } finally {
      if (identical(_inFlight[key], future)) {
        _inFlight.remove(key);
      }
    }
  }

  Future<List<ModelInfo>> _fetchAndCacheModels({
    required String key,
    required String provider,
    String? apiKey,
    String? baseUrl,
    String? configId,
  }) async {
    final response = await _agentDio.post(
      '${AppConstants.apiPrefix}/models/list',
      data: {
        'provider': provider,
        if (apiKey != null && apiKey.isNotEmpty) 'api_key': apiKey,
        if (baseUrl != null && baseUrl.isNotEmpty) 'base_url': baseUrl,
        if (configId != null && configId.isNotEmpty) 'config_id': configId,
      },
    );
    final data =
        (response.data as Map<String, dynamic>)['models'] as List<dynamic>;
    final models = List<ModelInfo>.unmodifiable(
      data.map((m) => ModelInfo.fromJson(m as Map<String, dynamic>)),
    );
    _cache[key] = _CachedModelList(models, DateTime.now());
    _pruneCache();
    return models;
  }

  String _cacheKey({
    required String provider,
    String? apiKey,
    String? baseUrl,
    String? configId,
  }) {
    final apiKeyFingerprint = apiKey != null && apiKey.isNotEmpty
        ? apiKey.hashCode.toString()
        : '';
    return [
      provider.trim().toLowerCase(),
      configId?.trim() ?? '',
      baseUrl?.trim() ?? '',
      apiKeyFingerprint,
    ].join('|');
  }

  void _pruneCache() {
    while (_cache.length > _maxCacheEntries) {
      _cache.remove(_cache.keys.first);
    }
  }

  /// Check whether AI image generation is available for the current user.
  ///
  /// Returns a record with `available`, `provider`, and `model` — or a
  /// fallback "unavailable" result on any network error.
  Future<({bool available, String? provider, String? model})>
  checkImageGenCapability() async {
    try {
      final response = await _agentDio.post(
        '${AppConstants.apiPrefix}/models/image-gen-capability',
      );
      final data = response.data as Map<String, dynamic>;
      return (
        available: data['available'] as bool? ?? false,
        provider: data['provider'] as String?,
        model: data['model'] as String?,
      );
    } catch (_) {
      return (available: false, provider: null, model: null);
    }
  }
}

class _CachedModelList {
  const _CachedModelList(this.models, this.storedAt);

  final List<ModelInfo> models;
  final DateTime storedAt;
}

final modelListRepositoryProvider = Provider<ModelListRepository>((ref) {
  return ModelListRepository(ref.watch(agentDioProvider));
});
