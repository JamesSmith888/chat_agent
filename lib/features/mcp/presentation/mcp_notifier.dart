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

  /// Parse standard mcpServers JSON and import HTTP entries.
  /// On desktop, also returns stdio (command-based) entries for the caller to
  /// add to [LocalMcpNotifier].
  ///
  /// Returns null on JSON parse failure.
  Future<({McpServerImportResult result, int commandSkipped, List<({String name, String command, List<String> args})> stdioEntries})?>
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
    final stdioEntries = <({String name, String command, List<String> args})>[];

    for (final entry in mcpServers.entries) {
      final cfg = entry.value as Map<String, dynamic>;
      final url = cfg['url'] as String?;
      final command = cfg['command'] as String?;
      if (url != null && url.isNotEmpty) {
        httpEntries.add(McpServerImportEntry(name: entry.key, url: url));
      } else if (command != null && command.isNotEmpty) {
        // Stdio entry — collect for desktop import, count as skipped on mobile.
        final rawArgs = cfg['args'];
        final args = rawArgs is List
            ? rawArgs.whereType<String>().toList()
            : <String>[];
        stdioEntries.add((name: entry.key, command: command, args: args));
      } else {
        commandSkipped++;
      }
    }

    final McpServerImportResult result;
    if (httpEntries.isNotEmpty) {
      result = await _repo.importFromJson(httpEntries);
      await load();
    } else {
      result = McpServerImportResult(imported: 0, skipped: 0, skippedNames: []);
    }

    return (
      result: result,
      commandSkipped: commandSkipped,
      stdioEntries: stdioEntries,
    );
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
