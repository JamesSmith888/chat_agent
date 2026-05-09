import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';

/// Resolves shell environment variables that are only visible inside an
/// interactive login shell (e.g. variables `export`-ed in `~/.zshrc`).
///
/// ## Problem
///
/// macOS / Linux GUI applications launched from Finder, Dock, or a `.desktop`
/// file are spawned by `launchd` / the display manager — **not** by a shell.
/// `Platform.environment` only exposes process-level environment variables
/// inherited from the parent process, which is nearly empty for GUI apps.
/// Variables defined in `~/.zshrc`, `~/.bashrc`, `~/.bash_profile` etc. are
/// only `source`-d when an interactive login shell starts.
///
/// ## Solution (same as VS Code / Cursor / JetBrains)
///
/// On first access we spawn a **hidden interactive login shell**
/// (`$SHELL -ilc 'env -0'`) and parse its output to obtain the full set of
/// environment variables the user would see in a terminal session.  The
/// result is cached process-wide and never re-fetched (matching VS Code
/// behaviour — restart the app to pick up new exports).
///
/// On Windows and Web, or if the shell spawn fails, we fall back transparently
/// to `Platform.environment`.
///
/// ## Security
///
/// - The spawned shell inherits the same user context as the app; no
///   privilege escalation.
/// - Values are kept in memory only (never persisted to disk / logs).
/// - The resolver is **read-only** — it never modifies `Platform.environment`.
/// - NUL-delimited parsing (`env -0`) is immune to newline injection in
///   values (e.g. multi-line `$PS1`).
abstract final class ShellEnvironment {
  // ── Public API ───────────────────────────────────────────────────────────

  /// Kick off the background shell resolve.
  ///
  /// Call once during app startup so the cache is warm by the time the first
  /// tool call arrives.  Safe to call on any platform — non-Unix platforms
  /// return immediately.
  static void warmUp() {
    if (_isResolvable) {
      // Fire and forget — the Future is stored in [_pendingResolve] so
      // subsequent [get] calls can await it.
      _pendingResolve ??= _resolve();
    }
  }

  /// Look up a single environment variable.
  ///
  /// Returns the value from the resolved shell env cache if available,
  /// otherwise falls back to `Platform.environment`.  Returns `null` when
  /// the variable is not set in either source.
  static Future<String?> get(String name) async {
    final resolved = await _ensureResolved();
    return resolved[name] ?? Platform.environment[name];
  }

  /// Check whether a variable is present and non-empty.
  static Future<bool> isPresent(String name) async {
    final v = await get(name);
    return v != null && v.isNotEmpty;
  }

  /// Returns the full resolved environment (merged: shell env wins over
  /// process env for keys present in both).
  ///
  /// Callers must treat the result as **read-only**.
  static Future<Map<String, String>> getAll() async {
    final resolved = await _ensureResolved();
    // Merge: process env as base, shell env overlay.
    return {...Platform.environment, ...resolved};
  }

  /// The source label surfaced in tool results so ops / model can
  /// distinguish where the value came from.
  static Future<String> get sourceLabel async {
    await _ensureResolved();
    return _resolvedFromShell ? 'shell_login_env' : 'desktop_process_env';
  }

  /// Visible for tests: reset internal state so the next [get] re-resolves.
  @visibleForTesting
  static void resetForTesting() {
    _cache = null;
    _pendingResolve = null;
    _resolvedFromShell = false;
  }

  // ── Internals ────────────────────────────────────────────────────────────

  /// Cached shell environment (populated once on first access).
  static Map<String, String>? _cache;

  /// In-flight resolve future (prevents duplicate spawns).
  static Future<Map<String, String>>? _pendingResolve;

  /// Whether the cache was populated from a real shell spawn (true) vs
  /// fallback to `Platform.environment` (false).
  static bool _resolvedFromShell = false;

  /// Maximum time we wait for the shell to produce output.
  static const Duration _timeout = Duration(seconds: 10);

  /// Maximum bytes we accept from the shell's stdout before cutting off
  /// (defence against runaway shell output from rogue rc files).
  static const int _maxOutputBytes = 1024 * 1024; // 1 MB

  /// Whether this platform supports shell env resolution.
  static bool get _isResolvable =>
      !kIsWeb && (Platform.isMacOS || Platform.isLinux);

  static Future<Map<String, String>> _ensureResolved() async {
    if (_cache != null) return _cache!;
    _pendingResolve ??= _resolve();
    return _pendingResolve!;
  }

  /// Spawn an interactive login shell and capture its environment.
  static Future<Map<String, String>> _resolve() async {
    if (!_isResolvable) {
      _cache = const <String, String>{};
      return _cache!;
    }

    try {
      final shell = Platform.environment['SHELL'] ?? '/bin/zsh';
      debugPrint('[ShellEnvironment] Resolving env via: $shell -ilc env -0');

      // `-i` = interactive (sources ~/.zshrc / ~/.bashrc)
      // `-l` = login     (sources ~/.zprofile / ~/.bash_profile / /etc/profile)
      // `env -0` outputs KEY=VALUE pairs separated by NUL bytes, immune to
      //   newline injection in values (e.g. multi-line PS1/PROMPT).
      final result = await Process.run(
        shell,
        ['-ilc', 'env -0'],
        environment: Platform.environment,
        // Ensure the shell doesn't hang on tty prompts.
        runInShell: false,
        stdoutEncoding: null, // raw bytes
        stderrEncoding: null,
      ).timeout(_timeout);

      if (result.exitCode != 0) {
        debugPrint(
          '[ShellEnvironment] Shell exited with ${result.exitCode}, '
          'falling back to Platform.environment',
        );
        _cache = const <String, String>{};
        return _cache!;
      }

      final stdout = result.stdout;
      if (stdout is! List<int> || stdout.isEmpty) {
        debugPrint('[ShellEnvironment] Empty stdout, falling back');
        _cache = const <String, String>{};
        return _cache!;
      }

      if (stdout.length > _maxOutputBytes) {
        debugPrint(
          '[ShellEnvironment] Output too large '
          '(${stdout.length} bytes > $_maxOutputBytes), falling back',
        );
        _cache = const <String, String>{};
        return _cache!;
      }

      _cache = _parseNulDelimited(stdout);
      _resolvedFromShell = _cache!.isNotEmpty;

      debugPrint(
        '[ShellEnvironment] Resolved ${_cache!.length} vars from shell '
        '(process had ${Platform.environment.length})',
      );

      return _cache!;
    } on TimeoutException {
      debugPrint('[ShellEnvironment] Shell timed out after $_timeout');
      _cache = const <String, String>{};
      return _cache!;
    } on ProcessException catch (e) {
      debugPrint('[ShellEnvironment] Failed to spawn shell: $e');
      _cache = const <String, String>{};
      return _cache!;
    } catch (e) {
      debugPrint('[ShellEnvironment] Unexpected error: $e');
      _cache = const <String, String>{};
      return _cache!;
    }
  }

  /// Parse NUL-delimited `env -0` output into a map.
  ///
  /// Format: `KEY1=VALUE1\0KEY2=VALUE2\0...`
  /// Using NUL delimiter instead of newlines prevents multi-line values
  /// (common in `PS1`, `BASH_FUNC_*`) from corrupting the parse.
  @visibleForTesting
  static Map<String, String> parseNulDelimited(List<int> bytes) =>
      _parseNulDelimited(bytes);

  static Map<String, String> _parseNulDelimited(List<int> bytes) {
    final result = <String, String>{};
    var start = 0;
    for (var i = 0; i < bytes.length; i++) {
      if (bytes[i] == 0) {
        // Found a NUL — the segment [start..i) is one KEY=VALUE pair.
        if (i > start) {
          final segment = String.fromCharCodes(bytes, start, i);
          final eq = segment.indexOf('=');
          if (eq > 0) {
            result[segment.substring(0, eq)] = segment.substring(eq + 1);
          }
        }
        start = i + 1;
      }
    }
    // Handle trailing segment without final NUL (some shells omit it).
    if (start < bytes.length) {
      final segment = String.fromCharCodes(bytes, start);
      final eq = segment.indexOf('=');
      if (eq > 0) {
        result[segment.substring(0, eq)] = segment.substring(eq + 1);
      }
    }
    return result;
  }
}
