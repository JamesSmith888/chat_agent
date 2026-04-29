import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/di/dio_client.dart';
import '../domain/model_info.dart';

class ModelListRepository {
  ModelListRepository(this._agentDio);

  final Dio _agentDio;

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
    return data
        .map((m) => ModelInfo.fromJson(m as Map<String, dynamic>))
        .toList();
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

final modelListRepositoryProvider = Provider<ModelListRepository>((ref) {
  return ModelListRepository(ref.watch(agentDioProvider));
});
