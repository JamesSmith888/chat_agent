import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/di/dio_client.dart';

// Python agent settings-refresh endpoint (full URL, overrides Dio baseUrl).
final _refreshAgentSettingsUrl =
    '${AppConstants.effectiveAgentBaseUrl}/api/v1/system-settings/refresh';

/// A single system setting returned by Java admin endpoints.
class SystemSettingItem {
  SystemSettingItem({
    required this.key,
    required this.value,
    required this.category,
    required this.valueType,
    required this.description,
  });

  factory SystemSettingItem.fromJson(Map<String, dynamic> json) {
    return SystemSettingItem(
      key: json['key'] as String,
      value: json['value'] as String,
      category: json['category'] as String,
      valueType: json['valueType'] as String,
      description: json['description'] as String? ?? '',
    );
  }

  final String key;
  final String value;
  final String category;
  final String valueType;
  final String description;
}

/// REST client for the admin-facing system-settings endpoints
/// (Java ``SystemSettingAdminController``).
///
/// All endpoints are POST-only per ai-chat-service constraint #2.
class SystemSettingsRepository {
  SystemSettingsRepository(this._dio);

  final Dio _dio;

  static const _basePath = '/api/v1/system-settings/admin';

  /// Fetch all system settings (admin only).
  Future<List<SystemSettingItem>> listAll() async {
    final response = await _dio.post('$_basePath/list');
    final data = response.data as Map<String, dynamic>;
    final items = (data['data'] as List<dynamic>?) ?? [];
    return items
        .cast<Map<String, dynamic>>()
        .map(SystemSettingItem.fromJson)
        .toList();
  }

  /// Update a single setting value.  Returns the updated item.
  Future<SystemSettingItem> update(String key, String value) async {
    final response = await _dio.post(
      '$_basePath/update',
      data: {'key': key, 'value': value},
    );
    final data = response.data as Map<String, dynamic>;
    return SystemSettingItem.fromJson(data['data'] as Map<String, dynamic>);
  }

  /// Notify the Python agent to re-fetch admin settings from Java immediately.
  ///
  /// Uses the same [_dio] instance so [AuthInterceptor] injects the JWT.
  /// The caller awaits this Future before showing a saved state, otherwise a
  /// user can immediately start a chat turn that still observes Python's stale
  /// in-process settings cache.
  Future<bool> refreshAgentSettings() async {
    try {
      final response = await _dio.post(_refreshAgentSettingsUrl);
      final data = response.data;
      if (data is Map<String, dynamic>) {
        return data['ok'] == true;
      }
      return true;
    } catch (_) {
      return false;
    }
  }
}

final systemSettingsRepositoryProvider =
    Provider<SystemSettingsRepository>((ref) {
  return SystemSettingsRepository(ref.watch(dioProvider));
});
