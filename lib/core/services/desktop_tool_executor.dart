import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';

import 'document/document_exporter.dart' as doc_export;
import 'shell_environment.dart';

/// Client-side executor for ``desktop__`` tools dispatched by the cloud agent.
///
/// Every method returns a result map shaped for the ``client-tool-result``
/// callback:  ``{"ok": bool, "data": dynamic, "error": String?}``.
///
/// **Security model — client-side layer:**
///   - All file paths are resolved with [_resolveAndValidatePath] which
///     canonicalises symlinks, blocks ``..`` traversal, and enforces the
///     allowed-directory whitelist.
///   - Terminal commands run with a cleaned environment (PATH, HOME, LANG
///     only) in the user's configured sandbox directory.
///   - Output is capped at [_maxOutputBytes] to prevent memory pressure.
abstract final class DesktopToolExecutor {
  // ── Configuration ────────────────────────────────────────────────────────

  /// Maximum file size that [readFile] will return (10 MB).
  static const int _maxReadBytes = 10 * 1024 * 1024;

  /// Maximum content length that [writeFile] accepts (50 MB).
  static const int _maxWriteBytes = 50 * 1024 * 1024;

  /// Maximum combined stdout + stderr from terminal commands (100 KB).
  static const int _maxOutputBytes = 100 * 1024;

  /// Default response-body cap for the desktop HTTP executor (200 KB).
  /// Python may request a higher cap via the `max_response_bytes` arg.
  static const int _maxHttpResponseBytes = 200 * 1024;

  /// Absolute upper bound for `max_response_bytes` (2 MB).  Even when
  /// the Python service requests a larger cap, this is the ceiling.
  static const int _maxHttpResponseBytesHardCap = 2 * 1024 * 1024;

  /// Client-side guardrails for packaging Agent Skill directories.  The
  /// Python service sends matching per-request caps; these constants are only
  /// local fallbacks for old servers/tests.
  static const int _defaultSkillPackageMaxFiles = 64;
  static const int _defaultSkillPackageMaxFileChars = 100000;
  static const int _defaultSkillPackageMaxTotalChars = 500000;

  /// Maximum redirects followed by the desktop HTTP executor.
  static const int _maxHttpRedirects = 3;

  static const Set<String> _blockedHttpHeaderNames = {
    'authorization',
    'cookie',
    'proxy-authorization',
    'x-api-key',
    'x-auth-token',
    'x-access-token',
  };

  static final RegExp _envNameRegex = RegExp(r'^[A-Za-z_][A-Za-z0-9_]{0,127}$');
  static final RegExp _skillFileNameRegex = RegExp(
    r'^(?!.*\.\.)(?!.*//)[a-zA-Z0-9][a-zA-Z0-9._/\-]*$',
  );
  static const Set<String> _skillPackageIgnoredDirs = {
    '.git',
    '.hg',
    '.svn',
    '.dart_tool',
    '.idea',
    '.vscode',
    'node_modules',
    'build',
    'dist',
    'target',
    '__pycache__',
  };

  /// Directories skipped by default during recursive file search.
  ///
  /// This is a superset of [_skillPackageIgnoredDirs], covering additional
  /// development tool caches and dependency directories that are typically
  /// irrelevant to code search and can contain hundreds of thousands of
  /// entries (e.g. `.git/objects`, `node_modules/`).
  ///
  /// **Production incident 2026-05**: `desktop__search_files` with
  /// `content_pattern` on `/Users/.../IdeaProjects` timed out at 60 s
  /// because the traversal entered `.git/`, `node_modules/`, `build/`,
  /// `target/`, `__pycache__/` trees containing ~500 K+ entries; the
  /// event-loop saturation then cascaded to block all subsequent tool
  /// calls for the rest of the turn.
  static const Set<String> _defaultSearchExcludedDirs = {
    // Version control
    '.git', '.svn', '.hg',
    // JavaScript / Node.js
    'node_modules', '.npm', '.yarn', '.pnpm-store',
    // Build outputs
    'build', 'target', 'dist', 'out', '.next',
    // Python
    '__pycache__', '.pytest_cache', '.mypy_cache', '.ruff_cache',
    '.tox', '.venv', 'venv',
    // Java / Gradle / Maven
    '.gradle', '.m2',
    // Dart / Flutter
    '.dart_tool', '.pub-cache',
    // iOS
    'Pods',
    // IDE
    '.idea', '.vscode',
    // Misc caches
    '.cache', 'coverage', '.terraform',
  };

  /// Maximum file size for content search (1 MB).
  ///
  /// Files larger than this are skipped during content-pattern matching to
  /// avoid reading multi-megabyte binaries or minified bundles into memory.
  /// Name-pattern-only searches still report large files.
  static const int _maxContentSearchBytes = 1 * 1024 * 1024;

  /// Directories the executor is allowed to operate in.  Built lazily on
  /// first access from the user's standard folders, then *augmented* at
  /// runtime by [setWorkspaceRoots] when the user activates an Agent
  /// Workspace.  Workspace roots can only **extend** the allow-list — the
  /// system-directory blacklist below still applies on every call so they
  /// can never grant access to ``/etc`` etc. by mistake.
  static List<String>? _defaultRootsCache;
  static List<String> _workspaceRoots = const <String>[];

  static List<String> get _allowedRoots {
    final defaults = _defaultRootsCache ??= _buildAllowedRoots();
    if (_workspaceRoots.isEmpty) return defaults;
    return [...defaults, ..._workspaceRoots];
  }

  /// Replace the runtime workspace-roots extension list.
  ///
  /// Pass an empty list to clear (e.g. the user closed the active
  /// workspace).  Callers should canonicalise paths first; entries that
  /// fail [FileSystemEntity]-style realpath checks at sandbox time are
  /// silently rejected per-call by [_resolveAndValidatePath], so a slightly
  /// loose canonical form here is still safe.
  ///
  /// **Red-line (chat_agent constraint #12)**: this method only manages
  /// the **whitelist** layer.  The five-layer security model
  /// (Python pre-validation → permission gate → realpath +
  /// system-dir blacklist → timeout → output truncation) is otherwise
  /// untouched.
  static void setWorkspaceRoots(List<String> roots) {
    final cleaned = <String>[];
    final seen = <String>{};
    for (final raw in roots) {
      final trimmed = raw.trim();
      if (trimmed.isEmpty) continue;
      String expanded = trimmed;
      if (expanded.startsWith('~')) {
        final home =
            Platform.environment['HOME'] ??
            Platform.environment['USERPROFILE'] ??
            '';
        if (home.isNotEmpty) {
          expanded = expanded.length == 1
              ? home
              : p.join(home, expanded.substring(2));
        }
      }
      String canonical;
      try {
        canonical = p.canonicalize(expanded);
      } on Object {
        continue;
      }
      if (seen.add(canonical)) cleaned.add(canonical);
    }
    _workspaceRoots = List.unmodifiable(cleaned);
  }

  /// Visible for tests / diagnostics.  Returns the union currently in effect.
  @visibleForTesting
  static List<String> debugCurrentAllowedRoots() =>
      List.unmodifiable(_allowedRoots);

  // ── File edit backup stack ───────────────────────────────────────────────
  //
  // Every successful (non-dry-run) ``edit_file`` call stashes the original
  // file contents here keyed by a UUID-v4 ``backup_id``.  The user can
  // later invoke ``revert_edit`` with that ID to restore the file.
  //
  // Caps: per-file path max [_maxBackupsPerFile] (10), global max
  // [_maxBackupsGlobal] (50); oldest entries evicted FIFO.

  static const int _maxBackupsPerFile = 10;
  static const int _maxBackupsGlobal = 50;
  static const _uuid = Uuid();

  /// In-memory backup stack.  Key = backup_id (UUID v4).
  static final Map<String, _FileBackupEntry> _fileEditBackups =
      <String, _FileBackupEntry>{};

  /// Registers a backup and returns the assigned ``backup_id``.
  static String _stashFileBackup(String canonicalPath, String content) {
    final id = _uuid.v4();
    _fileEditBackups[id] = _FileBackupEntry(
      backupId: id,
      canonicalPath: canonicalPath,
      originalContent: content,
      createdAt: DateTime.now(),
    );

    // ── Per-file cap: keep only the most recent N for this path ──────────
    final forPath =
        _fileEditBackups.entries
            .where((e) => e.value.canonicalPath == canonicalPath)
            .toList()
          ..sort((a, b) => a.value.createdAt.compareTo(b.value.createdAt));
    while (forPath.length > _maxBackupsPerFile) {
      _fileEditBackups.remove(forPath.removeAt(0).key);
    }

    // ── Global cap: evict oldest overall ─────────────────────────────────
    if (_fileEditBackups.length > _maxBackupsGlobal) {
      final sorted = _fileEditBackups.entries.toList()
        ..sort((a, b) => a.value.createdAt.compareTo(b.value.createdAt));
      while (_fileEditBackups.length > _maxBackupsGlobal) {
        _fileEditBackups.remove(sorted.removeAt(0).key);
      }
    }

    return id;
  }

  /// Visible for tests: number of backup entries currently held.
  @visibleForTesting
  static int get debugBackupCount => _fileEditBackups.length;

  /// Visible for tests: clears all in-memory backups.
  @visibleForTesting
  static void debugClearBackups() => _fileEditBackups.clear();

  static List<String> _buildAllowedRoots() {
    final home =
        Platform.environment['HOME'] ??
        Platform.environment['USERPROFILE'] ??
        '';
    if (home.isEmpty) return [];
    return [
      home,
      p.join(home, 'Desktop'),
      p.join(home, 'Documents'),
      p.join(home, 'Downloads'),
      p.join(home, 'Projects'),
      p.join(home, 'IdeaProjects'),
    ].map((d) => p.canonicalize(d)).toList();
  }

  /// System directories that must never be written to.
  static final List<String> _systemDirPrefixes = Platform.isMacOS
      ? const [
          '/System',
          '/usr',
          '/sbin',
          '/bin',
          '/etc',
          '/var',
          '/private',
          '/Library',
        ]
      : Platform.isWindows
      ? const [
          r'C:\Windows',
          r'C:\Program Files',
          r'C:\Program Files (x86)',
          r'C:\ProgramData',
          r'C:\Boot',
          r'C:\Recovery',
          r'C:\$Recycle.Bin',
          r'C:\System Volume Information',
        ]
      : const ['/usr', '/sbin', '/bin', '/etc', '/var'];

  // ── Path validation ──────────────────────────────────────────────────────

  /// Expand ``~`` and resolve the path to an absolute, **OS-level
  /// symlink-free** form, then enforce the allowed-roots whitelist (and the
  /// system-directory blocklist for mutating operations).
  ///
  /// Two-stage resolution is mandatory because [p.canonicalize] is purely
  /// textual — it normalises ``..``/``.``/case but does **not** follow
  /// filesystem symlinks.  Without [FileSystemEntity.resolveSymbolicLinksSync]
  /// a malicious or accidental symlink such as ``~/Desktop/x → /etc/passwd``
  /// would clear the textual whitelist check yet still let the executor
  /// touch a file outside the sandbox.
  ///
  /// For paths that do not yet exist (e.g. the destination of a fresh
  /// [writeFile] / [moveFile]) the deepest existing ancestor is resolved
  /// instead, then the trailing non-existent components are rejoined onto
  /// the resolved ancestor.  If symlink resolution fails for I/O reasons
  /// (permission denied, broken link) the call is **fail-closed**:
  /// returns ``path_outside_sandbox`` rather than the un-resolved path.
  static (String?, String?) _resolveAndValidatePath(
    String rawPath, {
    bool checkSystemDirs = false,
  }) {
    // Expand ~ to home directory.
    var expanded = rawPath;
    if (expanded.startsWith('~/') || expanded == '~') {
      final home =
          Platform.environment['HOME'] ??
          Platform.environment['USERPROFILE'] ??
          '';
      if (home.isEmpty) {
        return (null, 'Cannot resolve home directory');
      }
      expanded = expanded.replaceFirst('~', home);
    }

    // Stage 1: textual canonicalisation — collapse ``..``/``.`` so a later
    // symlink lookup cannot be tricked by relative segments.
    final canonical = p.canonicalize(expanded);

    // Stage 2: resolve OS-level symlinks against the real filesystem.
    final String resolved;
    try {
      resolved = _resolveSymlinksOrAncestor(canonical);
    } on FileSystemException {
      // I/O failure (permission denied, broken link, transient) — fail closed.
      return (null, 'path_outside_sandbox');
    }

    // Enforce system-directory blocklist on the **resolved** path so a
    // symlink such as ``~/Desktop/passwd → /etc/passwd`` is rejected.
    if (checkSystemDirs) {
      for (final prefix in _systemDirPrefixes) {
        if (resolved.startsWith(prefix)) {
          return (null, 'path_outside_sandbox');
        }
      }
    }

    // Enforce allowed-roots whitelist on the **resolved** path for the same
    // reason — the textual path may live under ``~/Desktop`` while the real
    // target points elsewhere.
    final inAllowed = _allowedRoots.any(
      (root) => resolved == root || resolved.startsWith('$root${p.separator}'),
    );
    if (!inAllowed) {
      return (null, 'path_outside_sandbox');
    }

    return (resolved, null);
  }

  /// Resolve OS-level symlinks for [canonical].  When the leaf does not yet
  /// exist, walk up to the deepest existing ancestor, resolve its symlinks,
  /// then rejoin the trailing non-existent components and re-canonicalise.
  ///
  /// Throws [FileSystemException] if ancestor resolution itself fails — the
  /// caller is expected to translate that into a fail-closed sandbox refusal.
  static String _resolveSymlinksOrAncestor(String canonical) {
    var current = canonical;
    final trailing = <String>[];
    while (true) {
      final type = FileSystemEntity.typeSync(current, followLinks: false);
      if (type != FileSystemEntityType.notFound) {
        // Existing entity — resolve any symlinks at or above this point.
        // ``resolveSymbolicLinksSync`` is an instance method on
        // ``FileSystemEntity``; ``Link(path)`` works regardless of the entity
        // kind because the resolver delegates to the OS ``realpath(3)`` call.
        final resolved = Link(current).resolveSymbolicLinksSync();
        if (trailing.isEmpty) return p.canonicalize(resolved);
        return p.canonicalize(p.joinAll([resolved, ...trailing.reversed]));
      }
      final parent = p.dirname(current);
      if (parent == current) {
        // Reached the filesystem root with nothing existing — no symlinks
        // could exist on this path so the textual canonical form is safe.
        return canonical;
      }
      trailing.add(p.basename(current));
      current = parent;
    }
  }

  static Map<String, dynamic> _error(
    String message, {
    String? errorCode,
    bool? retryable,
  }) {
    final result = <String, dynamic>{
      'ok': false,
      'data': null,
      'error': message,
    };
    if (errorCode != null) result['error_code'] = errorCode;
    if (retryable != null) result['retryable'] = retryable;
    return result;
  }

  static Map<String, dynamic> _success([dynamic data]) => {
    'ok': true,
    'data': data,
    'error': null,
  };

  static bool _isHttpTextContent(ContentType? contentType) {
    final mime = contentType?.mimeType.toLowerCase() ?? '';
    if (mime.isEmpty) return true;
    return mime.startsWith('text/') ||
        mime.contains('json') ||
        mime.contains('xml') ||
        mime.contains('yaml') ||
        mime.contains('x-www-form-urlencoded');
  }

  static int _boundedIntArg(
    Map<String, dynamic> args,
    String key,
    int fallback,
    int min,
    int max,
  ) {
    final raw = args[key];
    final value = raw is int
        ? raw
        : int.tryParse(raw?.toString() ?? '') ?? fallback;
    if (value < min) return min;
    if (value > max) return max;
    return value;
  }

  static Map<String, String> _parseHttpHeaders(Object? rawHeaders) {
    if (rawHeaders == null) return const <String, String>{};
    if (rawHeaders is String) {
      final trimmed = rawHeaders.trim();
      if (trimmed.isEmpty) return const <String, String>{};
      final decoded = jsonDecode(trimmed);
      rawHeaders = decoded;
    }
    if (rawHeaders is! Map) {
      throw const FormatException('headers must be an object');
    }
    final headers = <String, String>{};
    rawHeaders.forEach((rawName, rawValue) {
      final name = rawName.toString().trim();
      if (name.isEmpty) {
        throw const FormatException('header name cannot be empty');
      }
      if (_blockedHttpHeaderNames.contains(name.toLowerCase())) {
        throw FormatException('sensitive header is not allowed: $name');
      }
      headers[name] = rawValue?.toString() ?? '';
    });
    return headers;
  }

  static List<String> _parseStringList(Object? raw, {int maxItems = 24}) {
    if (raw == null) return const <String>[];
    final values = <Object?>[];
    if (raw is String) {
      final trimmed = raw.trim();
      if (trimmed.isEmpty) return const <String>[];
      if (trimmed.startsWith('[')) {
        final decoded = jsonDecode(trimmed);
        if (decoded is List) values.addAll(decoded);
      } else {
        values.addAll(trimmed.split(RegExp(r'[\s,]+')));
      }
    } else if (raw is List) {
      values.addAll(raw);
    } else {
      throw const FormatException('expected a list or string list');
    }

    final out = <String>[];
    final seen = <String>{};
    for (final item in values) {
      final value = item?.toString().trim() ?? '';
      if (value.isEmpty) continue;
      if (seen.add(value)) out.add(value);
      if (out.length >= maxItems) break;
    }
    return out;
  }

  static bool _hostMatchesAllowed(String host, List<String> allowedHosts) {
    final normalized = host.toLowerCase().replaceFirst(RegExp(r'\.$'), '');
    for (final raw in allowedHosts) {
      final pattern = raw.toLowerCase().trim();
      if (pattern.isEmpty) continue;
      if (pattern.startsWith('*.')) {
        final suffix = pattern.substring(1);
        if (normalized.endsWith(suffix)) return true;
      } else if (pattern.startsWith('.')) {
        if (normalized.endsWith(pattern)) return true;
      } else if (pattern == normalized) {
        return true;
      }
    }
    return false;
  }

  static Future<String> _requiredEnvValue(String name) async {
    if (!_envNameRegex.hasMatch(name)) {
      throw FormatException('invalid env var name: $name');
    }
    final value = await ShellEnvironment.get(name);
    if (value == null || value.isEmpty) {
      throw FormatException('missing env var: $name');
    }
    return value;
  }

  static Future<Map<String, String>> _parseEnvBackedHttpAuth(
    Object? rawAuth,
  ) async {
    if (rawAuth == null) return const <String, String>{};
    Object? auth = rawAuth;
    if (auth is String) {
      final trimmed = auth.trim();
      if (trimmed.isEmpty) return const <String, String>{};
      auth = jsonDecode(trimmed);
    }
    if (auth is! Map) {
      throw const FormatException('auth_from_env must be an object');
    }
    final type = (auth['type'] ?? '').toString().trim().toLowerCase();
    switch (type) {
      case 'bearer':
        final token = await _requiredEnvValue(
          (auth['token_env'] ?? '').toString().trim(),
        );
        return {HttpHeaders.authorizationHeader: 'Bearer $token'};
      case 'basic':
        final username = await _requiredEnvValue(
          (auth['username_env'] ?? '').toString().trim(),
        );
        final password = await _requiredEnvValue(
          (auth['password_env'] ?? '').toString().trim(),
        );
        final encoded = base64Encode(utf8.encode('$username:$password'));
        return {HttpHeaders.authorizationHeader: 'Basic $encoded'};
      case 'header':
        final headerName = (auth['header_name'] ?? '').toString().trim();
        if (headerName.isEmpty ||
            _blockedHttpHeaderNames.contains(headerName.toLowerCase())) {
          throw const FormatException('invalid env-backed auth header');
        }
        final value = await _requiredEnvValue(
          (auth['value_env'] ?? '').toString().trim(),
        );
        return {headerName: value};
      default:
        throw const FormatException('unsupported auth_from_env.type');
    }
  }

  static Uri? _parseSafeHttpUri(String raw) {
    final uri = Uri.tryParse(raw.trim());
    if (uri == null || !uri.hasScheme || uri.host.isEmpty) return null;
    if (uri.scheme != 'http' && uri.scheme != 'https') return null;
    if (uri.userInfo.isNotEmpty) return null;
    return uri;
  }

  // ══════════════════════════════════════════════════════════════════════════
  // A0. READ-ONLY DESKTOP HTTP
  // ══════════════════════════════════════════════════════════════════════════

  /// Fetch a text/JSON HTTP resource from the user's desktop network.
  ///
  /// The Python agent exposes this as ``desktop__http_request`` and requires
  /// explicit user authorization before dispatch.  This executor layer keeps
  /// the operation bounded: GET and POST only, http(s) only, no credential
  /// headers, no binary payloads, capped response bytes, and bounded redirects.
  /// POST is supported for search/query APIs (Elasticsearch, Graylog, GraphQL)
  /// that require a request body.
  static Future<Map<String, dynamic>> httpRequest(
    Map<String, dynamic> args,
  ) async {
    var rawUrl = (args['url'] ?? '').toString().trim();
    final urlFromEnv = (args['url_from_env'] ?? '').toString().trim();
    if (rawUrl.isNotEmpty && urlFromEnv.isNotEmpty) {
      return _error(
        'http_request: provide either url or url_from_env, not both',
      );
    }
    if (rawUrl.isEmpty && urlFromEnv.isNotEmpty) {
      try {
        rawUrl = await _requiredEnvValue(urlFromEnv);
      } on FormatException catch (e) {
        return _error('http_request: ${e.message}');
      }
    }
    final method = (args['method'] ?? 'GET').toString().trim().toUpperCase();
    if (rawUrl.isEmpty) return _error('http_request: url is required');
    if (method != 'GET' && method != 'POST') {
      return _error('http_request: only GET and POST are supported');
    }
    final startUri = _parseSafeHttpUri(rawUrl);
    if (startUri == null) {
      return _error(
        'http_request: only absolute http(s) URLs without embedded credentials are supported',
      );
    }

    final Map<String, String> headers;
    final List<String> allowedHosts;
    try {
      headers = _parseHttpHeaders(args['headers']);
      allowedHosts = _parseStringList(args['allowed_hosts']);
    } on FormatException catch (e) {
      return _error('http_request: ${e.message}');
    }
    if (allowedHosts.isNotEmpty &&
        !_hostMatchesAllowed(startUri.host, allowedHosts)) {
      return _error('http_request: host is outside active Skill allowed_hosts');
    }
    final Map<String, String> envAuthHeaders;
    try {
      envAuthHeaders = await _parseEnvBackedHttpAuth(args['auth_from_env']);
    } on FormatException catch (e) {
      return _error('http_request: ${e.message}');
    }

    final timeoutSec = _boundedIntArg(args, 'timeout_seconds', 20, 5, 60);
    final maxBytes = _boundedIntArg(
      args,
      'max_response_bytes',
      _maxHttpResponseBytes,
      1024,
      _maxHttpResponseBytesHardCap,
    );
    final timeout = Duration(seconds: timeoutSec);
    final client = HttpClient()..connectionTimeout = timeout;
    Uri current = startUri;
    final redirects = <Map<String, Object?>>[];
    var currentMethod = method;
    final requestBody = method == 'POST' ? (args['body'] ?? '').toString() : '';

    try {
      for (
        var redirectCount = 0;
        redirectCount <= _maxHttpRedirects;
        redirectCount++
      ) {
        final request = await client
            .openUrl(currentMethod, current)
            .timeout(timeout);
        request.followRedirects = false;
        request.headers.set(
          HttpHeaders.acceptHeader,
          'application/json, text/plain, */*',
        );
        headers.forEach((name, value) => request.headers.set(name, value));
        envAuthHeaders.forEach(
          (name, value) => request.headers.set(name, value),
        );

        // Write body for POST requests.
        if (currentMethod == 'POST' && requestBody.isNotEmpty) {
          if (!headers.keys.any((h) => h.toLowerCase() == 'content-type')) {
            request.headers.set(
              HttpHeaders.contentTypeHeader,
              'application/json; charset=utf-8',
            );
          }
          request.write(requestBody);
        }

        final response = await request.close().timeout(timeout);
        final status = response.statusCode;
        final isRedirect = status >= 300 && status < 400;
        if (isRedirect) {
          final location = response.headers.value(HttpHeaders.locationHeader);
          await response.drain<void>();
          if (location == null || location.trim().isEmpty) {
            return _error(
              'http_request: redirect response missing Location header',
            );
          }
          if (redirectCount == _maxHttpRedirects) {
            return _error('http_request: too many redirects');
          }
          final next = current.resolve(location);
          final safeNext = _parseSafeHttpUri(next.toString());
          if (safeNext == null) {
            return _error(
              'http_request: redirect target is not a safe http(s) URL',
            );
          }
          if (allowedHosts.isNotEmpty &&
              !_hostMatchesAllowed(safeNext.host, allowedHosts)) {
            return _error(
              'http_request: redirect target is outside active Skill allowed_hosts',
            );
          }
          redirects.add({'status': status, 'location': safeNext.toString()});
          current = safeNext;
          // RFC 7231: 301/302/303 redirect converts POST to GET.
          if (currentMethod == 'POST' &&
              (status == 301 || status == 302 || status == 303)) {
            currentMethod = 'GET';
          }
          continue;
        }

        final contentLength = response.contentLength;
        // Content-Length pre-check: if the server advertises a larger body we
        // still stream-read up to maxBytes and truncate — do NOT hard-reject.
        if (!_isHttpTextContent(response.headers.contentType)) {
          await response.drain<void>();
          final mime = response.headers.contentType?.mimeType ?? 'unknown';
          return _error('http_request: unsupported_content_type $mime');
        }

        final bytes = BytesBuilder(copy: false);
        var total = 0;
        var truncated = false;
        await for (final chunk in response.timeout(timeout)) {
          total += chunk.length;
          if (total > maxBytes) {
            // Keep bytes collected so far and stop reading.  Do not call
            // response.drain() here: HttpClientResponse is a single-
            // subscription stream and this await-for loop is already the
            // active listener.  Breaking cancels the current subscription;
            // the HttpClient is closed in finally below.
            final overshoot = total - maxBytes;
            final usable = chunk.length - overshoot;
            if (usable > 0) bytes.add(chunk.sublist(0, usable));
            truncated = true;
            break;
          }
          bytes.add(chunk);
        }

        final bodyBytes = bytes.takeBytes();
        final charset = response.headers.contentType?.charset?.toLowerCase();
        final body = charset == 'iso-8859-1' || charset == 'latin1'
            ? latin1.decode(bodyBytes)
            : utf8.decode(bodyBytes, allowMalformed: true);
        final responseHeaders = <String, String>{};
        for (final name in const [
          HttpHeaders.contentTypeHeader,
          HttpHeaders.contentLengthHeader,
          HttpHeaders.lastModifiedHeader,
          HttpHeaders.etagHeader,
        ]) {
          final value = response.headers.value(name);
          if (value != null) responseHeaders[name] = value;
        }
        final result = <String, Object?>{
          'status': status,
          'reason': response.reasonPhrase,
          'url': current.toString(),
          'redirects': redirects,
          'headers': responseHeaders,
          'bytes': bodyBytes.length,
          'body': body,
        };
        if (truncated) {
          result['truncated'] = true;
          result['truncated_at_bytes'] = maxBytes;
          if (contentLength > 0) {
            result['original_content_length'] = contentLength;
          }
          result['truncation_warning'] =
              'Response was truncated; body may be incomplete JSON/text';
        }
        return _success(result);
      }
      return _error('http_request: too many redirects');
    } on TimeoutException {
      return _error('http_request: timed out after ${timeoutSec}s');
    } on SocketException catch (e) {
      return _error('http_request: network error: ${e.message}');
    } on HandshakeException catch (e) {
      return _error('http_request: TLS handshake failed: $e');
    } on Object catch (e) {
      return _error(
        'http_request: failed: $e',
        errorCode: 'client_executor_exception',
        retryable: false,
      );
    } finally {
      client.close(force: true);
    }
  }

  /// Check env var presence for active Skill runtime requirements.
  ///
  /// Values are intentionally never returned.  The agent only learns whether
  /// the desktop app process can see a declared variable, which is enough to
  /// diagnose GUI-process env mismatches without leaking credentials.
  static Future<Map<String, dynamic>> checkEnvironment(
    Map<String, dynamic> args,
  ) async {
    final List<String> names;
    try {
      names = _parseStringList(args['names']);
    } on FormatException catch (e) {
      return _error('check_environment: ${e.message}');
    }
    if (names.isEmpty) return _error('check_environment: names are required');
    final source = await ShellEnvironment.sourceLabel;
    final items = <Map<String, Object?>>[];
    for (final name in names.take(24)) {
      if (!_envNameRegex.hasMatch(name)) {
        return _error('check_environment: invalid env var name: $name');
      }
      final present = await ShellEnvironment.isPresent(name);
      items.add({'name': name, 'present': present, 'source': source});
    }
    return _success({'source': source, 'items': items});
  }

  // ══════════════════════════════════════════════════════════════════════════
  // A.  FILE SYSTEM OPERATIONS
  // ══════════════════════════════════════════════════════════════════════════

  /// Read a file's content.  Returns text for text files, base64 for binary.
  static Future<Map<String, dynamic>> readFile(
    Map<String, dynamic> args,
  ) async {
    final rawPath = args['path'] as String? ?? '';
    final encoding = args['encoding'] as String? ?? 'utf-8';

    final (resolved, pathError) = _resolveAndValidatePath(rawPath);
    if (resolved == null) return _error(pathError!);

    final file = File(resolved);
    if (!await file.exists()) {
      return _error('File not found: $rawPath');
    }

    final stat = await file.stat();
    if (stat.size > _maxReadBytes) {
      return _error(
        'File too large: ${stat.size} bytes '
        '(max ${_maxReadBytes ~/ 1024 ~/ 1024} MB)',
      );
    }

    try {
      if (encoding == 'binary') {
        final bytes = await file.readAsBytes();
        return _success('[binary:base64]${base64Encode(bytes)}');
      }
      final content = await file.readAsString(
        encoding: Encoding.getByName(encoding) ?? utf8,
      );
      return _success(content);
    } catch (e) {
      return _error('Failed to read file: $e');
    }
  }

  /// Write content to a file.
  static Future<Map<String, dynamic>> writeFile(
    Map<String, dynamic> args,
  ) async {
    final rawPath = args['path'] as String? ?? '';
    final content = args['content'] as String? ?? '';
    final createDirs = args['create_dirs'] as bool? ?? false;

    if (content.length > _maxWriteBytes) {
      return _error(
        'Content too large: ${content.length} bytes '
        '(max ${_maxWriteBytes ~/ 1024 ~/ 1024} MB)',
      );
    }

    final (resolved, pathError) = _resolveAndValidatePath(
      rawPath,
      checkSystemDirs: true,
    );
    if (resolved == null) return _error(pathError!);

    try {
      final file = File(resolved);
      if (createDirs) {
        await file.parent.create(recursive: true);
      }
      await file.writeAsString(content, flush: true);
      final stat = await file.stat();
      return _success('Written ${stat.size} bytes to $rawPath');
    } catch (e) {
      return _error('Failed to write file: $e');
    }
  }

  // ── Image persistence (constraint #91) ───────────────────────────────────

  /// File extensions that may be used by `saveGeneratedImage`.
  ///
  /// Constrained to common raster image formats so the tool cannot be
  /// repurposed to drop arbitrary binaries.  Extension is matched case-
  /// insensitively against the resolved canonical path.
  static const Set<String> _saveImageAllowedExtensions = {
    '.jpg',
    '.jpeg',
    '.png',
    '.webp',
    '.gif',
  };

  /// Maximum image-bytes accepted by [saveGeneratedImage].  Mirrors the
  /// Python-side `_MAX_DOWNLOAD_BYTES` (20 MB).
  static const int _saveImageMaxBytes = 20 * 1024 * 1024;

  /// Persist an AI-generated image to the user's local disk.
  ///
  /// Invoked exclusively via the ``silent_tool_call`` SSE channel from the
  /// server-side `generate_image` tool body.  Never directly model-callable.
  ///
  /// Args (all required unless noted):
  ///
  ///   * ``path``        — absolute or ``~``-relative path inside the user's
  ///                       allowed roots.  Must end in one of
  ///                       [_saveImageAllowedExtensions].
  ///   * ``content_b64`` — base64-encoded image bytes (≤ [_saveImageMaxBytes]).
  ///   * ``create_dirs`` — whether to create missing parent directories
  ///                       (default ``true`` because the user-preferred
  ///                       directory may not yet exist).
  ///
  /// Defence layers (in order):
  ///
  ///   1. Path canonicalisation + symlink resolution + system-dir blocklist
  ///      via [_resolveAndValidatePath] (same machinery as [writeFile]).
  ///   2. Extension whitelist — refuses any non-image extension regardless
  ///      of the bytes' actual content.
  ///   3. Size cap — refuses payloads above [_saveImageMaxBytes] without
  ///      decoding.
  ///   4. Atomic write via a sibling ``.part`` file + rename, so a crash
  ///      mid-write never leaves a half-image on disk.
  ///
  /// Returns ``data`` = canonical absolute path on success, used by the
  /// server to construct the ``file:///`` URL surfaced to the LLM.
  static Future<Map<String, dynamic>> saveGeneratedImage(
    Map<String, dynamic> args,
  ) async {
    final rawPath = args['path'] as String? ?? '';
    final contentB64 = args['content_b64'] as String? ?? '';
    final createDirs = args['create_dirs'] as bool? ?? true;

    if (rawPath.isEmpty) {
      return _error('save_generated_image: path is required');
    }
    if (contentB64.isEmpty) {
      return _error('save_generated_image: content_b64 is required');
    }

    final (resolved, pathError) = _resolveAndValidatePath(
      rawPath,
      checkSystemDirs: true,
    );
    if (resolved == null) return _error(pathError!);

    // Extension whitelist — case-insensitive.
    final lowered = resolved.toLowerCase();
    final hasAllowedExt = _saveImageAllowedExtensions.any(lowered.endsWith);
    if (!hasAllowedExt) {
      return _error(
        'save_generated_image: extension not allowed; expected one of '
        '${_saveImageAllowedExtensions.join(", ")}',
      );
    }

    // Decode bytes — defensive against malformed base64 strings.
    Uint8List bytes;
    try {
      bytes = base64Decode(contentB64);
    } catch (e) {
      return _error('save_generated_image: invalid base64 payload: $e');
    }
    if (bytes.isEmpty) {
      return _error('save_generated_image: decoded payload is empty');
    }
    if (bytes.length > _saveImageMaxBytes) {
      return _error(
        'save_generated_image: image too large: ${bytes.length} bytes '
        '(max ${_saveImageMaxBytes ~/ 1024 ~/ 1024} MB)',
      );
    }

    try {
      final target = File(resolved);
      if (createDirs) {
        await target.parent.create(recursive: true);
      }
      // Atomic write: stage to ``<target>.part`` then rename so a crash or
      // power loss never produces a half-baked image at the canonical path.
      final stagingPath = '$resolved.part';
      final staging = File(stagingPath);
      await staging.writeAsBytes(bytes, flush: true);
      // ``rename`` overwrites on POSIX; on Windows ``File.rename`` fails when
      // the target exists, so delete first.
      if (await target.exists() && Platform.isWindows) {
        await target.delete();
      }
      await staging.rename(resolved);
      debugPrint(
        '[DesktopTool] saveGeneratedImage: wrote ${bytes.length} bytes to $resolved',
      );
      return _success(resolved);
    } catch (e) {
      return _error('Failed to save generated image: $e');
    }
  }

  /// List directory contents.
  static Future<Map<String, dynamic>> listFiles(
    Map<String, dynamic> args,
  ) async {
    final rawPath = args['path'] as String? ?? '';
    final recursive = args['recursive'] as bool? ?? false;
    final maxEntries = args['max_entries'] as int? ?? 200;

    final (resolved, pathError) = _resolveAndValidatePath(rawPath);
    if (resolved == null) return _error(pathError!);

    final dir = Directory(resolved);
    if (!await dir.exists()) {
      return _error('Directory not found: $rawPath');
    }

    try {
      final entries = <String>[];
      var count = 0;

      await for (final entity in dir.list(
        recursive: recursive,
        followLinks: false,
      )) {
        if (count >= maxEntries) {
          entries.add('... (truncated at $maxEntries entries)');
          break;
        }
        // Validate symlink targets — a symlink inside the sandbox may point
        // to a system directory outside the allowed roots.  Skip silently to
        // avoid information disclosure.
        if (entity is Link) {
          try {
            final target = await entity.resolveSymbolicLinks();
            final (_, targetErr) = _resolveAndValidatePath(target);
            if (targetErr != null) continue;
          } catch (_) {
            continue; // Broken symlink — skip.
          }
        }
        final stat = await entity.stat();
        final typeTag = stat.type == FileSystemEntityType.directory
            ? '[D]'
            : '[F]';
        final size = stat.type == FileSystemEntityType.file
            ? ' (${_formatSize(stat.size)})'
            : '';
        final modified = stat.modified.toIso8601String().substring(0, 19);
        final relativePath = p.relative(entity.path, from: resolved);
        entries.add('$typeTag $relativePath$size  $modified');
        count++;
      }

      return _success(entries.join('\n'));
    } catch (e) {
      return _error('Failed to list directory: $e');
    }
  }

  /// Search for files by name pattern or content.
  static Future<Map<String, dynamic>> searchFiles(
    Map<String, dynamic> args,
  ) async {
    final rawPath = args['path'] as String? ?? '';
    final namePattern = args['name_pattern'] as String?;
    final contentPattern = args['content_pattern'] as String?;
    final maxResults = args['max_results'] as int? ?? 50;
    final extraExcludeDirs = args['exclude_dirs'];

    final (resolved, pathError) = _resolveAndValidatePath(rawPath);
    if (resolved == null) return _error(pathError!);

    final dir = Directory(resolved);
    if (!await dir.exists()) {
      return _error('Directory not found: $rawPath');
    }

    try {
      // Build name glob regex if provided.
      RegExp? nameRegex;
      if (namePattern != null && namePattern.isNotEmpty) {
        // Convert simple glob to regex: * → .*, ? → ., . → \.
        final regexStr = namePattern
            .replaceAll('.', r'\.')
            .replaceAll('*', '.*')
            .replaceAll('?', '.');
        nameRegex = RegExp('^$regexStr\$', caseSensitive: false);
      }

      // Merge default exclusions with any additional ones from Python.
      final exclusions = Set<String>.of(_defaultSearchExcludedDirs);
      if (extraExcludeDirs is List) {
        for (final d in extraExcludeDirs) {
          if (d is String && d.isNotEmpty) {
            exclusions.add(d.toLowerCase());
          }
        }
      }

      final contentLower = contentPattern?.toLowerCase();
      final matches = <String>[];
      var count = 0;

      await for (final entity in _walkWithExclusions(
        dir,
        excludedDirs: exclusions,
      )) {
        if (count >= maxResults) break;
        if (entity is! File) continue;

        final baseName = p.basename(entity.path);

        // Name filter.
        if (nameRegex != null && !nameRegex.hasMatch(baseName)) continue;

        // Content filter.
        if (contentLower != null) {
          try {
            final stat = await entity.stat();
            // Skip large files for content search.
            if (stat.size > _maxContentSearchBytes) continue;
            final content = await entity.readAsString();
            if (!content.toLowerCase().contains(contentLower)) continue;
          } catch (_) {
            continue; // Binary or unreadable — skip.
          }
        }

        final relativePath = p.relative(entity.path, from: resolved);
        matches.add(relativePath);
        count++;
      }

      return _success(
        matches.isEmpty ? 'No matching files found.' : matches.join('\n'),
      );
    } catch (e) {
      return _error('Failed to search files: $e');
    }
  }

  /// Create a directory.
  static Future<Map<String, dynamic>> createDirectory(
    Map<String, dynamic> args,
  ) async {
    final rawPath = args['path'] as String? ?? '';
    final recursive = args['recursive'] as bool? ?? true;

    final (resolved, pathError) = _resolveAndValidatePath(
      rawPath,
      checkSystemDirs: true,
    );
    if (resolved == null) return _error(pathError!);

    try {
      final dir = Directory(resolved);
      await dir.create(recursive: recursive);
      return _success('Created directory: $rawPath');
    } catch (e) {
      return _error('Failed to create directory: $e');
    }
  }

  /// Move or rename a file/directory.
  static Future<Map<String, dynamic>> moveFile(
    Map<String, dynamic> args,
  ) async {
    final rawSource = args['source'] as String? ?? '';
    final rawDest = args['destination'] as String? ?? '';

    final (resolvedSrc, srcErr) = _resolveAndValidatePath(
      rawSource,
      checkSystemDirs: true,
    );
    if (resolvedSrc == null) return _error(srcErr!);

    final (resolvedDst, dstErr) = _resolveAndValidatePath(
      rawDest,
      checkSystemDirs: true,
    );
    if (resolvedDst == null) return _error(dstErr!);

    try {
      final srcType = await FileSystemEntity.type(resolvedSrc);
      if (srcType == FileSystemEntityType.notFound) {
        return _error('Source not found: $rawSource');
      }
      try {
        if (srcType == FileSystemEntityType.directory) {
          await Directory(resolvedSrc).rename(resolvedDst);
        } else {
          await File(resolvedSrc).rename(resolvedDst);
        }
      } on FileSystemException catch (e) {
        // A plain `rename` cannot move across filesystems / mount points
        // (EXDEV on POSIX, ERROR_NOT_SAME_DEVICE on Windows).  This is the
        // common case when importing a file from another disk into the
        // workspace.  Fall back to a recursive copy followed by delete.
        if (_isCrossDeviceError(e)) {
          await _copyThenDelete(
            resolvedSrc,
            resolvedDst,
            isDirectory: srcType == FileSystemEntityType.directory,
          );
        } else {
          rethrow;
        }
      }
      return _success('Moved $rawSource → $rawDest');
    } catch (e) {
      return _error('Failed to move: $e');
    }
  }

  /// Whether [e] indicates a cross-filesystem move (rename across devices).
  ///
  /// POSIX reports `EXDEV` (errno 18); Windows reports
  /// `ERROR_NOT_SAME_DEVICE` (17).  We also match the textual message as a
  /// defensive fallback for platforms that surface a non-standard code.
  static bool _isCrossDeviceError(FileSystemException e) {
    final code = e.osError?.errorCode;
    if (code == 18 || code == 17) return true;
    final msg = (e.osError?.message ?? e.message).toLowerCase();
    return msg.contains('cross-device') ||
        msg.contains('different disk') ||
        msg.contains('not the same device') ||
        msg.contains('not same device');
  }

  /// Recursively copy [src] to [dst] then delete [src].  Used as the
  /// cross-filesystem fallback for [moveFile].
  static Future<void> _copyThenDelete(
    String src,
    String dst, {
    required bool isDirectory,
  }) async {
    if (isDirectory) {
      final srcDir = Directory(src);
      final dstDir = Directory(dst);
      await dstDir.create(recursive: true);
      await for (final entity in srcDir.list(
        recursive: false,
        followLinks: false,
      )) {
        final name = p.basename(entity.path);
        final childDst = p.join(dst, name);
        if (entity is Directory) {
          await _copyThenDelete(entity.path, childDst, isDirectory: true);
        } else if (entity is File) {
          await entity.copy(childDst);
        }
        // Links are skipped — moving symlinks across devices is unsupported.
      }
      await srcDir.delete(recursive: true);
    } else {
      await File(src).copy(dst);
      await File(src).delete();
    }
  }

  /// List the immediate children of [rawPath] as structured entries for the
  /// workspace file browser (non-recursive lazy loading).
  ///
  /// Returns `_success` with a `data` payload of
  /// `List<Map<String, dynamic>>` where each entry is
  /// `{name, path, is_dir, size, modified}`.  Symlinks whose targets escape
  /// the sandbox are skipped silently.
  static Future<Map<String, dynamic>> listEntriesStructured(
    Map<String, dynamic> args,
  ) async {
    final rawPath = args['path'] as String? ?? '';
    final maxEntries = args['max_entries'] as int? ?? 1000;

    final (resolved, pathError) = _resolveAndValidatePath(rawPath);
    if (resolved == null) return _error(pathError!);

    final dir = Directory(resolved);
    if (!await dir.exists()) {
      return _error('Directory not found: $rawPath');
    }

    try {
      final entries = <Map<String, dynamic>>[];
      var count = 0;
      await for (final entity in dir.list(recursive: false, followLinks: false)) {
        if (count >= maxEntries) break;
        if (entity is Link) {
          try {
            final target = await entity.resolveSymbolicLinks();
            final (_, targetErr) = _resolveAndValidatePath(target);
            if (targetErr != null) continue;
          } catch (_) {
            continue;
          }
        }
        FileStat stat;
        try {
          stat = await entity.stat();
        } catch (_) {
          continue;
        }
        final isDir = stat.type == FileSystemEntityType.directory;
        entries.add(<String, dynamic>{
          'name': p.basename(entity.path),
          'path': entity.path,
          'is_dir': isDir,
          'size': isDir ? null : stat.size,
          'modified': stat.modified.toIso8601String(),
        });
        count++;
      }
      // Directories first, then alphabetical (case-insensitive).
      entries.sort((a, b) {
        final ad = a['is_dir'] as bool;
        final bd = b['is_dir'] as bool;
        if (ad != bd) return ad ? -1 : 1;
        return (a['name'] as String)
            .toLowerCase()
            .compareTo((b['name'] as String).toLowerCase());
      });
      return _success(entries);
    } catch (e) {
      return _error('Failed to list directory: $e');
    }
  }

  /// Delete a file or directory.
  static Future<Map<String, dynamic>> deleteFile(
    Map<String, dynamic> args,
  ) async {
    final rawPath = args['path'] as String? ?? '';
    final recursive = args['recursive'] as bool? ?? false;

    final (resolved, pathError) = _resolveAndValidatePath(
      rawPath,
      checkSystemDirs: true,
    );
    if (resolved == null) return _error(pathError!);

    try {
      final entityType = await FileSystemEntity.type(resolved);
      if (entityType == FileSystemEntityType.notFound) {
        return _error('Not found: $rawPath');
      }
      if (entityType == FileSystemEntityType.directory) {
        final dir = Directory(resolved);
        if (!recursive) {
          final hasChildren = await dir.list().any((_) => true);
          if (hasChildren) {
            return _error(
              'Directory is not empty.  Set recursive=true to delete.',
            );
          }
        }
        await dir.delete(recursive: recursive);
      } else {
        await File(resolved).delete();
      }
      return _success('Deleted: $rawPath');
    } catch (e) {
      return _error('Failed to delete: $e');
    }
  }

  /// Get file/directory metadata.
  static Future<Map<String, dynamic>> fileInfo(
    Map<String, dynamic> args,
  ) async {
    final rawPath = args['path'] as String? ?? '';

    final (resolved, pathError) = _resolveAndValidatePath(rawPath);
    if (resolved == null) return _error(pathError!);

    try {
      final stat = await FileStat.stat(resolved);
      if (stat.type == FileSystemEntityType.notFound) {
        return _error('Not found: $rawPath');
      }
      final info = StringBuffer()
        ..writeln('Path: $rawPath')
        ..writeln(
          'Type: ${stat.type == FileSystemEntityType.directory ? "directory" : "file"}',
        )
        ..writeln('Size: ${_formatSize(stat.size)}')
        ..writeln('Modified: ${stat.modified.toIso8601String()}')
        ..writeln('Accessed: ${stat.accessed.toIso8601String()}')
        ..writeln('Changed: ${stat.changed.toIso8601String()}')
        ..writeln('Mode: ${stat.modeString()}');
      return _success(info.toString().trimRight());
    } catch (e) {
      return _error('Failed to get file info: $e');
    }
  }

  /// Package a standard Agent Skill directory for server-side import.
  static Future<Map<String, dynamic>> packageSkillDirectory(
    Map<String, dynamic> args,
  ) async {
    final rawPath = args['path'] as String? ?? '';
    if (rawPath.trim().isEmpty) return _error('path is required');
    final maxFiles = _positiveIntArg(
      args['max_files'],
      _defaultSkillPackageMaxFiles,
    );
    final maxFileChars = _positiveIntArg(
      args['max_file_chars'],
      _defaultSkillPackageMaxFileChars,
    );
    final maxTotalChars = _positiveIntArg(
      args['max_total_chars'],
      _defaultSkillPackageMaxTotalChars,
    );

    final (resolved, pathError) = _resolveAndValidatePath(rawPath);
    if (resolved == null) return _error(pathError!);

    final root = Directory(resolved);
    if (!await root.exists()) return _error('not_directory');
    final skillFile = File(p.join(resolved, 'SKILL.md'));
    if (!await skillFile.exists()) return _error('skill_md_not_found');

    late final String skillMarkdown;
    try {
      skillMarkdown = await _readUtf8TextFile(
        skillFile,
        maxFileChars: maxFileChars,
      );
    } on FormatException {
      return _error('skill_md_not_utf8');
    } on FileSystemException catch (e) {
      return _error('skill_md_read_failed: ${e.message}');
    } on StateError catch (e) {
      return _error(e.message);
    }

    final files = <Map<String, String>>[];
    final skipped = <Map<String, String>>[];
    var totalChars = 0;
    final pending = <Directory>[root];

    while (pending.isNotEmpty) {
      final dir = pending.removeLast();
      List<FileSystemEntity> children;
      try {
        children = await dir.list(followLinks: false).toList();
      } on FileSystemException catch (e) {
        skipped.add({
          'filename': _relativeSkillPath(resolved, dir.path),
          'reason': 'list_failed:${e.osError?.errorCode ?? e.message}',
        });
        continue;
      }
      children.sort((a, b) => a.path.compareTo(b.path));
      for (final entity in children) {
        final type = FileSystemEntity.typeSync(entity.path, followLinks: false);
        final relativePath = _relativeSkillPath(resolved, entity.path);
        if (relativePath.isEmpty || relativePath == 'SKILL.md') continue;
        if (type == FileSystemEntityType.link) {
          skipped.add({'filename': relativePath, 'reason': 'symlink'});
          continue;
        }
        if (type == FileSystemEntityType.directory) {
          if (_shouldSkipSkillPackageDir(relativePath)) {
            skipped.add({
              'filename': relativePath,
              'reason': 'ignored_directory',
            });
          } else {
            pending.add(Directory(entity.path));
          }
          continue;
        }
        if (type != FileSystemEntityType.file) continue;
        if (!_isSafeSkillRelativePath(relativePath)) {
          skipped.add({'filename': relativePath, 'reason': 'unsafe_filename'});
          continue;
        }
        if (files.length >= maxFiles) {
          skipped.add({'filename': relativePath, 'reason': 'too_many_files'});
          continue;
        }
        String content;
        try {
          content = await _readUtf8TextFile(
            File(entity.path),
            maxFileChars: maxFileChars,
          );
        } on FormatException {
          skipped.add({
            'filename': relativePath,
            'reason': 'non_utf8_or_binary',
          });
          continue;
        } on StateError catch (e) {
          skipped.add({'filename': relativePath, 'reason': e.message});
          continue;
        } on FileSystemException catch (e) {
          skipped.add({
            'filename': relativePath,
            'reason': 'read_failed:${e.osError?.errorCode ?? e.message}',
          });
          continue;
        }
        if (totalChars + content.length > maxTotalChars) {
          skipped.add({'filename': relativePath, 'reason': 'total_size_limit'});
          continue;
        }
        totalChars += content.length;
        files.add({'filename': relativePath, 'content': content});
      }
    }
    files.sort((a, b) => a['filename']!.compareTo(b['filename']!));
    return _success({
      'root_path': resolved,
      'skill_markdown': skillMarkdown,
      'files': files,
      'skipped': skipped,
      'total_files': files.length,
      'total_chars': totalChars,
    });
  }

  /// Inspect a local image file and return metadata + Markdown embed snippet.
  ///
  /// Read-only — does not modify any files.  Validates the extension against a
  /// whitelist of common image formats before doing any I/O.
  static Future<Map<String, dynamic>> previewImage(
    Map<String, dynamic> args,
  ) async {
    const supportedExtensions = {
      '.jpg',
      '.jpeg',
      '.png',
      '.gif',
      '.webp',
      '.bmp',
      '.heic',
      '.avif',
    };

    final rawPath = args['path'] as String? ?? '';
    if (rawPath.isEmpty) return _error('path is required');

    final (resolved, pathError) = _resolveAndValidatePath(rawPath);
    if (resolved == null) return _error(pathError!);

    final ext = p.extension(resolved).toLowerCase();
    if (!supportedExtensions.contains(ext)) {
      return _error(
        'Unsupported image type: $ext. '
        'Supported: ${supportedExtensions.map((e) => e.substring(1).toUpperCase()).join(', ')}',
      );
    }

    final file = File(resolved);
    try {
      if (!await file.exists()) {
        return _error('Image file not found: $rawPath');
      }

      final stat = await file.stat();
      const maxBytes = 200 * 1024 * 1024; // 200 MB safety cap
      if (stat.size > maxBytes) {
        return _error(
          'Image too large (${(stat.size / 1024 / 1024).toStringAsFixed(1)} MB, max 200 MB)',
        );
      }

      final fileName = p.basename(resolved);
      final format = ext.replaceFirst('.', '').toUpperCase();
      final sizeMb = (stat.size / (1024 * 1024)).toStringAsFixed(1);
      // Build the file:// URL.  On Windows resolved may use backslashes; convert.
      final posixPath = resolved.replaceAll(r'\', '/');
      final fileUrl = posixPath.startsWith('/')
          ? 'file://$posixPath'
          : 'file:///$posixPath';

      final info = StringBuffer()
        ..writeln('📷 $fileName ($format · $sizeMb MB)')
        ..writeln('Path: $resolved')
        ..writeln('Markdown: ![$fileName]($fileUrl)')
        ..write(
          'Tip: Replace the alt text with a descriptive caption for accessibility.',
        );

      return _success(info.toString());
    } catch (e) {
      return _error('Failed to preview image: $e');
    }
  }

  // ── Image scanning for Vision LLM matching ───────────────────────────────

  /// Maximum dimension (px) for the longest edge of a thumbnail.
  static const int _thumbMaxDim = 512;

  /// Maximum bytes per raw image file to consider for thumbnail creation.
  static const int _maxScanImageBytes = 20 * 1024 * 1024; // 20 MB

  /// Hard cap on the number of image files collected during recursive scans.
  static const int _maxRecursiveFiles = 500;

  /// Image extensions accepted by the scan (subset of [previewImage]).
  static const Set<String> _scanExtensions = {
    '.jpg',
    '.jpeg',
    '.png',
    '.gif',
    '.webp',
    '.bmp',
  };

  /// Scan a directory for images and return thumbnails for Vision LLM matching.
  ///
  /// Reads `.ai_image_index.json` for cached captions; returns base64
  /// thumbnails only for uncached images.  Thumbnails are resized to
  /// [_thumbMaxDim] px on the longest edge to minimize transfer size.
  ///
  /// Supports recursive scanning via the `recursive` argument (default false).
  /// Hard cap: [_maxRecursiveFiles] files regardless of `max_files`.
  static Future<Map<String, dynamic>> scanImagesForMatching(
    Map<String, dynamic> args,
  ) async {
    final rawPath = args['path'] as String? ?? '';
    final maxFiles = (args['max_files'] as int?) ?? 10;
    final recursive = (args['recursive'] as bool?) ?? false;

    if (rawPath.isEmpty) return _error('path is required');

    final (resolved, pathError) = _resolveAndValidatePath(rawPath);
    if (resolved == null) return _error(pathError!);

    final dir = Directory(resolved);
    if (!await dir.exists()) {
      return _error('Directory not found: $rawPath');
    }

    // 1. Collect candidate image files.
    final imageFiles = <File>[];
    final collectLimit = recursive ? _maxRecursiveFiles : maxFiles * 3;
    try {
      await for (final entity in dir.list(
        recursive: recursive,
        followLinks: false,
      )) {
        if (entity is File) {
          final ext = p.extension(entity.path).toLowerCase();
          if (_scanExtensions.contains(ext)) {
            imageFiles.add(entity);
            if (imageFiles.length >= collectLimit) break;
          }
        }
      }
    } catch (e) {
      return _error('Failed to scan directory: $e');
    }

    final totalImages = imageFiles.length;

    // Sort by modification time (most recent first) for relevance.
    final statCache = <File, FileStat>{};
    for (final f in imageFiles) {
      try {
        statCache[f] = await f.stat();
      } catch (_) {
        // Skip unreadable files.
      }
    }
    imageFiles.retainWhere((f) => statCache.containsKey(f));
    imageFiles.sort((a, b) {
      final sa = statCache[a]!;
      final sb = statCache[b]!;
      return sb.modified.compareTo(sa.modified); // newest first
    });

    // 2. Read existing caption cache (.ai_image_index.json).
    Map<String, dynamic> existingIndex = {};
    final indexFile = File(p.join(resolved, '.ai_image_index.json'));
    try {
      if (await indexFile.exists()) {
        final content = await indexFile.readAsString();
        final decoded = jsonDecode(content);
        if (decoded is Map<String, dynamic>) {
          existingIndex = decoded;
        }
      }
    } catch (_) {
      // Ignore corrupt or unreadable cache files.
    }

    // Build a lookup map: "filename|size_bytes" → caption for fast O(1) hits.
    final captionLookup = <String, String>{};
    if (existingIndex['images'] is List) {
      for (final entry in existingIndex['images'] as List) {
        if (entry is Map<String, dynamic> && entry['caption'] is String) {
          final fn = entry['filename'] as String? ?? '';
          final sb = entry['size_bytes'];
          if (fn.isNotEmpty && sb != null) {
            captionLookup['$fn|$sb'] = entry['caption'] as String;
          }
        }
      }
    }

    // 3. Build results: cached caption OR base64 thumbnail.
    final results = <Map<String, dynamic>>[];

    for (final file in imageFiles) {
      if (results.length >= maxFiles) break;

      final stat = statCache[file];
      if (stat == null) continue;

      final sizeBytes = stat.size;
      if (sizeBytes == 0 || sizeBytes > _maxScanImageBytes) continue;

      final filename = p.basename(file.path);

      // Check cache (match by filename + size).
      final cachedCaption = captionLookup['$filename|$sizeBytes'];

      if (cachedCaption != null) {
        results.add({
          'filename': filename,
          'path': file.path,
          'size_bytes': sizeBytes,
          'cached_caption': cachedCaption,
        });
        continue;
      }

      // No cache hit — create thumbnail in a background isolate.
      try {
        final bytes = await file.readAsBytes();
        final thumb = await compute(_resizeImageIsolate, [bytes, _thumbMaxDim]);
        if (thumb != null) {
          results.add({
            'filename': filename,
            'path': file.path,
            'size_bytes': sizeBytes,
            'base64_thumb': base64Encode(thumb),
            'mime_type': 'image/jpeg',
          });
        }
      } catch (e) {
        debugPrint('[DesktopTool] Thumbnail creation failed for $filename: $e');
        // Skip this file — it may be corrupt or in an unsupported format.
      }
    }

    return _success({
      'total_images_in_dir': totalImages,
      'scanned': results.length,
      'files': results,
    });
  }

  /// Persist newly-generated Vision LLM captions to `.ai_image_index.json`.
  ///
  /// Called by the Python agent after `match_images_with_vision` generates
  /// new captions.  Merges incoming entries with any existing cache file,
  /// deduplicating by filename + size_bytes (newer entries win).
  static Future<Map<String, dynamic>> updateImageIndex(
    Map<String, dynamic> args,
  ) async {
    final rawPath = args['path'] as String? ?? '';
    final entries = args['entries'] as List?;

    if (rawPath.isEmpty) return _error('path is required');
    if (entries == null || entries.isEmpty) {
      return _error('entries is required');
    }

    final (resolved, pathError) = _resolveAndValidatePath(rawPath);
    if (resolved == null) return _error(pathError!);

    final indexFile = File(p.join(resolved, '.ai_image_index.json'));

    // Read existing index.
    List<Map<String, dynamic>> existing = [];
    try {
      if (await indexFile.exists()) {
        final content = await indexFile.readAsString();
        final decoded = jsonDecode(content);
        if (decoded is Map<String, dynamic> && decoded['images'] is List) {
          for (final e in decoded['images'] as List) {
            if (e is Map<String, dynamic>) existing.add(e);
          }
        }
      }
    } catch (_) {
      // Start fresh if corrupt.
    }

    // Build lookup for dedup: "filename|size_bytes" → index in existing.
    final lookup = <String, int>{};
    for (var i = 0; i < existing.length; i++) {
      final fn = existing[i]['filename'] as String? ?? '';
      final sb = existing[i]['size_bytes'];
      if (fn.isNotEmpty && sb != null) lookup['$fn|$sb'] = i;
    }

    // Merge new entries.
    for (final entry in entries) {
      if (entry is! Map<String, dynamic>) continue;
      final fn = entry['filename'] as String? ?? '';
      final sb = entry['size_bytes'];
      final caption = entry['caption'] as String? ?? '';
      if (fn.isEmpty || sb == null || caption.isEmpty) continue;

      final key = '$fn|$sb';
      final merged = {'filename': fn, 'size_bytes': sb, 'caption': caption};
      if (lookup.containsKey(key)) {
        existing[lookup[key]!] = merged;
      } else {
        lookup[key] = existing.length;
        existing.add(merged);
      }
    }

    // Write back.
    try {
      final json = jsonEncode({'images': existing});
      await indexFile.writeAsString(json, flush: true);
    } catch (e) {
      return _error('Failed to write cache: $e');
    }

    return _success('Updated ${entries.length} entries');
  }

  /// Open a file or folder with the operating-system default handler.
  ///
  /// Backs the Python tool `desktop__open_with_default_app(path)`.
  ///
  /// This is the **only** correct path for any "open this file" / "show in
  /// folder" intent.  Going through [runCommand] with shell builtins such as
  /// `Invoke-Item` / `Start-Process` / `open` / `xdg-open` is forbidden by
  /// design because:
  ///
  ///   * Per-call HITL approval is required for `desktop__run_command`
  ///     (`_ALWAYS_ASK_TOOLS`), which makes every open-file request a
  ///     two-step interaction.
  ///   * PowerShell `-Command` argument quoting routinely mangles Unicode
  ///     (Chinese, Japanese, Korean) and space-containing paths, producing
  ///     `exit_code_X` retry loops.
  ///
  /// Implementation notes:
  ///
  ///   * Path is resolved + sandbox-checked via [_resolveAndValidatePath]
  ///     (`checkSystemDirs: true`) so the model cannot ask the OS to launch
  ///     `/etc/passwd`, `C:\\Windows\\System32\\config\\SAM`, etc.
  ///   * The launcher process is started **detached** ([ProcessStartMode.detached])
  ///     so it survives this isolate exiting and the function returns
  ///     immediately — the launcher (Explorer / Finder / xdg-open) takes
  ///     ownership of the file's lifecycle from here.
  ///   * Windows uses `explorer.exe <path>` — Explorer handles CJK and
  ///     space-containing paths natively via its own argument parser, with
  ///     no PowerShell quoting layer in between.
  ///   * macOS uses `/usr/bin/open <path>` (the absolute path avoids `$PATH`
  ///     hijacking surprises).
  ///   * Linux uses `xdg-open <path>` (freedesktop.org standard).
  static Future<Map<String, dynamic>> openWithDefaultApp(
    Map<String, dynamic> args,
  ) async {
    final rawPath = args['path'] as String? ?? '';
    if (rawPath.isEmpty) return _error('Empty path');

    final (resolved, err) = _resolveAndValidatePath(
      rawPath,
      checkSystemDirs: true,
    );
    if (resolved == null) return _error(err!);

    // The launcher must be able to see the target — fail closed otherwise
    // so the model gets a deterministic "not found" rather than a silent
    // success that opens nothing.
    final exists =
        File(resolved).existsSync() || Directory(resolved).existsSync();
    if (!exists) {
      return _error('Path does not exist: $resolved');
    }

    final String executable;
    final List<String> launcherArgs;
    if (Platform.isWindows) {
      // Use 'cmd /c start' instead of explorer.exe — explorer has issues
      // with paths containing spaces (interprets them as multiple args).
      // The empty "" is the window title required by 'start' when the target
      // path is quoted.
      executable = 'cmd';
      launcherArgs = ['/c', 'start', '""', '"$resolved"'];
    } else if (Platform.isMacOS) {
      executable = '/usr/bin/open';
      launcherArgs = [resolved];
    } else if (Platform.isLinux) {
      executable = 'xdg-open';
      launcherArgs = [resolved];
    } else {
      return _error('Unsupported platform for open_with_default_app');
    }

    try {
      final process = await Process.start(
        executable,
        launcherArgs,
        mode: ProcessStartMode.detached,
        runInShell: false,
      );
      return _success({
        'path': resolved,
        'launcher': executable,
        'pid': process.pid,
      });
    } catch (e) {
      return _error('Failed to launch default app for $resolved: $e');
    }
  }

  /// Reveal a file in the system file manager (Finder / Explorer / Nautilus).
  ///
  /// Unlike [openWithDefaultApp] which opens the file with its associated
  /// application, this highlights the file in its containing folder:
  ///   - macOS:   `/usr/bin/open -R <path>` (selects in Finder)
  ///   - Windows: `explorer.exe /select,<path>`
  ///   - Linux:   `xdg-open <parent directory>` (no "select" support)
  ///
  /// This is a lightweight UI convenience — does NOT go through sandbox
  /// validation because exported files often live outside workspace roots
  /// (e.g. ~/Documents). Callers should only pass paths obtained from
  /// successful tool results.
  static Future<void> revealInFileManager(String filePath) async {
    if (filePath.isEmpty) return;
    final path = filePath.trim();
    if (!File(path).existsSync() && !Directory(path).existsSync()) return;

    try {
      if (Platform.isMacOS) {
        await Process.start(
          '/usr/bin/open',
          ['-R', path],
          mode: ProcessStartMode.detached,
          runInShell: false,
        );
      } else if (Platform.isWindows) {
        await Process.start(
          'explorer.exe',
          ['/select,', path],
          mode: ProcessStartMode.detached,
          runInShell: false,
        );
      } else if (Platform.isLinux) {
        final parent = File(path).parent.path;
        await Process.start(
          'xdg-open',
          [parent],
          mode: ProcessStartMode.detached,
          runInShell: false,
        );
      }
    } catch (_) {
      // Fire-and-forget — UI layer handles user feedback.
    }
  }

  /// Launch a desktop application by name.
  ///
  /// Platform behaviour:
  ///   - macOS:   ``/usr/bin/open -a <appName>``
  ///   - Windows: ``start "" "<appName>"`` via ``cmd /c`` (resolves Start Menu
  ///              shortcuts and App Paths registry)
  ///   - Linux:   direct binary name via ``Process.start``
  ///
  /// The process is started **detached** — the function returns as soon as
  /// the OS hands off to the application.  This is fire-and-forget; the tool
  /// does not wait for the launched application to exit.
  static Future<Map<String, dynamic>> launchApp(
    Map<String, dynamic> args,
  ) async {
    final appName = (args['app_name'] as String? ?? '').trim();
    if (appName.isEmpty) return _error('Empty app_name');

    // Basic sanitisation: reject obviously dangerous patterns.
    if (appName.contains('..') ||
        appName.contains('/') ||
        appName.contains(r'\') ||
        appName.contains('\x00') ||
        appName.contains(';') ||
        appName.contains('|') ||
        appName.contains('&') ||
        appName.contains('`') ||
        appName.contains('\$')) {
      return _error(
        'Invalid app_name: must be a plain application name without path '
        'separators or shell metacharacters',
      );
    }

    // Cap length to avoid abuse.
    if (appName.length > 128) {
      return _error('app_name too long (max 128 characters)');
    }

    final String executable;
    final List<String> launcherArgs;

    if (Platform.isMacOS) {
      // macOS: `open -a "AppName"` uses LaunchServices to resolve .app bundles.
      executable = '/usr/bin/open';
      launcherArgs = ['-a', appName];
    } else if (Platform.isWindows) {
      // Windows: `cmd /c start "" "AppName"` resolves App Paths registry keys
      // and Start Menu shortcuts.  The empty "" is required so that `start`
      // treats the next quoted argument as the target, not a window title.
      executable = 'cmd';
      launcherArgs = ['/c', 'start', '', appName];
    } else if (Platform.isLinux) {
      // Linux: assume app_name is the binary name on PATH.
      executable = appName;
      launcherArgs = [];
    } else {
      return _error('Unsupported platform for launch_app');
    }

    try {
      final process = await Process.start(
        executable,
        launcherArgs,
        mode: ProcessStartMode.detached,
        runInShell: false,
      );
      return _success({
        'app_name': appName,
        'launcher': executable,
        'pid': process.pid,
      });
    } catch (e) {
      // On macOS, `open -a` returns exit code 1 if the app isn't found, but
      // Process.start itself shouldn't throw unless the launcher binary
      // doesn't exist.  On Windows, cmd always exists.  On Linux, a missing
      // binary will throw ProcessException.
      final errStr = e.toString();
      if (errStr.contains('No such file or directory') ||
          errStr.contains('The system cannot find') ||
          errStr.contains('ProcessException')) {
        return {
          'ok': false,
          'error': 'app_not_found',
          'data': {
            'app_name': appName,
            'message':
                'Application "$appName" was not found.  Verify the exact '
                'application name (case-sensitive on Linux).',
          },
        };
      }
      return _error('Failed to launch application "$appName": $e');
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Screenshot
  // ─────────────────────────────────────────────────────────────────────────

  /// Capture a screenshot of the primary desktop screen.
  ///
  /// Platform behaviour:
  ///   - macOS:   ``screencapture -x -t png <path>`` (silent, no shutter sound)
  ///   - Windows: PowerShell ``System.Windows.Forms.Screen`` +
  ///              ``System.Drawing.Bitmap``
  ///   - Linux:   tries ``scrot``, then ``gnome-screenshot -f``, then
  ///              ``import -window root`` (ImageMagick)
  ///
  /// On success returns:
  ///   ```json
  ///   { "ok": true, "data": { "path": "/abs/path.png", "format": "png",
  ///                            "size_bytes": 12345 } }
  ///   ```
  ///
  /// On macOS Screen Recording permission denial returns:
  ///   ```json
  ///   { "ok": false, "error": "screen_recording_permission_denied",
  ///     "data": { "platform": "macos", "guidance": "..." } }
  ///   ```
  ///
  /// When no capture utility is found (Linux) returns:
  ///   ```json
  ///   { "ok": false, "error": "not_supported",
  ///     "data": { "tried": ["scrot", ...] } }
  ///   ```
  static Future<Map<String, dynamic>> takeScreenshot(
    Map<String, dynamic> args,
  ) async {
    if (!isSupported) {
      return _error('Desktop tools not supported on this platform');
    }

    // Build the output path.
    final rawDir = (args['save_to_directory'] as String? ?? '').trim();
    final String resolvedPath;

    if (rawDir.isNotEmpty) {
      // Caller-supplied directory — validate it.
      final (resolved, err) = _resolveAndValidatePath(
        rawDir,
        checkSystemDirs: true,
      );
      if (resolved == null) return _error(err!);
      final dir = Directory(resolved);
      if (!dir.existsSync()) {
        try {
          dir.createSync(recursive: true);
        } catch (e) {
          return _error('Cannot create save directory: $e');
        }
      }
      final ts = DateTime.now().millisecondsSinceEpoch;
      resolvedPath = p.join(resolved, 'screenshot-$ts.png');
    } else {
      // Default: ~/Pictures/chat-agent/
      final home = Platform.environment['HOME'] ??
          Platform.environment['USERPROFILE'] ??
          '';
      if (home.isEmpty) {
        return _error('Cannot determine home directory for default screenshot path');
      }
      final dirPath = p.join(home, 'Pictures', 'chat-agent');
      final dir = Directory(dirPath);
      if (!dir.existsSync()) {
        try {
          dir.createSync(recursive: true);
        } catch (e) {
          return _error('Cannot create default screenshot directory: $e');
        }
      }
      final ts = DateTime.now().millisecondsSinceEpoch;
      resolvedPath = p.join(dirPath, 'screenshot-$ts.png');
    }

    if (Platform.isMacOS) {
      return _takeScreenshotMacOS(resolvedPath);
    } else if (Platform.isWindows) {
      return _takeScreenshotWindows(resolvedPath);
    } else if (Platform.isLinux) {
      return _takeScreenshotLinux(resolvedPath);
    } else {
      return _error('Screenshot is not supported on this platform');
    }
  }

  /// macOS screenshot implementation using ``screencapture``.
  ///
  /// Returns a structured permission-denial error when Screen Recording has
  /// not been granted — Python ``_check_screenshot_result`` will surface the
  /// correct guidance to the user instead of retrying endlessly.
  static Future<Map<String, dynamic>> _takeScreenshotMacOS(String path) async {
    try {
      // -x suppresses the shutter sound; -t png forces PNG output.
      final result = await Process.run(
        'screencapture',
        ['-x', '-t', 'png', path],
        runInShell: false,
      );
      final stderr = result.stderr.toString();
      final combined = stderr.toLowerCase();
      if (result.exitCode != 0 ||
          combined.contains('could not create image from display') ||
          combined.contains('screen recording') ||
          combined.contains('avscapturedevice')) {
        // Auto-open System Settings to the Screen Recording pane so the user
        // can grant permission with a single click — no manual navigation.
        // Fire-and-forget; we don't await because we want to return the error
        // immediately so the agent can prompt the user.
        bool settingsOpened = false;
        try {
          await Process.run(
            'open',
            ['x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture'],
            runInShell: false,
          );
          settingsOpened = true;
        } catch (_) {
          // Fail-open: if we can't open System Settings (e.g. sandboxed env),
          // still return the structured error so the agent can guide the user.
        }
        return {
          'ok': false,
          'error': 'screen_recording_permission_denied',
          'data': {
            'platform': 'macos',
            'exit_code': result.exitCode,
            // Truncate stderr to avoid huge payloads.
            'stderr': stderr.length > 400 ? stderr.substring(0, 400) : stderr,
            // True if we successfully opened System Settings → Screen Recording.
            'settings_opened': settingsOpened,
            'guidance':
                'Open System Settings → Privacy & Security → Screen Recording '
                'and enable this application.  '
                'You may need to restart the app after granting permission.',
          },
        };
      }
      final sizeBytes = File(path).existsSync() ? File(path).lengthSync() : 0;
      return _success({'path': path, 'format': 'png', 'size_bytes': sizeBytes});
    } catch (e) {
      return _error('screencapture failed: $e');
    }
  }

  /// Windows screenshot using PowerShell + ``System.Windows.Forms``.
  static Future<Map<String, dynamic>> _takeScreenshotWindows(
    String path,
  ) async {
    // Escape single quotes in path for the PowerShell here-string.
    final escapedPath = path.replaceAll("'", "''...");
    final ps = [
      'Add-Type -AssemblyName System.Windows.Forms',
      'Add-Type -AssemblyName System.Drawing',
      r'$screen = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds',
      r'$bmp = New-Object System.Drawing.Bitmap $screen.Width, $screen.Height',
      r'$g = [System.Drawing.Graphics]::FromImage($bmp)',
      r'$g.CopyFromScreen($screen.Location, [System.Drawing.Point]::Empty, $screen.Size)',
      "\$bmp.Save('$escapedPath')",
      r'$g.Dispose()',
      r'$bmp.Dispose()',
    ].join('; ');
    try {
      final result = await Process.run(
        'powershell',
        ['-NonInteractive', '-Command', ps],
        runInShell: false,
      );
      if (result.exitCode != 0) {
        final stderr = result.stderr.toString();
        return _error(
          'Screenshot (Windows) failed: '
          '${stderr.length > 300 ? stderr.substring(0, 300) : stderr}',
        );
      }
      final sizeBytes =
          File(path).existsSync() ? File(path).lengthSync() : 0;
      return _success({'path': path, 'format': 'png', 'size_bytes': sizeBytes});
    } catch (e) {
      return _error('PowerShell screenshot failed: $e');
    }
  }

  /// Linux screenshot — tries scrot → gnome-screenshot → ImageMagick ``import``.
  static Future<Map<String, dynamic>> _takeScreenshotLinux(
    String path,
  ) async {
    final candidates = [
      ['scrot', path],
      ['gnome-screenshot', '-f', path],
      ['import', '-window', 'root', path],
    ];
    final tried = <String>[];
    for (final cmd in candidates) {
      tried.add(cmd[0]);
      try {
        final result = await Process.run(
          cmd[0],
          cmd.sublist(1),
          runInShell: false,
        );
        if (result.exitCode == 0 && File(path).existsSync()) {
          final sizeBytes = File(path).lengthSync();
          return _success({
            'path': path,
            'format': 'png',
            'size_bytes': sizeBytes,
          });
        }
      } catch (_) {
        // Command not found or not executable — try next.
      }
    }
    return {
      'ok': false,
      'error': 'not_supported',
      'data': {
        'tried': tried,
        'message':
            'No screen-capture utility found.  '
            'Install scrot or gnome-screenshot and try again.',
      },
    };
  }

  /// Execute a single shell command.
  ///
  /// Uses [Process.start] instead of [Process.run] with `.timeout()` because
  /// the latter only cancels the Dart Future — it does **not** kill the OS
  /// process.  On Windows, `Process.kill(ProcessSignal.sigterm)` is a no-op
  /// for processes spawned with shell wrappers, so we additionally invoke
  /// `taskkill /T /F /PID` to terminate the entire process tree.
  static Future<Map<String, dynamic>> runCommand(
    Map<String, dynamic> args,
  ) async {
    final command = args['command'] as String? ?? '';
    final rawWorkDir = args['working_directory'] as String?;
    final timeoutSec = args['timeout_seconds'] as int? ?? 60;

    if (command.isEmpty) return _error('Empty command');

    // Resolve working directory.
    final String workDir;
    if (rawWorkDir != null && rawWorkDir.isNotEmpty) {
      final (resolved, err) = _resolveAndValidatePath(rawWorkDir);
      if (resolved == null) return _error(err!);
      workDir = resolved;
    } else {
      workDir = _defaultWorkDir;
    }

    try {
      final shell = _shellExecutable;
      final shellArgs = _shellArgs(command);

      final process = await Process.start(
        shell,
        shellArgs,
        workingDirectory: workDir,
        environment: _cleanEnvironment,
        includeParentEnvironment: false,
        mode: ProcessStartMode.normal,
      );

      final stdoutBuf = StringBuffer();
      final stderrBuf = StringBuffer();

      // Collect stdout/stderr concurrently.
      final stdoutDone = process.stdout
          .transform(utf8.decoder)
          .listen((data) => stdoutBuf.write(data))
          .asFuture<void>();
      final stderrDone = process.stderr
          .transform(utf8.decoder)
          .listen((data) => stderrBuf.write(data))
          .asFuture<void>();

      // Wait for exit with a hard timeout.
      bool timedOut = false;
      final exitCode = await process.exitCode
          .timeout(Duration(seconds: timeoutSec), onTimeout: () async {
        timedOut = true;
        // Kill the process tree.
        await _killProcessTree(process.pid);
        return -1;
      });

      // Ensure streams are drained even after kill.
      await Future.wait([
        stdoutDone.catchError((_) {}),
        stderrDone.catchError((_) {}),
      ]);

      if (timedOut) {
        // Return whatever partial output was collected before the kill.
        final partial = StringBuffer();
        final pStdout = stdoutBuf.toString();
        final pStderr = stderrBuf.toString();
        if (pStdout.isNotEmpty) partial.writeln(_truncateOutput(pStdout));
        if (pStderr.isNotEmpty) {
          partial.writeln('[stderr]');
          partial.writeln(_truncateOutput(pStderr));
        }
        partial.writeln('[timed_out after ${timeoutSec}s]');
        return {
          'ok': false,
          'data': partial.toString().trimRight(),
          'error': 'timeout',
        };
      }

      final stdout = _truncateOutput(stdoutBuf.toString());
      final stderr = _truncateOutput(stderrBuf.toString());

      final output = StringBuffer();
      if (stdout.isNotEmpty) output.writeln(stdout);
      if (stderr.isNotEmpty) {
        output.writeln('[stderr]');
        output.writeln(stderr);
      }
      output.writeln('[exit_code: $exitCode]');

      final outputStr = output.toString().trimRight();
      // Surface non-zero exit codes as failures so the agent can accurately
      // diagnose errors (e.g. test failures, missing binaries) rather than
      // assuming the command succeeded.
      if (exitCode != 0) {
        return {
          'ok': false,
          'data': outputStr,
          'error': 'exit_code_$exitCode',
        };
      }
      return _success(outputStr);
    } on TimeoutException {
      return _error('Command timed out after ${timeoutSec}s');
    } catch (e) {
      return _error('Failed to execute command: $e');
    }
  }

  /// Kill a process and its entire child tree.
  ///
  /// On Windows, `Process.kill()` only sends `TerminateProcess` to the direct
  /// process — any child processes it spawned (e.g. `git`, `node`, `cmd`)
  /// survive.  `taskkill /T /F /PID` terminates the whole tree.
  /// On Unix, `Process.kill(sigterm)` sends signal to the process group leader
  /// which usually propagates to children.
  static Future<void> _killProcessTree(int pid) async {
    try {
      if (Platform.isWindows) {
        // /T = kill child processes, /F = force, /PID = target
        await Process.run('taskkill', ['/T', '/F', '/PID', '$pid']);
      } else {
        // Send SIGTERM to the process group (negative PID).
        Process.killPid(pid, ProcessSignal.sigterm);
        // Give a brief grace period, then SIGKILL if still alive.
        await Future<void>.delayed(const Duration(milliseconds: 500));
        Process.killPid(pid, ProcessSignal.sigkill);
      }
    } catch (_) {
      // Best-effort — process may have already exited.
    }
  }

  /// Execute a multi-line script via a temporary file.
  static Future<Map<String, dynamic>> runScript(
    Map<String, dynamic> args,
  ) async {
    final script = args['script'] as String? ?? '';
    final interpreter = args['interpreter'] as String? ?? 'auto';
    final rawWorkDir = args['working_directory'] as String?;
    final timeoutSec = args['timeout_seconds'] as int? ?? 120;

    if (script.isEmpty) return _error('Empty script');

    // Resolve working directory.
    final String workDir;
    if (rawWorkDir != null && rawWorkDir.isNotEmpty) {
      final (resolved, err) = _resolveAndValidatePath(rawWorkDir);
      if (resolved == null) return _error(err!);
      workDir = resolved;
    } else {
      workDir = _defaultWorkDir;
    }

    // Determine interpreter.
    final String exe;
    final String extension;
    switch (interpreter) {
      case 'bash':
        exe = '/bin/bash';
        extension = '.sh';
      case 'zsh':
        exe = '/bin/zsh';
        extension = '.sh';
      case 'powershell':
        exe = 'powershell.exe';
        extension = '.ps1';
      case 'python3':
        exe = 'python3';
        extension = '.py';
      case 'auto':
      default:
        if (Platform.isWindows) {
          exe = 'powershell.exe';
          extension = '.ps1';
        } else {
          exe = Platform.environment['SHELL'] ?? '/bin/bash';
          extension = '.sh';
        }
    }

    // Write to a temporary file and execute.
    final tmpDir = await Directory.systemTemp.createTemp('agent_script_');
    final tmpFile = File(p.join(tmpDir.path, 'script$extension'));

    try {
      await tmpFile.writeAsString(script);

      // Make executable on Unix-like systems.
      if (!Platform.isWindows) {
        await Process.run('chmod', ['+x', tmpFile.path]);
      }

      // On Windows, pass -ExecutionPolicy Bypass to allow running unsigned
      // .ps1 scripts without requiring machine-wide policy changes.
      final execArgs = exe.contains('powershell') || exe.contains('pwsh')
          ? ['-NoProfile', '-NonInteractive', '-ExecutionPolicy', 'Bypass', '-File', tmpFile.path]
          : [tmpFile.path];

      final result = await Process.run(
        exe,
        execArgs,
        workingDirectory: workDir,
        environment: _cleanEnvironment,
        includeParentEnvironment: false,
        stdoutEncoding: utf8,
        stderrEncoding: utf8,
      ).timeout(Duration(seconds: timeoutSec));

      final stdout = _truncateOutput(result.stdout as String);
      final stderr = _truncateOutput(result.stderr as String);

      final output = StringBuffer();
      if (stdout.isNotEmpty) output.writeln(stdout);
      if (stderr.isNotEmpty) {
        output.writeln('[stderr]');
        output.writeln(stderr);
      }
      output.writeln('[exit_code: ${result.exitCode}]');

      final outputStr = output.toString().trimRight();
      // Surface non-zero exit codes as failures so the agent accurately
      // reports test failures, compilation errors, etc.
      if (result.exitCode != 0) {
        return {
          'ok': false,
          'data': outputStr,
          'error': 'exit_code_${result.exitCode}',
        };
      }
      return _success(outputStr);
    } on TimeoutException {
      return _error('Script timed out after ${timeoutSec}s');
    } catch (e) {
      return _error('Failed to execute script: $e');
    } finally {
      // Best-effort cleanup.
      try {
        await tmpDir.delete(recursive: true);
      } catch (_) {}
    }
  }

  /// Execute a script bundled in a server-resolved Agent Skill package.
  static Future<Map<String, dynamic>> runSkillScript(
    Map<String, dynamic> args,
  ) async {
    final skillName = args['skill_name'] as String? ?? '';
    final scriptPath = _normaliseSkillRelativePath(args['script_path']);
    final interpreter = (args['interpreter'] as String? ?? 'auto')
        .toLowerCase();
    final timeoutSec = args['timeout_seconds'] as int? ?? 120;
    final rawFiles = args['files'];
    final rawArgs = args['args'];

    if (skillName.trim().isEmpty) return _error('skill_name is required');
    if (scriptPath == null || !_isSafeSkillRelativePath(scriptPath)) {
      return _error('invalid_script_path');
    }
    if (rawFiles is! List || rawFiles.isEmpty) {
      return _error('files are required');
    }
    final scriptArgs = <String>[];
    if (rawArgs is List) {
      for (final item in rawArgs) {
        scriptArgs.add(item.toString());
      }
    }

    final tmpDir = await Directory.systemTemp.createTemp('agent_skill_');
    try {
      for (final item in rawFiles) {
        if (item is! Map) continue;
        final filename = _normaliseSkillRelativePath(item['filename']);
        final content = item['content'];
        if (filename == null || !_isSafeSkillRelativePath(filename)) {
          return _error('invalid_bundle_filename');
        }
        if (content is! String) return _error('invalid_bundle_content');
        final targetPath = _joinInsideTemp(tmpDir.path, filename);
        if (targetPath == null) return _error('invalid_bundle_filename');
        final targetFile = File(targetPath);
        await targetFile.parent.create(recursive: true);
        await targetFile.writeAsString(content, flush: true);
      }

      final scriptFilePath = _joinInsideTemp(tmpDir.path, scriptPath);
      if (scriptFilePath == null) return _error('invalid_script_path');
      final scriptFile = File(scriptFilePath);
      if (!await scriptFile.exists()) return _error('script_not_found');
      if (!Platform.isWindows) {
        await Process.run('chmod', ['+x', scriptFile.path]);
      }

      final resolved = _skillScriptInterpreter(interpreter, scriptPath);
      if (resolved == null) return _error('unsupported_interpreter');
      final (exe, prefixArgs) = resolved;
      final env = Map<String, String>.from(_cleanEnvironment)
        ..['CLAUDE_SKILL_DIR'] = tmpDir.path
        ..['SKILL_DIR'] = tmpDir.path;

      final result = await Process.run(
        exe,
        [...prefixArgs, scriptFile.path, ...scriptArgs],
        workingDirectory: tmpDir.path,
        environment: env,
        includeParentEnvironment: false,
        stdoutEncoding: utf8,
        stderrEncoding: utf8,
      ).timeout(Duration(seconds: timeoutSec));

      final stdout = _truncateOutput(result.stdout as String);
      final stderr = _truncateOutput(result.stderr as String);
      final output = StringBuffer();
      if (stdout.isNotEmpty) output.writeln(stdout);
      if (stderr.isNotEmpty) {
        output.writeln('[stderr]');
        output.writeln(stderr);
      }
      output.writeln('[exit_code: ${result.exitCode}]');
      final outputStr = output.toString().trimRight();
      if (result.exitCode != 0) {
        return {
          'ok': false,
          'data': outputStr,
          'error': 'exit_code_${result.exitCode}',
        };
      }
      return _success(outputStr);
    } on TimeoutException {
      return _error('Skill script timed out after ${timeoutSec}s');
    } catch (e) {
      return _error('Failed to execute skill script: $e');
    } finally {
      try {
        await tmpDir.delete(recursive: true);
      } catch (_) {}
    }
  }

  // ── Helpers ──────────────────────────────────────────────────────────────

  static String? _normaliseSkillRelativePath(Object? raw) {
    if (raw is! String) return null;
    var value = raw.trim().replaceAll('\\', '/');
    const prefixes = [
      r'${CLAUDE_SKILL_DIR}/',
      r'$CLAUDE_SKILL_DIR/',
      '{skill_base_dir}/',
      'skill_base_dir/',
    ];
    for (final prefix in prefixes) {
      if (value.startsWith(prefix)) {
        value = value.substring(prefix.length);
        break;
      }
    }
    while (value.startsWith('./')) {
      value = value.substring(2);
    }
    value = value.replaceAll(RegExp(r'^/+|/+$'), '');
    return value.isEmpty ? null : value;
  }

  static String? _joinInsideTemp(String root, String relativePath) {
    final target = p.canonicalize(p.join(root, relativePath));
    final canonicalRoot = p.canonicalize(root);
    if (target != canonicalRoot &&
        !target.startsWith('$canonicalRoot${p.separator}')) {
      return null;
    }
    return target;
  }

  static (String, List<String>)? _skillScriptInterpreter(
    String interpreter,
    String scriptPath,
  ) {
    final ext = p.extension(scriptPath).toLowerCase();
    final selected = interpreter == 'auto'
        ? switch (ext) {
            '.py' => 'python',
            '.js' || '.mjs' || '.cjs' => 'node',
            '.sh' || '.bash' => 'bash',
            _ => 'sh',
          }
        : interpreter;
    return switch (selected) {
      'python' => ('python3', const <String>[]),
      'node' => ('node', const <String>[]),
      'bash' => (
        Platform.isWindows ? 'bash.exe' : '/bin/bash',
        const <String>[],
      ),
      'sh' => (Platform.isWindows ? 'sh.exe' : '/bin/sh', const <String>[]),
      _ => null,
    };
  }

  /// The default shell executable for the current platform.
  ///
  /// On Windows, prefers `pwsh.exe` (PowerShell 7+) which defaults to UTF-8.
  /// Falls back to `powershell.exe` (Windows PowerShell 5.1) if pwsh is not
  /// found on PATH.
  static String get _shellExecutable {
    if (Platform.isWindows) {
      // Prefer PowerShell 7+ (pwsh) — it defaults to UTF-8 output.
      final path = Platform.environment['PATH'] ?? '';
      final dirs = path.split(';');
      for (final dir in dirs) {
        if (dir.isEmpty) continue;
        final candidate = p.join(dir, 'pwsh.exe');
        if (File(candidate).existsSync()) return 'pwsh.exe';
      }
      return 'powershell.exe';
    }
    return Platform.environment['SHELL'] ?? '/bin/bash';
  }

  /// Build shell arguments for executing a single command string.
  ///
  /// On Windows (PowerShell 5.1), prepends `[Console]::OutputEncoding` and
  /// `$OutputEncoding` to UTF-8 so that Dart's `stdoutEncoding: utf8` can
  /// correctly decode CJK and other non-ASCII output.  PowerShell 7+ (pwsh)
  /// defaults to UTF-8 but the preamble is harmless and ensures consistency.
  static List<String> _shellArgs(String command) {
    if (Platform.isWindows) {
      // Force UTF-8 output encoding to avoid code-page garbling (cp936/932).
      const utf8Preamble =
          '[Console]::OutputEncoding=[System.Text.Encoding]::UTF8;'
          r'$OutputEncoding=[System.Text.Encoding]::UTF8;';
      return ['-NoProfile', '-NonInteractive', '-Command', '$utf8Preamble $command'];
    }
    return ['-c', command];
  }

  /// Default working directory (user home).
  static String get _defaultWorkDir =>
      Platform.environment['HOME'] ??
      Platform.environment['USERPROFILE'] ??
      '.';

  /// Sanitised environment — only essential variables.
  static Map<String, String> get _cleanEnvironment {
    final env = Platform.environment;
    return {
      if (env.containsKey('PATH')) 'PATH': env['PATH']!,
      if (env.containsKey('HOME')) 'HOME': env['HOME']!,
      if (env.containsKey('USERPROFILE')) 'USERPROFILE': env['USERPROFILE']!,
      if (env.containsKey('LANG')) 'LANG': env['LANG']!,
      if (env.containsKey('TERM')) 'TERM': env['TERM']!,
      // Windows-specific essentials.
      if (env.containsKey('SYSTEMROOT')) 'SYSTEMROOT': env['SYSTEMROOT']!,
      if (env.containsKey('TEMP')) 'TEMP': env['TEMP']!,
      if (env.containsKey('TMP')) 'TMP': env['TMP']!,
      // Windows: required by git, node, npm, python, and many CLI tools.
      if (env.containsKey('APPDATA')) 'APPDATA': env['APPDATA']!,
      if (env.containsKey('LOCALAPPDATA')) 'LOCALAPPDATA': env['LOCALAPPDATA']!,
      if (env.containsKey('HOMEDRIVE')) 'HOMEDRIVE': env['HOMEDRIVE']!,
      if (env.containsKey('HOMEPATH')) 'HOMEPATH': env['HOMEPATH']!,
      if (env.containsKey('COMSPEC')) 'COMSPEC': env['COMSPEC']!,
      if (env.containsKey('WINDIR')) 'WINDIR': env['WINDIR']!,
      if (env.containsKey('PROGRAMFILES'))
        'PROGRAMFILES': env['PROGRAMFILES']!,
      if (env.containsKey('PROGRAMFILES(X86)'))
        'PROGRAMFILES(X86)': env['PROGRAMFILES(X86)']!,
      if (env.containsKey('PROGRAMW6432'))
        'PROGRAMW6432': env['PROGRAMW6432']!,
      if (env.containsKey('COMMONPROGRAMFILES'))
        'COMMONPROGRAMFILES': env['COMMONPROGRAMFILES']!,
    };
  }

  static String _truncateOutput(String output) {
    if (output.length <= _maxOutputBytes) return output;
    return '${output.substring(0, _maxOutputBytes)}\n... (truncated at ${_maxOutputBytes ~/ 1024} KB)';
  }

  /// Recursively walk a directory tree, pruning directories whose base name
  /// (case-insensitive) appears in [excludedDirs].
  ///
  /// Unlike [Directory.list] with `recursive: true`, this implementation
  /// avoids **descending** into excluded directories at all, saving hundreds
  /// of thousands of `stat` calls on directories like `.git/objects/` or
  /// `node_modules/.package-lock/`.
  ///
  /// [yieldDirectories] controls whether directory entries themselves are
  /// emitted in the stream (needed by [listFiles] but not by [searchFiles]).
  static Stream<FileSystemEntity> _walkWithExclusions(
    Directory root, {
    required Set<String> excludedDirs,
    bool yieldDirectories = false,
  }) async* {
    try {
      await for (final entity in root.list(followLinks: false)) {
        if (entity is Directory) {
          final dirName = p.basename(entity.path).toLowerCase();
          if (excludedDirs.contains(dirName)) continue;
          if (yieldDirectories) yield entity;
          yield* _walkWithExclusions(
            entity,
            excludedDirs: excludedDirs,
            yieldDirectories: yieldDirectories,
          );
        } else {
          yield entity;
        }
      }
    } on FileSystemException {
      // Permission denied or inaccessible directory — skip silently.
    }
  }

  static String _formatSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / 1024 / 1024).toStringAsFixed(1)} MB';
    }
    return '${(bytes / 1024 / 1024 / 1024).toStringAsFixed(1)} GB';
  }

  static int _positiveIntArg(Object? value, int fallback) {
    if (value is int && value > 0) return value;
    if (value is num && value > 0) return value.toInt();
    if (value is String) {
      final parsed = int.tryParse(value.trim());
      if (parsed != null && parsed > 0) return parsed;
    }
    return fallback;
  }

  static String _relativeSkillPath(String root, String pathValue) {
    final relative = p.relative(pathValue, from: root).replaceAll('\\', '/');
    if (relative == '.') return '';
    return relative;
  }

  static bool _isSafeSkillRelativePath(String relativePath) {
    if (relativePath.isEmpty || relativePath.length > 255) return false;
    if (relativePath.startsWith('/') || relativePath.contains('\u0000')) {
      return false;
    }
    return _skillFileNameRegex.hasMatch(relativePath);
  }

  static bool _shouldSkipSkillPackageDir(String relativePath) {
    final parts = p
        .split(relativePath.replaceAll('\\', '/'))
        .where((part) => part.isNotEmpty)
        .map((part) => part.toLowerCase())
        .toList(growable: false);
    return parts.any(_skillPackageIgnoredDirs.contains);
  }

  static Future<String> _readUtf8TextFile(
    File file, {
    required int maxFileChars,
  }) async {
    final bytes = await file.readAsBytes();
    if (bytes.length > maxFileChars * 4) {
      throw StateError('file_too_large');
    }
    final content = utf8.decode(bytes, allowMalformed: false);
    if (content.length > maxFileChars) {
      throw StateError('file_too_large');
    }
    if (content.contains('\u0000')) {
      throw const FormatException('binary content');
    }
    return content;
  }

  // ── Codebase tools (Developer Agent Phase 2) ────────────────────────────

  /// Maximum wall-clock time for a single [searchText] or [findFiles] call.
  ///
  /// Must be **strictly below** the Python-side
  /// ``desktop_fs_result_timeout_seconds`` (default 60 s) to guarantee the
  /// Flutter task finishes and POSTs its result before the server cancels
  /// the pending future.  Without this cap a broad path like
  /// ``/Users/xin.y/IdeaProjects`` (all projects) would run >> 60 s, the
  /// Python future would time out, but the Flutter task would continue
  /// occupying the serial ``_desktopToolQueue`` slot — cascading timeout to
  /// **every** subsequent tool call for the rest of the turn.
  ///
  /// Production incident 2026-05-14 trace `4f66f182`: 5 consecutive tool
  /// calls across 3 rounds all timed out because a single broad
  /// ``searchText`` blocked the queue for > 3 minutes.
  static const Duration _codebaseToolMaxDuration = Duration(seconds: 50);

  /// Maximum number of file-system entities walked during a single
  /// [searchText] or [findFiles] call.
  ///
  /// Acts as a secondary safeguard complementing [_codebaseToolMaxDuration]:
  /// on SSDs the walker can enumerate > 100 k files before hitting the 50 s
  /// cap, so this limit prevents unbounded memory allocation for the result
  /// buffer even on fast storage.
  static const int _codebaseToolMaxFilesWalked = 20000;

  /// Maximum output size (chars) for a single [searchText] result.
  ///
  /// When the accumulated match output exceeds this limit the search stops
  /// and a warning is appended.  This prevents the Python-side
  /// ``tool_result_store`` from holding >100K payloads that the model then
  /// pulls inline via ``get_tool_result`` — the #1 cause of context-window
  /// blow-up in production trace ``6ecb0047`` (200K chars × 2 searches =
  /// ~700K tokens in 26 rounds).
  static const int _codebaseToolMaxResultChars = 80000;

  /// Grep-style text search across files in a directory tree.
  ///
  /// Supports literal and regex matching with configurable context lines.
  /// Skips [_defaultSearchExcludedDirs] and binary files automatically.
  ///
  /// Execution is bounded by [_codebaseToolMaxDuration],
  /// [_codebaseToolMaxFilesWalked], and [_codebaseToolMaxResultChars] for
  /// [_codebaseToolMaxFilesWalked] to prevent runaway scans from blocking
  /// the serial tool queue.  When either limit is hit the method returns
  /// partial results with a warning asking the model to narrow the path.
  static Future<Map<String, dynamic>> searchText(
    Map<String, dynamic> args,
  ) async {
    final query = args['query'] as String? ?? '';
    final rawPath = args['path'] as String? ?? '';
    final includePattern = args['include_pattern'] as String?;
    final excludePattern = args['exclude_pattern'] as String?;
    final isRegex = args['regex'] as bool? ?? false;
    final contextLines = (args['context_lines'] as int?) ?? 2;
    final limit = (args['limit'] as int?) ?? 100;

    if (query.isEmpty) return _error('Empty search query');

    final (resolved, pathError) = _resolveAndValidatePath(rawPath);
    if (resolved == null) return _error(pathError!);

    final dir = Directory(resolved);
    if (!await dir.exists()) {
      return _error('Directory not found: $rawPath');
    }

    try {
      final RegExp searchRegex;
      if (isRegex) {
        searchRegex = RegExp(query, multiLine: true);
      } else {
        searchRegex = RegExp(RegExp.escape(query), caseSensitive: false);
      }

      // Build include/exclude glob filters.
      RegExp? includeRegex;
      if (includePattern != null && includePattern.isNotEmpty) {
        includeRegex = _globToRegex(includePattern);
      }
      RegExp? excludeRegex;
      if (excludePattern != null && excludePattern.isNotEmpty) {
        excludeRegex = _globToRegex(excludePattern);
      }

      final exclusions = Set<String>.of(_defaultSearchExcludedDirs);
      final results = StringBuffer();
      var matchCount = 0;

      // Execution safeguards — prevent runaway scans from blocking the
      // serial tool queue and cascading-timeout all subsequent tool calls.
      final stopwatch = Stopwatch()..start();
      var filesWalked = 0;
      var timedOut = false;
      var fileLimitReached = false;
      var resultSizeLimitReached = false;

      await for (final entity in _walkWithExclusions(
        dir,
        excludedDirs: exclusions,
      )) {
        if (matchCount >= limit) break;
        // ── Output size guard ──
        if (results.length > _codebaseToolMaxResultChars) {
          resultSizeLimitReached = true;
          break;
        }

        // ── Safeguard checks (before any I/O on this entity) ──
        if (stopwatch.elapsed > _codebaseToolMaxDuration) {
          timedOut = true;
          break;
        }
        filesWalked++;
        if (filesWalked > _codebaseToolMaxFilesWalked) {
          fileLimitReached = true;
          break;
        }

        if (entity is! File) continue;

        final relPath = p.relative(entity.path, from: resolved);

        // Apply include/exclude filters on relative path.
        if (includeRegex != null && !includeRegex.hasMatch(relPath)) continue;
        if (excludeRegex != null && excludeRegex.hasMatch(relPath)) continue;

        // Skip large or binary files.
        try {
          final stat = await entity.stat();
          if (stat.size > _maxContentSearchBytes) continue;
        } on FileSystemException {
          continue;
        }

        String content;
        try {
          content = await entity.readAsString();
        } catch (_) {
          continue; // Binary or unreadable.
        }

        final lines = content.split('\n');
        final matchedLineIndices = <int>[];
        for (var i = 0; i < lines.length; i++) {
          if (searchRegex.hasMatch(lines[i])) {
            matchedLineIndices.add(i);
          }
        }
        if (matchedLineIndices.isEmpty) continue;

        // Group nearby matches and emit with context.
        for (final lineIdx in matchedLineIndices) {
          if (matchCount >= limit) break;
          final start = (lineIdx - contextLines).clamp(0, lines.length);
          final end = (lineIdx + contextLines + 1).clamp(0, lines.length);

          results.writeln('$relPath:${lineIdx + 1}');
          for (var j = start; j < end; j++) {
            final prefix = j == lineIdx ? '>' : ' ';
            results.writeln('$prefix ${j + 1} | ${lines[j]}');
          }
          results.writeln();
          matchCount++;
        }
      }

      // Build response with safeguard warnings when limits were hit.
      final warnings = <String>[];
      if (resultSizeLimitReached) {
        warnings.add(
          'Output size exceeded $_codebaseToolMaxResultChars chars — results '
          'are truncated. Use a more specific query, include_pattern '
          '(e.g. "*.java"), or narrow the path to a subdirectory.',
        );
      }
      if (timedOut) {
        warnings.add(
          'Search timed out after ${stopwatch.elapsed.inSeconds}s — results '
          'are partial. Narrow the path to a specific project directory.',
        );
      }
      if (fileLimitReached) {
        warnings.add(
          'Scanned $_codebaseToolMaxFilesWalked files — results are partial. '
          'Narrow the path to a specific project directory.',
        );
      }

      if (matchCount == 0 && warnings.isEmpty) {
        return _success('No matches found for: $query');
      }

      final header = StringBuffer();
      header.writeln(
        '$matchCount match(es) found (scanned $filesWalked files'
        '${stopwatch.elapsed.inSeconds > 1 ? ", ${stopwatch.elapsed.inSeconds}s" : ""})',
      );
      for (final w in warnings) {
        header.writeln('⚠️ $w');
      }
      header.writeln();
      return _success(header.toString() + results.toString().trimRight());
    } catch (e) {
      return _error('Search failed: $e');
    }
  }

  /// Find files by glob pattern in a directory tree.
  ///
  /// Execution is bounded by [_codebaseToolMaxDuration] and
  /// [_codebaseToolMaxFilesWalked] (same safeguards as [searchText]).
  static Future<Map<String, dynamic>> findFiles(
    Map<String, dynamic> args,
  ) async {
    final pattern = args['pattern'] as String? ?? '';
    final rawPath = args['path'] as String? ?? '';
    final limit = (args['limit'] as int?) ?? 200;

    if (pattern.isEmpty) return _error('Empty file pattern');

    final (resolved, pathError) = _resolveAndValidatePath(rawPath);
    if (resolved == null) return _error(pathError!);

    final dir = Directory(resolved);
    if (!await dir.exists()) {
      return _error('Directory not found: $rawPath');
    }

    try {
      final globRegex = _globToRegex(pattern);
      final exclusions = Set<String>.of(_defaultSearchExcludedDirs);
      final matches = <String>[];

      // Execution safeguards — same rationale as searchText.
      final stopwatch = Stopwatch()..start();
      var entitiesWalked = 0;
      var timedOut = false;
      var limitReached = false;

      await for (final entity in _walkWithExclusions(
        dir,
        excludedDirs: exclusions,
        yieldDirectories: true,
      )) {
        if (matches.length >= limit) break;

        // ── Safeguard checks ──
        if (stopwatch.elapsed > _codebaseToolMaxDuration) {
          timedOut = true;
          break;
        }
        entitiesWalked++;
        if (entitiesWalked > _codebaseToolMaxFilesWalked) {
          limitReached = true;
          break;
        }

        final relPath = p.relative(entity.path, from: resolved);
        final baseName = p.basename(entity.path);
        // Match against both basename and relative path.
        if (globRegex.hasMatch(baseName) || globRegex.hasMatch(relPath)) {
          final suffix = entity is Directory ? '/' : '';
          matches.add('$relPath$suffix');
        }
      }

      // Build response with safeguard warnings.
      final warnings = <String>[];
      if (timedOut) {
        warnings.add(
          'Search timed out after ${stopwatch.elapsed.inSeconds}s — results '
          'are partial. Narrow the path to a specific project directory.',
        );
      }
      if (limitReached) {
        warnings.add(
          'Scanned $_codebaseToolMaxFilesWalked entries — results are partial. '
          'Narrow the path to a specific project directory.',
        );
      }

      if (matches.isEmpty && warnings.isEmpty) {
        return _success('No files found matching: $pattern');
      }

      final buf = StringBuffer();
      buf.writeln(
        '${matches.length} file(s) found (scanned $entitiesWalked entries'
        '${stopwatch.elapsed.inSeconds > 1 ? ", ${stopwatch.elapsed.inSeconds}s" : ""})',
      );
      for (final w in warnings) {
        buf.writeln('⚠️ $w');
      }
      if (matches.isNotEmpty) buf.writeln(matches.join('\n'));
      return _success(buf.toString().trimRight());
    } catch (e) {
      return _error('Find failed: $e');
    }
  }

  /// Read a file with line numbers, supporting an optional line range.
  ///
  /// Returns numbered lines in the format ``  42 | line content`` to give
  /// the LLM precise positional context for targeted edits.
  static Future<Map<String, dynamic>> readContext(
    Map<String, dynamic> args,
  ) async {
    final rawPath = args['path'] as String? ?? '';
    final startLine = args['start_line'] as int? ?? 1;
    final endLine = args['end_line'] as int?;

    final (resolved, pathError) = _resolveAndValidatePath(rawPath);
    if (resolved == null) return _error(pathError!);

    final file = File(resolved);
    if (!await file.exists()) {
      return _error('File not found: $rawPath');
    }

    final stat = await file.stat();
    if (stat.size > _maxReadBytes) {
      return _error(
        'File too large: ${stat.size} bytes '
        '(max ${_maxReadBytes ~/ 1024 ~/ 1024} MB)',
      );
    }

    try {
      final content = await file.readAsString();
      final lines = content.split('\n');
      final totalLines = lines.length;

      // Clamp requested range.
      final start = startLine.clamp(1, totalLines);
      final end = (endLine ?? totalLines).clamp(start, totalLines);

      // Enforce max 500 lines per request.
      final effectiveEnd = (end - start + 1 > 500) ? start + 499 : end;

      final lineNumWidth = effectiveEnd.toString().length;
      final buf = StringBuffer();
      buf.writeln(
        '$rawPath  ($totalLines lines total, showing $start-$effectiveEnd)',
      );
      buf.writeln();
      for (var i = start; i <= effectiveEnd; i++) {
        final num = i.toString().padLeft(lineNumWidth);
        buf.writeln('$num | ${lines[i - 1]}');
      }

      return _success(buf.toString().trimRight());
    } catch (e) {
      return _error('Failed to read file: $e');
    }
  }

  /// Apply search-and-replace edits to a file.
  ///
  /// Supports a ``dry_run`` mode that returns a unified diff preview
  /// without writing to disk.  Each edit specifies ``old_string`` and
  /// ``new_string``; all edits are applied sequentially on the in-memory
  /// content and only flushed once (atomic write).
  static Future<Map<String, dynamic>> editFile(
    Map<String, dynamic> args,
  ) async {
    final rawPath = args['path'] as String? ?? '';
    final edits = args['edits'] as List<dynamic>? ?? [];
    final dryRun = args['dry_run'] as bool? ?? false;

    if (edits.isEmpty) return _error('No edits provided');
    if (edits.length > 20) {
      return _error('Too many edits: ${edits.length} (max 20)');
    }

    final (resolved, pathError) = _resolveAndValidatePath(
      rawPath,
      checkSystemDirs: true,
    );
    if (resolved == null) return _error(pathError!);

    final file = File(resolved);
    if (!await file.exists()) {
      return _error('File not found: $rawPath');
    }

    try {
      final original = await file.readAsString();
      var content = original;
      final applied = <String>[];
      final failed = <String>[];

      for (var i = 0; i < edits.length; i++) {
        final edit = edits[i];
        if (edit is! Map) {
          failed.add('Edit $i: not a map');
          continue;
        }
        final oldStr = (edit['old_string'] ?? edit['search']) as String?;
        final newStr = (edit['new_string'] ?? edit['replace']) as String?;
        if (oldStr == null || newStr == null) {
          failed.add(
            'Edit $i: missing old_string/new_string or search/replace',
          );
          continue;
        }
        if (oldStr.isEmpty) {
          failed.add('Edit $i: empty old_string');
          continue;
        }

        final idx = content.indexOf(oldStr);
        if (idx == -1) {
          failed.add('Edit $i: old_string not found');
          continue;
        }
        // Check for ambiguous match (multiple occurrences).
        if (content.indexOf(oldStr, idx + 1) != -1) {
          failed.add(
            'Edit $i: old_string matches multiple locations — add more context',
          );
          continue;
        }
        content =
            content.substring(0, idx) +
            newStr +
            content.substring(idx + oldStr.length);
        applied.add('Edit $i: OK');
      }

      if (applied.isEmpty) {
        return _error('All edits failed:\n${failed.join('\n')}');
      }

      // Build unified diff preview.
      final diff = _buildSimpleDiff(original, content, rawPath);

      String? backupId;
      if (!dryRun) {
        // Stash the original content *before* writing so the user can revert.
        backupId = _stashFileBackup(resolved, original);
        await file.writeAsString(content, flush: true);
      }

      final buf = StringBuffer();
      buf.writeln(
        dryRun
            ? '[DRY RUN — no changes written]'
            : '[${applied.length} edit(s) applied]',
      );
      if (failed.isNotEmpty) {
        buf.writeln('[${failed.length} edit(s) failed: ${failed.join('; ')}]');
      }
      buf.writeln();
      buf.write(diff);

      final result = _success(buf.toString().trimRight());
      if (backupId != null) {
        result['backup_id'] = backupId;
      }
      return result;
    } catch (e) {
      return _error('Failed to edit file: $e');
    }
  }

  /// Revert a file to its pre-edit state using a ``backup_id`` previously
  /// returned by [editFile].
  ///
  /// The backup entry is consumed (removed from the in-memory stack) on
  /// success to prevent double-revert.
  static Future<Map<String, dynamic>> revertEdit(
    Map<String, dynamic> args,
  ) async {
    final backupId = args['backup_id'] as String? ?? '';
    if (backupId.isEmpty) return _error('Missing backup_id');

    final entry = _fileEditBackups[backupId];
    if (entry == null) {
      return _error(
        'Backup not found (may have been evicted or already reverted)',
      );
    }

    try {
      final file = File(entry.canonicalPath);
      // Read current content for the diff preview.
      final currentContent = await file.exists()
          ? await file.readAsString()
          : '';

      await file.writeAsString(entry.originalContent, flush: true);

      // Consume the backup to prevent double-revert.
      _fileEditBackups.remove(backupId);

      final diff = _buildSimpleDiff(
        currentContent,
        entry.originalContent,
        entry.canonicalPath,
      );

      return _success('[Reverted to pre-edit state]\n\n$diff'.trimRight());
    } catch (e) {
      return _error('Failed to revert file: $e');
    }
  }

  /// Build a simple unified-diff-style output from two strings.
  static String _buildSimpleDiff(
    String original,
    String modified,
    String filePath,
  ) {
    final origLines = original.split('\n');
    final modLines = modified.split('\n');
    final buf = StringBuffer();
    buf.writeln('--- a/$filePath');
    buf.writeln('+++ b/$filePath');

    // Simple hunk-based diff: find changed regions.
    var i = 0;
    var j = 0;
    while (i < origLines.length || j < modLines.length) {
      // Skip identical lines.
      if (i < origLines.length &&
          j < modLines.length &&
          origLines[i] == modLines[j]) {
        i++;
        j++;
        continue;
      }
      // Found a difference — emit a hunk.
      final hunkStartOrig = i;
      final hunkStartMod = j;

      // Collect contiguous changed original lines.
      final removedLines = <String>[];
      final addedLines = <String>[];

      // Simple approach: advance until we find a matching line again.
      final syncLimit = 6; // Context resync window.
      var synced = false;
      while (i < origLines.length || j < modLines.length) {
        // Try to resync.
        if (i < origLines.length && j < modLines.length) {
          if (origLines[i] == modLines[j]) {
            synced = true;
            break;
          }
        }

        // Look ahead in modified for the current original line.
        if (i < origLines.length) {
          var foundInMod = false;
          for (
            var look = j;
            look < (j + syncLimit).clamp(0, modLines.length);
            look++
          ) {
            if (origLines[i] == modLines[look]) {
              // Emit added lines before this sync point.
              for (var k = j; k < look; k++) {
                addedLines.add(modLines[k]);
              }
              j = look;
              synced = true;
              foundInMod = true;
              break;
            }
          }
          if (synced) break;
          if (!foundInMod) {
            removedLines.add(origLines[i]);
            i++;
          }
        } else if (j < modLines.length) {
          addedLines.add(modLines[j]);
          j++;
        }
      }

      if (removedLines.isNotEmpty || addedLines.isNotEmpty) {
        buf.writeln(
          '@@ -${hunkStartOrig + 1},${removedLines.length} '
          '+${hunkStartMod + 1},${addedLines.length} @@',
        );
        for (final l in removedLines) {
          buf.writeln('-$l');
        }
        for (final l in addedLines) {
          buf.writeln('+$l');
        }
      }

      if (!synced) break;
    }

    return buf.toString();
  }

  /// Convert a simple glob pattern to a [RegExp].
  ///
  /// Handles ``*`` (any chars), ``?`` (single char), and literal ``.``.
  static RegExp _globToRegex(String glob) {
    final regexStr = glob
        .replaceAll('.', r'\.')
        .replaceAll('*', '.*')
        .replaceAll('?', '.');
    return RegExp('^$regexStr\$', caseSensitive: false);
  }

  /// Route a desktop__ command to the appropriate handler.
  ///
  /// Returns a result map shaped for the ``client-tool-result`` POST.
  static Future<Map<String, dynamic>> executeCommand(
    String command,
    Map<String, dynamic> args,
  ) async {
    debugPrint('[DesktopTool] Executing $command');
    try {
      return switch (command) {
        'read_file' => await readFile(args),
        'write_file' => await writeFile(args),
        'list_files' => await listFiles(args),
        'search_files' => await searchFiles(args),
        'create_directory' => await createDirectory(args),
        'move_file' => await moveFile(args),
        'delete_file' => await deleteFile(args),
        'file_info' => await fileInfo(args),
        'install_skill_directory' => await packageSkillDirectory(args),
        'package_skill_directory' => await packageSkillDirectory(args),
        'preview_image' => await previewImage(args),
        'find_images_matching' => await scanImagesForMatching(args),
        'index_images' => await scanImagesForMatching(args),
        'update_image_index' => await updateImageIndex(args),
        'export_document' => await doc_export.exportDocument(args),
        'check_environment' => await checkEnvironment(args),
        'http_request' => await httpRequest(args),
        'run_command' => await runCommand(args),
        'run_script' => await runScript(args),
        'run_skill_script' => await runSkillScript(args),
        'save_generated_image' => await saveGeneratedImage(args),
        'open_with_default_app' => await openWithDefaultApp(args),
        'launch_app' => await launchApp(args),
        'take_screenshot' => await takeScreenshot(args),
        // Developer Agent codebase tools (Phase 2)
        'search_text' => await searchText(args),
        'find_files' => await findFiles(args),
        'read_context' => await readContext(args),
        'edit_file' => await editFile(args),
        'revert_edit' => await revertEdit(args),
        _ => _error('Unknown desktop command: $command'),
      };
    } catch (e) {
      debugPrint('[DesktopTool] Unhandled error in $command: $e');
      return _error('Internal error: $e');
    }
  }

  /// Whether the desktop tool executor is available on this platform.
  static bool get isSupported =>
      !kIsWeb && (Platform.isMacOS || Platform.isWindows || Platform.isLinux);
}

// ── Top-level isolate function for image thumbnail creation ──────────────
// Must be top-level (not a method) for [compute] to work across isolates.

/// Decode an image and resize it to a JPEG thumbnail.
///
/// [params] is ``[Uint8List imageBytes, int maxDimension]``.
/// Returns the JPEG-encoded thumbnail bytes, or ``null`` on failure.
Uint8List? _resizeImageIsolate(List<dynamic> params) {
  final Uint8List bytes = params[0] as Uint8List;
  final int maxDim = params[1] as int;

  try {
    final decoded = img.decodeImage(bytes);
    if (decoded == null) return null;

    // Already within the size limit — just re-encode as JPEG.
    if (decoded.width <= maxDim && decoded.height <= maxDim) {
      return Uint8List.fromList(img.encodeJpg(decoded, quality: 75));
    }

    // Resize keeping aspect ratio (constrain longest edge).
    final resized = img.copyResize(
      decoded,
      width: decoded.width >= decoded.height ? maxDim : null,
      height: decoded.height > decoded.width ? maxDim : null,
      interpolation: img.Interpolation.linear,
    );

    return Uint8List.fromList(img.encodeJpg(resized, quality: 75));
  } catch (_) {
    return null;
  }
}

// ── File edit backup entry ──────────────────────────────────────────────

/// Holds the original content of a file before an ``edit_file`` operation.
///
/// Created by [DesktopToolExecutor._stashFileBackup] and consumed by
/// [DesktopToolExecutor.revertEdit].  Lives in-memory only — lost on
/// app restart, which is acceptable because the undo surface is
/// ephemeral by design (chat session scope).
class _FileBackupEntry {
  const _FileBackupEntry({
    required this.backupId,
    required this.canonicalPath,
    required this.originalContent,
    required this.createdAt,
  });

  final String backupId;
  final String canonicalPath;
  final String originalContent;
  final DateTime createdAt;
}
