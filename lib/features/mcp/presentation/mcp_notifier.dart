import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/mcp_repository.dart';
import '../domain/mcp_server_config.dart';
import '../domain/mcp_server_detail.dart';

sealed class McpState {}

class McpLoading extends McpState {}

class McpLoaded extends McpState {
  McpLoaded(this.servers);
  final List<McpServerConfig> servers;
}

class McpError extends McpState {
  McpError(this.message);
  final String message;
}

sealed class McpInspectState {}

class McpInspectIdle extends McpInspectState {}

class McpInspectLoading extends McpInspectState {}

class McpInspectLoaded extends McpInspectState {
  McpInspectLoaded(this.detail);
  final McpServerDetail detail;
}

class McpInspectError extends McpInspectState {
  McpInspectError(this.message);
  final String message;
}

class McpNotifier extends StateNotifier<McpState> {
  McpNotifier(this._repo) : super(McpLoading());

  final McpRepository _repo;

  Future<void> load() async {
    state = McpLoading();
    try {
      final servers = await _repo.list();
      state = McpLoaded(servers);
    } catch (e) {
      state = McpError(e.toString());
    }
  }

  Future<String?> create({
    required String name,
    required String url,
    bool requiresAuth = false,
    Map<String, String>? headers,
  }) async {
    try {
      final created = await _repo.create(
        name: name,
        url: url,
        requiresAuth: requiresAuth,
        headers: headers,
      );
      final current = state;
      if (current is McpLoaded) {
        state = McpLoaded([...current.servers, created]);
      }
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  Future<String?> update({
    required String id,
    String? name,
    String? url,
    bool? requiresAuth,
    Map<String, String>? headers,
  }) async {
    try {
      final updated = await _repo.update(
        id: id,
        name: name,
        url: url,
        requiresAuth: requiresAuth,
        headers: headers,
      );
      final current = state;
      if (current is McpLoaded) {
        state = McpLoaded(
          current.servers.map((s) => s.id == id ? updated : s).toList(),
        );
      }
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  Future<String?> delete(String id) async {
    try {
      await _repo.delete(id);
      final current = state;
      if (current is McpLoaded) {
        state = McpLoaded(current.servers.where((s) => s.id != id).toList());
      }
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  Future<String?> toggle(String id, bool enabled) async {
    try {
      final updated = await _repo.toggle(id: id, enabled: enabled);
      final current = state;
      if (current is McpLoaded) {
        state = McpLoaded(
          current.servers.map((s) => s.id == id ? updated : s).toList(),
        );
      }
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  /// Parse standard mcpServers JSON and import only HTTP entries.
  /// Returns (importResult, skippedCommandCount) or an error string.
  Future<({McpServerImportResult result, int commandSkipped})?>
  importFromJsonString(String jsonString) async {
    Map<String, dynamic> parsed;
    try {
      parsed = jsonDecode(jsonString) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }

    final mcpServers = parsed['mcpServers'] as Map<String, dynamic>?;
    if (mcpServers == null || mcpServers.isEmpty) return null;

    final httpEntries = <McpServerImportEntry>[];
    int commandSkipped = 0;

    for (final entry in mcpServers.entries) {
      final cfg = entry.value as Map<String, dynamic>;
      final url = cfg['url'] as String?;
      if (url != null && url.isNotEmpty) {
        httpEntries.add(McpServerImportEntry(name: entry.key, url: url));
      } else {
        commandSkipped++;
      }
    }

    if (httpEntries.isEmpty) {
      return (
        result: McpServerImportResult(
          imported: 0,
          skipped: 0,
          skippedNames: [],
        ),
        commandSkipped: commandSkipped,
      );
    }

    final result = await _repo.importFromJson(httpEntries);
    await load();
    return (result: result, commandSkipped: commandSkipped);
  }
}

final mcpNotifierProvider =
    StateNotifierProvider.autoDispose<McpNotifier, McpState>((ref) {
      final notifier = McpNotifier(ref.read(mcpRepositoryProvider));
      notifier.load();
      return notifier;
    });

class McpInspectNotifier extends StateNotifier<McpInspectState> {
  McpInspectNotifier(this._repo) : super(McpInspectIdle());

  final McpRepository _repo;

  Future<void> inspect(String serverId) async {
    state = McpInspectLoading();
    try {
      final detail = await _repo.inspect(serverId);
      state = McpInspectLoaded(detail);
    } catch (e) {
      state = McpInspectError(e.toString());
    }
  }

  void reset() => state = McpInspectIdle();
}

final mcpInspectProvider = StateNotifierProvider.autoDispose
    .family<McpInspectNotifier, McpInspectState, String>((ref, serverId) {
      return McpInspectNotifier(ref.read(mcpRepositoryProvider));
    });
