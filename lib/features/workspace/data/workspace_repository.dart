import 'dart:async';
import 'dart:convert';
import 'dart:io' show Directory, Platform;
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../domain/workspace.dart';

/// Persistent CRUD store for [Workspace] objects.
///
/// All values live behind [FlutterSecureStorage] (wrapped by
/// `DesktopSafeStorage` per chat_agent constraint #2) — workspaces routinely
/// contain absolute paths to user project folders which we treat as
/// privacy-sensitive.
///
/// Storage layout (all string values):
///
/// * `workspace:_index` — JSON list of workspace IDs in insertion order.
/// * `workspace:<id>`   — JSON-encoded [Workspace].
/// * `workspace:_last_used` — id of the most recently activated workspace
///   (purely a UX hint; safe to clear).
///
/// **Sandbox red-line (chat_agent constraint #12)**: this repository runs
/// the same system-directory blacklist as `DesktopToolExecutor` against
/// every `rootPaths` entry on create / update.  A workspace is rejected
/// outright when any root path is inside a system directory; the
/// rationale is that a workspace user-grants those paths to the desktop
/// executor, so even a soft warning would be unsafe.
class WorkspaceRepository {
  WorkspaceRepository(this._storage);

  final FlutterSecureStorage _storage;

  static const String _indexKey = 'workspace:_index';
  static const String _lastUsedKey = 'workspace:_last_used';
  static String _itemKey(String id) => 'workspace:$id';

  /// Generated UUID v4 (manual implementation to avoid a new dependency).
  static String _newId() {
    final rand = Random.secure();
    final bytes = List<int>.generate(16, (_) => rand.nextInt(256));
    bytes[6] = (bytes[6] & 0x0F) | 0x40;
    bytes[8] = (bytes[8] & 0x3F) | 0x80;
    String hex(int n, int width) => n.toRadixString(16).padLeft(width, '0');
    String slice(int from, int to) =>
        bytes.sublist(from, to).map((b) => hex(b, 2)).join();
    return '${slice(0, 4)}-${slice(4, 6)}-${slice(6, 8)}-${slice(8, 10)}-${slice(10, 16)}';
  }

  Future<List<String>> _readIndex() async {
    final raw = await _storage.read(key: _indexKey);
    if (raw == null || raw.isEmpty) return <String>[];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded.whereType<String>().toList();
      }
    } on FormatException {
      // Corrupted index — log and fall through to empty list.
      debugPrint('WorkspaceRepository: corrupt index payload, resetting');
    }
    return <String>[];
  }

  Future<void> _writeIndex(List<String> ids) async {
    await _storage.write(key: _indexKey, value: jsonEncode(ids));
  }

  /// List all workspaces sorted by creation order (insertion order).
  Future<List<Workspace>> listAll() async {
    final ids = await _readIndex();
    final items = <Workspace>[];
    for (final id in ids) {
      final raw = await _storage.read(key: _itemKey(id));
      if (raw == null) continue;
      try {
        final json = jsonDecode(raw) as Map<String, dynamic>;
        items.add(Workspace.fromJson(json));
      } on Object catch (e) {
        debugPrint('WorkspaceRepository: skipping corrupt entry $id ($e)');
      }
    }
    return items;
  }

  Future<Workspace?> getById(String id) async {
    final raw = await _storage.read(key: _itemKey(id));
    if (raw == null) return null;
    try {
      return Workspace.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } on Object {
      return null;
    }
  }

  Future<String?> getLastUsedId() => _storage.read(key: _lastUsedKey);

  Future<void> setLastUsedId(String? id) async {
    if (id == null || id.isEmpty) {
      await _storage.delete(key: _lastUsedKey);
      return;
    }
    await _storage.write(key: _lastUsedKey, value: id);
  }

  Future<Workspace> create({
    required String name,
    String description = '',
    List<String> rootPaths = const <String>[],
    String imageSourcePath = '',
    String outputPath = '',
    String notes = '',
    List<String> preferredSkills = const <String>[],
    String preferredModelProvider = '',
    String preferredModel = '',
    WorkspacePlatformKind platformKind = WorkspacePlatformKind.pc,
    WorkspaceStorageKind storageKind = WorkspaceStorageKind.local,
  }) async {
    _validateName(name);
    _validatePath(imageSourcePath, allowEmpty: true);
    _validatePath(outputPath, allowEmpty: true);
    _validateNotes(notes);

    final existing = await listAll();
    if (existing.any((w) => w.name.trim() == name.trim())) {
      throw const WorkspaceValidationError(
        WorkspaceValidationCode.duplicateName,
        'A workspace with this name already exists.',
      );
    }

    final id = _newId();

    // Android workspaces own a single auto-provisioned app-private sandbox
    // directory.  The user never grants arbitrary on-disk roots on mobile
    // (no MANAGE_EXTERNAL_STORAGE); files are imported into this directory
    // instead (constraint #18 / Consideration #3).
    var effectiveRoots = rootPaths;
    if (platformKind == WorkspacePlatformKind.android &&
        effectiveRoots.isEmpty) {
      final provisioned = await _provisionAndroidRoot(id);
      effectiveRoots = <String>[provisioned];
    }

    _validateRootPaths(effectiveRoots);

    final now = DateTime.now();
    final ws = Workspace(
      id: id,
      name: name.trim(),
      description: description.trim(),
      platformKind: platformKind,
      storageKind: storageKind,
      rootPaths:
          List.unmodifiable(effectiveRoots.map((e) => e.trim()).toList()),
      imageSourcePath: imageSourcePath.trim(),
      outputPath: outputPath.trim(),
      notes: notes.trim(),
      preferredSkills: List.unmodifiable(
        preferredSkills.map((s) => s.trim()).where((s) => s.isNotEmpty).toList(),
      ),
      preferredModelProvider: preferredModelProvider.trim(),
      preferredModel: preferredModel.trim(),
      createdAt: now,
      updatedAt: now,
    );
    await _storage.write(key: _itemKey(ws.id), value: jsonEncode(ws.toJson()));
    final ids = await _readIndex();
    await _writeIndex([...ids, ws.id]);
    return ws;
  }

  /// Create and return the absolute path of an app-private sandbox directory
  /// for an Android workspace: ``<app-documents>/workspaces/<id>/``.
  ///
  /// The directory is created eagerly so the file browser has a valid
  /// (empty) root to display immediately after creation.
  Future<String> _provisionAndroidRoot(String id) async {
    try {
      final base = await getApplicationDocumentsDirectory();
      final dir = Directory(p.join(base.path, 'workspaces', id));
      await dir.create(recursive: true);
      return dir.path;
    } on Object catch (e) {
      throw WorkspaceValidationError(
        WorkspaceValidationCode.invalidPath,
        'Could not provision the workspace directory: $e',
      );
    }
  }

  Future<Workspace> update(Workspace next) async {
    _validateName(next.name);
    _validateRootPaths(next.rootPaths);
    _validatePath(next.imageSourcePath, allowEmpty: true);
    _validatePath(next.outputPath, allowEmpty: true);
    _validateNotes(next.notes);

    final existing = await listAll();
    if (!existing.any((w) => w.id == next.id)) {
      throw const WorkspaceValidationError(
        WorkspaceValidationCode.notFound,
        'Workspace does not exist.',
      );
    }
    if (existing.any((w) => w.id != next.id && w.name.trim() == next.name.trim())) {
      throw const WorkspaceValidationError(
        WorkspaceValidationCode.duplicateName,
        'A workspace with this name already exists.',
      );
    }

    final updated = next.copyWith(updatedAt: DateTime.now());
    await _storage.write(
      key: _itemKey(updated.id),
      value: jsonEncode(updated.toJson()),
    );
    return updated;
  }

  Future<void> delete(String id) async {
    final ids = await _readIndex();
    if (!ids.contains(id)) return;
    await _storage.delete(key: _itemKey(id));
    await _writeIndex(ids.where((v) => v != id).toList());
    final lastUsed = await getLastUsedId();
    if (lastUsed == id) await setLastUsedId(null);
  }

  Future<Workspace?> touchLastUsed(String id) async {
    final ws = await getById(id);
    if (ws == null) return null;
    final touched = ws.copyWith(lastUsedAt: DateTime.now());
    await _storage.write(
      key: _itemKey(touched.id),
      value: jsonEncode(touched.toJson()),
    );
    await setLastUsedId(touched.id);
    return touched;
  }

  // ── Validation helpers ─────────────────────────────────────────────────

  static const int _maxNameChars = 64;
  static const int _maxNotesChars = 4096;
  static const int _maxPathChars = 512;
  static const int _maxRootPaths = 8;

  static void _validateName(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw const WorkspaceValidationError(
        WorkspaceValidationCode.emptyName,
        'Workspace name is required.',
      );
    }
    if (trimmed.length > _maxNameChars) {
      throw WorkspaceValidationError(
        WorkspaceValidationCode.nameTooLong,
        'Workspace name must be at most $_maxNameChars characters.',
      );
    }
  }

  static void _validateNotes(String notes) {
    if (notes.length > _maxNotesChars) {
      throw WorkspaceValidationError(
        WorkspaceValidationCode.invalidPath,
        'Notes must be at most $_maxNotesChars characters.',
      );
    }
  }

  static void _validatePath(String path, {required bool allowEmpty}) {
    final trimmed = path.trim();
    if (trimmed.isEmpty) {
      if (allowEmpty) return;
      throw const WorkspaceValidationError(
        WorkspaceValidationCode.invalidPath,
        'Path cannot be empty.',
      );
    }
    if (trimmed.length > _maxPathChars) {
      throw WorkspaceValidationError(
        WorkspaceValidationCode.invalidPath,
        'Path must be at most $_maxPathChars characters.',
      );
    }
    if (trimmed.contains('\x00')) {
      throw const WorkspaceValidationError(
        WorkspaceValidationCode.invalidPath,
        'Path contains an invalid character.',
      );
    }
    if (_isInsideSystemDir(trimmed)) {
      throw WorkspaceValidationError(
        WorkspaceValidationCode.systemPathBlocked,
        'Path is inside a protected system directory: $trimmed',
      );
    }
  }

  static void _validateRootPaths(List<String> paths) {
    if (paths.length > _maxRootPaths) {
      throw WorkspaceValidationError(
        WorkspaceValidationCode.tooManyRoots,
        'A workspace can declare at most $_maxRootPaths root paths.',
      );
    }
    final seen = <String>{};
    for (final raw in paths) {
      _validatePath(raw, allowEmpty: false);
      if (!seen.add(raw.trim())) {
        throw WorkspaceValidationError(
          WorkspaceValidationCode.duplicateRoot,
          'Duplicate root path: ${raw.trim()}',
        );
      }
    }
  }

  /// Mirror of `DesktopToolExecutor._systemDirPrefixes`.  Kept in lockstep
  /// manually because that class is in `lib/core/services` (a layer below
  /// `lib/features`) and we do not want a downward dependency just to
  /// reuse a constant.  When the executor's blacklist is updated, this
  /// list must move with it (chat_agent constraint #12).
  static bool _isInsideSystemDir(String path) {
    if (Platform.isMacOS) {
      const prefixes = [
        '/System',
        '/usr',
        '/sbin',
        '/bin',
        '/etc',
        '/var',
        '/private',
        '/Library',
      ];
      return prefixes.any(path.startsWith);
    }
    if (Platform.isWindows) {
      const prefixes = [
        r'C:\Windows',
        r'C:\Program Files',
        r'C:\Program Files (x86)',
        r'C:\ProgramData',
        r'C:\Boot',
        r'C:\Recovery',
      ];
      return prefixes.any(path.toLowerCase().startsWith);
    }
    const prefixes = ['/usr', '/sbin', '/bin', '/etc', '/var'];
    return prefixes.any(path.startsWith);
  }
}

/// Reasons [WorkspaceRepository] may refuse a CRUD call.
enum WorkspaceValidationCode {
  emptyName,
  nameTooLong,
  duplicateName,
  invalidPath,
  systemPathBlocked,
  tooManyRoots,
  duplicateRoot,
  notFound,
}

@immutable
class WorkspaceValidationError implements Exception {
  const WorkspaceValidationError(this.code, this.message);
  final WorkspaceValidationCode code;
  final String message;
  @override
  String toString() => 'WorkspaceValidationError($code): $message';
}
