import 'dart:async';
import 'dart:io' show Platform;
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:mcp_dart/mcp_dart.dart';

import '../../features/mcp/domain/local_mcp_server_config.dart';
import '../../features/mcp/data/local_mcp_storage.dart';

/// A manifest entry for a single tool exposed by a local MCP server.
class LocalMcpToolManifestEntry {
  final String serverId;
  final String serverName;
  final String toolName;
  final String description;

  /// The JSON Schema object describing the tool's parameters.
  final Map<String, dynamic> inputSchema;

  const LocalMcpToolManifestEntry({
    required this.serverId,
    required this.serverName,
    required this.toolName,
    required this.description,
    required this.inputSchema,
  });

  Map<String, dynamic> toJson() => {
        'server_id': serverId,
        'server_name': serverName,
        'tool_name': toolName,
        'description': description,
        'input_schema': inputSchema,
      };
}

/// Status of a managed local MCP server process.
enum LocalMcpServerStatus { stopped, starting, running, error }

/// Internal state tracked per server.
class _ServerEntry {
  final LocalMcpServerConfig config;
  McpClient? client;
  StdioClientTransport? transport;
  LocalMcpServerStatus status = LocalMcpServerStatus.stopped;
  String? errorMessage;
  List<Tool> tools = [];

  /// How many consecutive crash-restart attempts have occurred.
  int restartAttempts = 0;

  _ServerEntry(this.config);
}

/// Manages local stdio MCP server processes on desktop platforms.
///
/// Lifecycle:
/// 1. [DesktopWorkerService] calls [startEnabledServers] after connecting.
/// 2. [getAvailableTools] returns manifests for all running servers.
/// 3. [callTool] executes a tool call and returns the result.
/// 4. [stopAll] is called on worker disconnect / app shutdown.
///
/// Only available on desktop platforms ([isSupported]).
class LocalMcpManager {
  /// Desktop-only feature guard.
  static bool get isSupported =>
      defaultTargetPlatform == TargetPlatform.macOS ||
      defaultTargetPlatform == TargetPlatform.windows ||
      defaultTargetPlatform == TargetPlatform.linux;

  /// Allowed executable names (security whitelist).
  static const _allowedCommands = {
    'npx',
    'uvx',
    'node',
    'python',
    'python3',
    'deno',
    'bun',
  };

  final LocalMcpStorage _storage;
  final _entries = <String, _ServerEntry>{};

  // Notifies listeners (e.g., UI) whenever server status or tool list changes.
  final _changeController = StreamController<void>.broadcast();

  Stream<void> get onChanged => _changeController.stream;

  LocalMcpManager(this._storage);

  // ---------------------------------------------------------------------------
  // Lifecycle
  // ---------------------------------------------------------------------------

  /// Starts all servers that have [enabled] and [autoStart] set to true.
  Future<void> startEnabledServers() async {
    if (!isSupported) return;
    final configs = _storage.loadAll();
    for (final cfg in configs) {
      if (cfg.enabled && cfg.autoStart) {
        await _startServer(cfg);
      }
    }
  }

  /// Starts a single server by [serverId].
  Future<void> startServer(String serverId) async {
    if (!isSupported) return;
    final configs = _storage.loadAll();
    final matching = configs.where((c) => c.id == serverId).toList();
    if (matching.isEmpty) throw StateError('Server not found: $serverId');
    await _startServer(matching.first);
  }

  /// Stops a single server by [serverId].
  Future<void> stopServer(String serverId) async {
    final entry = _entries[serverId];
    if (entry == null) return;
    await _stopEntry(entry);
  }

  /// Stops all running servers.
  Future<void> stopAll() async {
    for (final entry in _entries.values) {
      await _stopEntry(entry);
    }
    _entries.clear();
  }

  // ---------------------------------------------------------------------------
  // Tool API
  // ---------------------------------------------------------------------------

  /// Returns the manifest for all tools exposed by currently running servers.
  List<LocalMcpToolManifestEntry> getAvailableTools() {
    final result = <LocalMcpToolManifestEntry>[];
    for (final entry in _entries.values) {
      if (entry.status != LocalMcpServerStatus.running) continue;
      for (final tool in entry.tools) {
        result.add(LocalMcpToolManifestEntry(
          serverId: entry.config.id,
          serverName: entry.config.name,
          toolName: tool.name,
          description: tool.description ?? '',
          inputSchema: tool.inputSchema.toJson(),
        ));
      }
    }
    return result;
  }

  /// Calls a tool on the specified server.
  ///
  /// [serverId] is the full UUID from [LocalMcpServerConfig.id].
  /// Returns the raw [CallToolResult] serialized to JSON.
  Future<Map<String, dynamic>> callTool(
    String serverId,
    String toolName,
    Map<String, dynamic> args,
  ) async {
    final entry = _entries[serverId];
    if (entry == null || entry.status != LocalMcpServerStatus.running || entry.client == null) {
      throw StateError('MCP server not running: $serverId');
    }
    final result = await entry.client!.callTool(
      CallToolRequest(name: toolName, arguments: args),
    );
    return result.toJson();
  }

  /// Returns the current status of a server by [serverId].
  LocalMcpServerStatus getServerStatus(String serverId) =>
      _entries[serverId]?.status ?? LocalMcpServerStatus.stopped;

  // ---------------------------------------------------------------------------
  // Private helpers
  // ---------------------------------------------------------------------------

  Future<void> _startServer(LocalMcpServerConfig cfg) async {
    // Validate command against whitelist.
    if (!_isCommandAllowed(cfg.command)) {
      debugPrint('[LocalMcpManager] Rejected command: ${cfg.command}');
      final entry = _entries[cfg.id] ?? _ServerEntry(cfg);
      entry.status = LocalMcpServerStatus.error;
      entry.errorMessage = 'Command not allowed: ${cfg.command}';
      _entries[cfg.id] = entry;
      _notify();
      return;
    }

    final entry = _entries[cfg.id] ?? _ServerEntry(cfg);
    _entries[cfg.id] = entry;
    entry.status = LocalMcpServerStatus.starting;
    entry.errorMessage = null;
    _notify();

    try {
      // Build clean environment: PATH/HOME/LANG baseline + user overrides.
      final env = _buildEnv(cfg.env);

      final transport = StdioClientTransport(
        StdioServerParameters(
          command: cfg.command,
          args: cfg.args,
          environment: env,
        ),
      );

      final client = McpClient(
        Implementation(name: 'ai-chat-agent', version: '1.0.0'),
      );

      await client.connect(transport);
      final toolsResult = await client.listTools();
      entry.client = client;
      entry.transport = transport;
      entry.tools = toolsResult.tools;
      entry.status = LocalMcpServerStatus.running;
      entry.restartAttempts = 0;
      _notify();
    } catch (e, st) {
      debugPrint('[LocalMcpManager] Failed to start ${cfg.name}: $e\n$st');
      entry.status = LocalMcpServerStatus.error;
      entry.errorMessage = e.toString();
      _notify();
      _scheduleRestart(entry);
    }
  }

  void _scheduleRestart(_ServerEntry entry) {
    if (entry.restartAttempts >= 3) return;
    entry.restartAttempts++;
    final delay = Duration(seconds: pow(2, entry.restartAttempts).toInt());
    Future.delayed(delay, () async {
      if (entry.status == LocalMcpServerStatus.running) return;
      // Clean up dead client/transport from the crashed process before
      // restarting — without this, _startServer reuses the stale _ServerEntry
      // whose client and transport point to a dead process.
      await _stopEntry(entry);
      await _startServer(entry.config);
    });
  }

  Future<void> _stopEntry(_ServerEntry entry) async {
    try {
      await entry.transport?.close();
    } catch (_) {}
    entry.client = null;
    entry.transport = null;
    entry.tools = [];
    entry.status = LocalMcpServerStatus.stopped;
  }

  void _notify() => _changeController.add(null);

  static bool _isCommandAllowed(String command) {
    if (command.startsWith('/') || RegExp(r'^[A-Za-z]:[/\\]').hasMatch(command)) {
      return true;
    }
    return _allowedCommands.contains(command);
  }

  /// Env var keys that must never be passed to child MCP processes.
  ///
  /// These are dangerous because they can cause arbitrary code execution
  /// (LD_PRELOAD, DYLD_INSERT_LIBRARIES), module path hijacking
  /// (PYTHONPATH, NODE_OPTIONS, CLASSPATH), or credential leakage.
  static const _blockedEnvKeys = {
    'LD_PRELOAD',
    'LD_LIBRARY_PATH',
    'DYLD_INSERT_LIBRARIES',
    'DYLD_LIBRARY_PATH',
    'DYLD_FRAMEWORK_PATH',
    'NODE_OPTIONS',
    'NODE_EXTRA_CA_CERTS',
    'PYTHONPATH',
    'PYTHONSTARTUP',
    'CLASSPATH',
    'JAVA_TOOL_OPTIONS',
    '_JAVA_OPTIONS',
    'RUBYOPT',
    'PERL5OPT',
    'BASH_ENV',
    'ENV',
    'CDPATH',
    'PROMPT_COMMAND',
  };

  static Map<String, String> _buildEnv(Map<String, String> userEnv) {
    final env = <String, String>{};
    // Inherit safe baseline keys from the parent process environment.
    for (final key in const ['PATH', 'HOME', 'LANG', 'TEMP', 'TMP']) {
      final val = Platform.environment[key];
      if (val != null) env[key] = val;
    }
    // Merge user overrides, filtering out dangerous keys.
    for (final entry in userEnv.entries) {
      if (_blockedEnvKeys.contains(entry.key.toUpperCase())) {
        debugPrint('[LocalMcpManager] Blocked dangerous env var: ${entry.key}');
        continue;
      }
      env[entry.key] = entry.value;
    }
    return env;
  }

  void dispose() {
    stopAll();
    _changeController.close();
  }
}

