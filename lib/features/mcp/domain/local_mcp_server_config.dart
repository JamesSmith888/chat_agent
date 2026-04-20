import 'package:freezed_annotation/freezed_annotation.dart';

part 'local_mcp_server_config.freezed.dart';
part 'local_mcp_server_config.g.dart';

/// Configuration for a local (stdio) MCP server that runs on the user's PC.
///
/// Unlike remote MCP servers (which are stored in the Java backend), local
/// configurations are stored only on the PC using [SharedPreferences].  This
/// is intentional — the configs contain machine-specific executable paths and
/// arguments that are meaningless on other devices.
@freezed
class LocalMcpServerConfig with _$LocalMcpServerConfig {
  const factory LocalMcpServerConfig({
    /// Stable UUID generated on first creation (persisted to local storage).
    required String id,

    /// Human-readable name shown in the Settings UI (e.g. "Filesystem").
    required String name,

    /// The executable to run.  Must be one of the allowed commands:
    /// npx, uvx, node, python, python3, deno, bun, or an absolute path.
    required String command,

    /// Arguments passed to [command] (e.g. ["-y", "@modelcontextprotocol/server-filesystem", "~/Desktop"]).
    @Default([]) List<String> args,

    /// Extra environment variables merged on top of the clean baseline env.
    /// The baseline always contains PATH, HOME, LANG.
    @Default({}) Map<String, String> env,

    /// Whether this server is enabled.  Disabled servers are not started
    /// when the worker connects.
    @Default(true) bool enabled,

    /// Whether to start this server automatically when the worker connects.
    @Default(true) bool autoStart,

    /// Creation timestamp.
    required DateTime createdAt,
  }) = _LocalMcpServerConfig;

  factory LocalMcpServerConfig.fromJson(Map<String, dynamic> json) =>
      _$LocalMcpServerConfigFromJson(json);
}
