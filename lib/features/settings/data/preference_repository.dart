import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/di/dio_client.dart';

/// REST client for the per-user preference key/value store backed by
/// ``user_preferences`` (Java side, Flyway V29).
///
/// All endpoints are POST-only per ai-chat-service constraint #2.  The
/// server enforces a per-key value whitelist (see
/// ``UserPreferenceService.ALLOWED_VALUES_BY_KEY``); invalid values raise
/// HTTP 400.
class PreferenceRepository {
  PreferenceRepository(this._dio);

  final Dio _dio;

  /// Returns ``null`` when the user has not set the preference (server
  /// returns ``data.value == null``); the agent then falls back to the
  /// env-level default.
  Future<String?> get(String key) async {
    final response = await _dio.post(
      AppConstants.preferenceGetPath,
      data: {'key': key},
    );
    final data =
        (response.data as Map<String, dynamic>)['data'] as Map<String, dynamic>;
    final value = data['value'];
    return value as String?;
  }

  Future<void> set(String key, String value) async {
    await _dio.post(
      AppConstants.preferenceSetPath,
      data: {'key': key, 'value': value},
    );
  }

  Future<void> delete(String key) async {
    await _dio.post(
      AppConstants.preferenceDeletePath,
      data: {'key': key},
    );
  }
}

final preferenceRepositoryProvider = Provider<PreferenceRepository>((ref) {
  return PreferenceRepository(ref.watch(dioProvider));
});
