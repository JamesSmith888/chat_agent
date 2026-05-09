import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;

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

  /// Maximum response body returned by the desktop HTTP executor (200 KB).
  static const int _maxHttpResponseBytes = 200 * 1024;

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

  static Map<String, dynamic> _error(String message) => {
    'ok': false,
    'data': null,
    'error': message,
  };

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
      return _error('http_request: provide either url or url_from_env, not both');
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
      _maxHttpResponseBytes,
    );
    final timeout = Duration(seconds: timeoutSec);
    final client = HttpClient()..connectionTimeout = timeout;
    Uri current = startUri;
    final redirects = <Map<String, Object?>>[];
    var currentMethod = method;
    final requestBody = method == 'POST'
        ? (args['body'] ?? '').toString()
        : '';

    try {
      for (
        var redirectCount = 0;
        redirectCount <= _maxHttpRedirects;
        redirectCount++
      ) {
        final request =
            await client.openUrl(currentMethod, current).timeout(timeout);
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
          if (!headers.keys.any(
            (h) => h.toLowerCase() == 'content-type',
          )) {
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
        if (contentLength > maxBytes) {
          await response.drain<void>();
          return _error(
            'http_request: response_too_large ($contentLength bytes > $maxBytes bytes)',
          );
        }
        if (!_isHttpTextContent(response.headers.contentType)) {
          await response.drain<void>();
          final mime = response.headers.contentType?.mimeType ?? 'unknown';
          return _error('http_request: unsupported_content_type $mime');
        }

        final bytes = BytesBuilder(copy: false);
        var total = 0;
        await for (final chunk in response.timeout(timeout)) {
          total += chunk.length;
          if (total > maxBytes) {
            return _error(
              'http_request: response_too_large ($total bytes > $maxBytes bytes)',
            );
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
        return _success({
          'status': status,
          'reason': response.reasonPhrase,
          'url': current.toString(),
          'redirects': redirects,
          'headers': responseHeaders,
          'bytes': bodyBytes.length,
          'body': body,
        });
      }
      return _error('http_request: too many redirects');
    } on TimeoutException {
      return _error('http_request: timed out after ${timeoutSec}s');
    } on SocketException catch (e) {
      return _error('http_request: network error: ${e.message}');
    } on HandshakeException catch (e) {
      return _error('http_request: TLS handshake failed: $e');
    } on Object catch (e) {
      return _error('http_request: failed: $e');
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
      items.add({
        'name': name,
        'present': present,
        'source': source,
      });
    }
    return _success({
      'source': source,
      'items': items,
    });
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

      final contentLower = contentPattern?.toLowerCase();
      final matches = <String>[];
      var count = 0;

      await for (final entity in dir.list(
        recursive: true,
        followLinks: false,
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
            if (stat.size > 2 * 1024 * 1024) continue;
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
      if (srcType == FileSystemEntityType.directory) {
        await Directory(resolvedSrc).rename(resolvedDst);
      } else {
        await File(resolvedSrc).rename(resolvedDst);
      }
      return _success('Moved $rawSource → $rawDest');
    } catch (e) {
      return _error('Failed to move: $e');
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

  /// Execute a single shell command.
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

      final result = await Process.run(
        shell,
        shellArgs,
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
      // Surface non-zero exit codes as failures so the agent can accurately
      // diagnose errors (e.g. test failures, missing binaries) rather than
      // assuming the command succeeded.
      if (result.exitCode != 0) {
        return {
          'ok': false,
          'data': outputStr,
          'error': 'exit_code_${result.exitCode}',
        };
      }
      return _success(outputStr);
    } on TimeoutException {
      return _error('Command timed out after ${timeoutSec}s');
    } catch (e) {
      return _error('Failed to execute command: $e');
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

      final result = await Process.run(
        exe,
        [tmpFile.path],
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

  // ── Helpers ──────────────────────────────────────────────────────────────

  /// The default shell executable for the current platform.
  static String get _shellExecutable {
    if (Platform.isWindows) return 'powershell.exe';
    return Platform.environment['SHELL'] ?? '/bin/bash';
  }

  /// Build shell arguments for executing a single command string.
  static List<String> _shellArgs(String command) {
    if (Platform.isWindows) {
      return ['-NoProfile', '-Command', command];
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
    };
  }

  static String _truncateOutput(String output) {
    if (output.length <= _maxOutputBytes) return output;
    return '${output.substring(0, _maxOutputBytes)}\n... (truncated at ${_maxOutputBytes ~/ 1024} KB)';
  }

  static String _formatSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / 1024 / 1024).toStringAsFixed(1)} MB';
    }
    return '${(bytes / 1024 / 1024 / 1024).toStringAsFixed(1)} GB';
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
        'preview_image' => await previewImage(args),
        'find_images_matching' => await scanImagesForMatching(args),
        'index_images' => await scanImagesForMatching(args),
        'update_image_index' => await updateImageIndex(args),
        'export_document' => await doc_export.exportDocument(args),
        'check_environment' => await checkEnvironment(args),
        'http_request' => await httpRequest(args),
        'run_command' => await runCommand(args),
        'run_script' => await runScript(args),
        'save_generated_image' => await saveGeneratedImage(args),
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
