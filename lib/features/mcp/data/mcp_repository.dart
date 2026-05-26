import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/di/dio_client.dart';
import '../domain/mcp_server_config.dart';
import '../domain/mcp_server_detail.dart';

final _mcpInvalidateCacheUrl =
    '${AppConstants.effectiveAgentBaseUrl}/api/v1/mcp/invalidate-cache';

class McpRepository {
  McpRepository(this._dio);

  final Dio _dio;

  /// Fire-and-forget cache invalidation on the Python agent so it picks up
  /// MCP config changes on the very next chat turn.
  void invalidateAgentCache() {
    _dio.post(_mcpInvalidateCacheUrl).ignore();
  }

  Future<McpServerConfig> create({
    required String name,
    required String url,
    bool requiresAuth = false,
    Map<String, String>? headers,
  }) async {
    final response = await _dio.post(
      '${AppConstants.apiPrefix}/mcp/servers/create',
      data: {
        'name': name,
        'url': url,
        if (requiresAuth) 'requiresAuth': true,
        if (headers != null && headers.isNotEmpty) 'headers': headers,
      },
    );
    final data =
        (response.data as Map<String, dynamic>)['data'] as Map<String, dynamic>;
    invalidateAgentCache();
    return McpServerConfig.fromJson(data);
  }

  Future<McpServerConfig> update({
    required String id,
    String? name,
    String? url,
    bool? requiresAuth,
    Map<String, String>? headers,
  }) async {
    final response = await _dio.post(
      '${AppConstants.apiPrefix}/mcp/servers/update',
      data: {
        'id': id,
        if (name != null) 'name': name,
        if (url != null) 'url': url,
        if (requiresAuth != null) 'requiresAuth': requiresAuth,
        if (headers != null) 'headers': headers,
      },
    );
    final data =
        (response.data as Map<String, dynamic>)['data'] as Map<String, dynamic>;
    invalidateAgentCache();
    return McpServerConfig.fromJson(data);
  }

  Future<List<McpServerConfig>> list() async {
    final response = await _dio.post(
      '${AppConstants.apiPrefix}/mcp/servers/list',
    );
    final data =
        (response.data as Map<String, dynamic>)['data'] as Map<String, dynamic>;
    final servers = data['servers'] as List<dynamic>;
    return servers
        .map((s) => McpServerConfig.fromJson(s as Map<String, dynamic>))
        .toList();
  }

  Future<void> delete(String id) async {
    await _dio.post(
      '${AppConstants.apiPrefix}/mcp/servers/delete',
      data: {'id': id},
    );
    invalidateAgentCache();
  }

  Future<McpServerConfig> toggle({
    required String id,
    required bool enabled,
  }) async {
    final response = await _dio.post(
      '${AppConstants.apiPrefix}/mcp/servers/toggle',
      data: {'id': id, 'enabled': enabled},
    );
    final data =
        (response.data as Map<String, dynamic>)['data'] as Map<String, dynamic>;
    invalidateAgentCache();
    return McpServerConfig.fromJson(data);
  }

  Future<McpServerDetail> inspect(String id) async {
    final response = await _dio.post(
      '${AppConstants.apiPrefix}/mcp/servers/inspect',
      data: {'id': id},
    );
    final data =
        (response.data as Map<String, dynamic>)['data'] as Map<String, dynamic>;
    return McpServerDetail.fromJson(data);
  }

  /// Import from standard mcpServers JSON format.
  /// Only entries with a [url] field (Streamable HTTP) are sent.
  /// Entries with [command] are filtered out on the caller side.
  Future<McpServerImportResult> importFromJson(
    List<McpServerImportEntry> entries,
  ) async {
    final response = await _dio.post(
      '${AppConstants.apiPrefix}/mcp/servers/import',
      data: {
        'servers': entries.map((e) => {'name': e.name, 'url': e.url}).toList(),
      },
    );
    final data =
        (response.data as Map<String, dynamic>)['data'] as Map<String, dynamic>;
    final result = McpServerImportResult(
      imported: data['imported'] as int,
      skipped: data['skipped'] as int,
      skippedNames: (data['skippedNames'] as List<dynamic>).cast<String>(),
    );
    if (result.imported > 0) invalidateAgentCache();
    return result;
  }
}

class McpServerImportEntry {
  const McpServerImportEntry({required this.name, required this.url});
  final String name;
  final String url;
}

class McpServerImportResult {
  const McpServerImportResult({
    required this.imported,
    required this.skipped,
    required this.skippedNames,
  });
  final int imported;
  final int skipped;
  final List<String> skippedNames;
}

final mcpRepositoryProvider = Provider<McpRepository>((ref) {
  return McpRepository(ref.read(dioProvider));
});
