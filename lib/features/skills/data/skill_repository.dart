import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/di/dio_client.dart';
import '../domain/user_skill.dart';

// Python agent cache-invalidation endpoint (full URL, overrides Dio baseUrl).
final _invalidateCacheUrl =
    '${AppConstants.effectiveAgentBaseUrl}/api/v1/skills/invalidate-cache';

class SkillRepository {
  SkillRepository(this._dio);

  final Dio _dio;

  Future<UserSkill> create({
    required String name,
    required String description,
    required String body,
    String? license,
    String? compatibility,
    Map<String, dynamic>? metadata,
    String? allowedTools,
    List<Map<String, String>>? files, // [{filename, content}, ...]
  }) async {
    final response = await _dio.post(
      '${AppConstants.apiPrefix}/skills/create',
      data: {
        'name': name,
        'description': description,
        'body': body,
        if (license != null) 'license': license,
        if (compatibility != null) 'compatibility': compatibility,
        if (metadata != null) 'metadata': metadata,
        if (allowedTools != null) 'allowedTools': allowedTools,
        if (files != null) 'files': files,
      },
    );
    final data =
        (response.data as Map<String, dynamic>)['data'] as Map<String, dynamic>;
    invalidateAgentCache();
    return UserSkill.fromJson(data);
  }

  Future<List<UserSkill>> list() async {
    final response = await _dio.post('${AppConstants.apiPrefix}/skills/list');
    final data =
        (response.data as Map<String, dynamic>)['data'] as Map<String, dynamic>;
    final skills = data['skills'] as List<dynamic>;
    return skills
        .map((s) => UserSkill.fromJson(s as Map<String, dynamic>))
        .toList();
  }

  Future<UserSkill> update({
    required String id,
    required String description,
    required String body,
    String? license,
    String? compatibility,
    Map<String, dynamic>? metadata,
    String? allowedTools,
    List<Map<String, String>>? files, // null = leave unchanged, [] = delete all
  }) async {
    final response = await _dio.post(
      '${AppConstants.apiPrefix}/skills/update',
      data: {
        'id': id,
        'description': description,
        'body': body,
        if (license != null) 'license': license,
        if (compatibility != null) 'compatibility': compatibility,
        'metadata': metadata, // always include — Java sets null when absent
        'allowedTools': allowedTools, // always include — Java sets null when absent
        'files': files, // explicitly pass null/list (full replace semantics)
      },
    );
    final data =
        (response.data as Map<String, dynamic>)['data'] as Map<String, dynamic>;
    invalidateAgentCache();
    return UserSkill.fromJson(data);
  }

  Future<void> delete(String id) async {
    await _dio.post(
      '${AppConstants.apiPrefix}/skills/delete',
      data: {'id': id},
    );
    invalidateAgentCache();
  }

  Future<UserSkill> toggle({required String id, required bool enabled}) async {
    final response = await _dio.post(
      '${AppConstants.apiPrefix}/skills/toggle',
      data: {'id': id, 'enabled': enabled},
    );
    final data =
        (response.data as Map<String, dynamic>)['data'] as Map<String, dynamic>;
    invalidateAgentCache();
    return UserSkill.fromJson(data);
  }

  /// Fetch the full content of a single bundled skill file (Tier-3 lazy load).
  Future<String> getFileContent({
    required String skillId,
    required String filename,
  }) async {
    final response = await _dio.post(
      '${AppConstants.apiPrefix}/skills/file/content',
      data: {'skillId': skillId, 'filename': filename},
    );
    final data =
        (response.data as Map<String, dynamic>)['data'] as Map<String, dynamic>;
    return data['content'] as String? ?? '';
  }

  /// Fire-and-forget: notify the Python agent to evict this user's skill cache.
  /// Uses the same [_dio] instance so [AuthInterceptor] injects the JWT.
  /// Errors are silently swallowed — a stale cache is better than a crash.
  /// Public so marketplace install/uninstall can also trigger invalidation.
  void invalidateAgentCache() {
    _dio.post(_invalidateCacheUrl).ignore();
  }
}

final skillRepositoryProvider = Provider<SkillRepository>((ref) {
  return SkillRepository(ref.read(dioProvider));
});
