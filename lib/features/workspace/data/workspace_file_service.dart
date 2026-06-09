import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../../../core/services/desktop_tool_executor.dart';
import '../domain/workspace.dart';

/// A single immediate child of a directory shown in the workspace file
/// browser.
class WorkspaceFileEntry {
  const WorkspaceFileEntry({
    required this.name,
    required this.path,
    required this.isDirectory,
    this.sizeBytes,
    this.modified,
  });

  final String name;
  final String path;
  final bool isDirectory;

  /// File size in bytes (`null` for directories).
  final int? sizeBytes;

  /// Last-modified timestamp (`null` when unavailable).
  final DateTime? modified;
}

/// Raised by [WorkspaceFileService] operations.  [message] is already
/// user-facing (surfaced via the notification system by the caller).
class WorkspaceFileException implements Exception {
  const WorkspaceFileException(this.message);

  final String message;

  @override
  String toString() => 'WorkspaceFileException: $message';
}

/// Abstraction over the file operations a workspace browser needs.
///
/// Two concrete implementations exist:
///   * [DesktopWorkspaceFileService] — delegates to [DesktopToolExecutor],
///     reusing its sandbox / symlink validation.  Used on macOS / Windows /
///     Linux (and remote PC workers).
///   * [AndroidWorkspaceFileService] — operates against the app-private
///     workspace directory using `dart:io` directly, since
///     [DesktopToolExecutor] is desktop-only.
///
/// All operations are non-recursive where applicable to support lazy
/// loading of the file tree.
abstract class WorkspaceFileService {
  /// Whether this platform can browse files at all.
  bool get supportsBrowsing;

  /// Whether [openWithDefaultApp] is meaningful on this platform.
  bool get supportsOpenWithDefaultApp;

  /// List the immediate children of [dir] (non-recursive).
  Future<List<WorkspaceFileEntry>> list(String dir);

  /// Create a child directory named [name] under [parentDir].
  Future<void> createDirectory(String parentDir, String name);

  /// Delete [path] (a file, or a directory — recursively when [recursive]).
  Future<void> delete(String path, {bool recursive = false});

  /// Rename the entry at [path] to [newName] within the same directory.
  Future<void> rename(String path, String newName);

  /// Move/copy each of [sourcePaths] into [destDir].  Returns the number of
  /// entries successfully imported.
  Future<int> importFiles(String destDir, List<String> sourcePaths);

  /// Read the contents of a UTF-8 text file inside the workspace sandbox.
  ///
  /// Implementations must validate [path] against the workspace boundary
  /// (Android: stays inside the app-private root; Desktop:
  /// [DesktopToolExecutor]'s allow-listed paths) and refuse traversal.
  /// [maxBytes] caps the returned string so an accidental binary read does
  /// not blow up the agent's prompt budget.  Binary content (decode error)
  /// must surface as a [WorkspaceFileException] — callers fall back to
  /// listing metadata instead.
  Future<String> readFile(String path, {int maxBytes = 200000});

  /// Write [content] (UTF-8) to [path] inside the workspace sandbox,
  /// replacing any existing file.  When [createParents] is true (the
  /// default) any missing intermediate directories are created.  Same
  /// validation rules as [readFile].
  Future<void> writeFile(
    String path,
    String content, {
    bool createParents = true,
  });

  /// Stat [path] inside the workspace sandbox.  Returns ``null`` when the
  /// path does not exist (NOT an error — distinguishes "missing" from
  /// "validation failed").
  Future<WorkspaceFileEntry?> info(String path);

  /// Open [path] with the OS default application (desktop only).
  Future<void> openWithDefaultApp(String path);
}

/// Desktop implementation backed by [DesktopToolExecutor].
class DesktopWorkspaceFileService implements WorkspaceFileService {
  const DesktopWorkspaceFileService();

  @override
  bool get supportsBrowsing => DesktopToolExecutor.isSupported;

  @override
  bool get supportsOpenWithDefaultApp => true;

  String _errorOf(Map<String, dynamic> result) =>
      (result['error'] as String?) ?? 'Unknown error';

  @override
  Future<List<WorkspaceFileEntry>> list(String dir) async {
    final result = await DesktopToolExecutor.listEntriesStructured(
      <String, dynamic>{'path': dir},
    );
    if (result['ok'] != true) {
      throw WorkspaceFileException(_errorOf(result));
    }
    final raw = result['data'];
    if (raw is! List) return const <WorkspaceFileEntry>[];
    return raw
        .whereType<Map>()
        .map((e) {
          final size = e['size'];
          final modified = e['modified'];
          return WorkspaceFileEntry(
            name: e['name'] as String? ?? '',
            path: e['path'] as String? ?? '',
            isDirectory: e['is_dir'] as bool? ?? false,
            sizeBytes: size is int ? size : null,
            modified: modified is String ? DateTime.tryParse(modified) : null,
          );
        })
        .toList(growable: false);
  }

  @override
  Future<void> createDirectory(String parentDir, String name) async {
    final result = await DesktopToolExecutor.createDirectory(
      <String, dynamic>{'path': p.join(parentDir, name), 'recursive': true},
    );
    if (result['ok'] != true) {
      throw WorkspaceFileException(_errorOf(result));
    }
  }

  @override
  Future<void> delete(String path, {bool recursive = false}) async {
    final result = await DesktopToolExecutor.deleteFile(
      <String, dynamic>{'path': path, 'recursive': recursive},
    );
    if (result['ok'] != true) {
      throw WorkspaceFileException(_errorOf(result));
    }
  }

  @override
  Future<void> rename(String path, String newName) async {
    final dest = p.join(p.dirname(path), newName);
    final result = await DesktopToolExecutor.moveFile(
      <String, dynamic>{'source': path, 'destination': dest},
    );
    if (result['ok'] != true) {
      throw WorkspaceFileException(_errorOf(result));
    }
  }

  @override
  Future<int> importFiles(String destDir, List<String> sourcePaths) async {
    var imported = 0;
    final failures = <String>[];
    for (final src in sourcePaths) {
      final dest = p.join(destDir, p.basename(src));
      final result = await DesktopToolExecutor.moveFile(
        <String, dynamic>{'source': src, 'destination': dest},
      );
      if (result['ok'] == true) {
        imported++;
      } else {
        failures.add(p.basename(src));
      }
    }
    if (imported == 0 && failures.isNotEmpty) {
      throw WorkspaceFileException(
        'Failed to import: ${failures.join(', ')}',
      );
    }
    return imported;
  }

  @override
  Future<String> readFile(String path, {int maxBytes = 200000}) async {
    final result = await DesktopToolExecutor.readFile(
      <String, dynamic>{'path': path, 'max_bytes': maxBytes},
    );
    if (result['ok'] != true) {
      throw WorkspaceFileException(_errorOf(result));
    }
    final data = result['data'];
    if (data is String) return data;
    throw const WorkspaceFileException(
      'binary file — workspace__read_file only handles text',
    );
  }

  @override
  Future<void> writeFile(
    String path,
    String content, {
    bool createParents = true,
  }) async {
    final result = await DesktopToolExecutor.writeFile(
      <String, dynamic>{
        'path': path,
        'content': content,
        'create_parents': createParents,
      },
    );
    if (result['ok'] != true) {
      throw WorkspaceFileException(_errorOf(result));
    }
  }

  @override
  Future<WorkspaceFileEntry?> info(String path) async {
    final result = await DesktopToolExecutor.fileInfo(
      <String, dynamic>{'path': path},
    );
    if (result['ok'] != true) {
      final err = _errorOf(result);
      if (err.toLowerCase().contains('not found')) return null;
      throw WorkspaceFileException(err);
    }
    final data = result['data'];
    if (data is! Map) return null;
    return WorkspaceFileEntry(
      name: (data['name'] as String?) ?? p.basename(path),
      path: (data['path'] as String?) ?? path,
      isDirectory: data['is_dir'] as bool? ?? false,
      sizeBytes: data['size'] is int ? data['size'] as int : null,
      modified: data['modified'] is String
          ? DateTime.tryParse(data['modified'] as String)
          : null,
    );
  }

  @override
  Future<void> openWithDefaultApp(String path) async {
    final result = await DesktopToolExecutor.openWithDefaultApp(
      <String, dynamic>{'path': path},
    );
    if (result['ok'] != true) {
      throw WorkspaceFileException(_errorOf(result));
    }
  }
}

/// Android implementation operating against the app-private workspace root.
///
/// Since [DesktopToolExecutor] is desktop-only, this uses `dart:io`
/// directly.  Every path is validated to remain inside [root] to prevent
/// traversal outside the workspace sandbox.
class AndroidWorkspaceFileService implements WorkspaceFileService {
  AndroidWorkspaceFileService(String root)
      : _root = p.canonicalize(root);

  final String _root;

  @override
  bool get supportsBrowsing => true;

  @override
  bool get supportsOpenWithDefaultApp => false;

  /// Resolve [rawPath] and verify it stays within [_root].  Throws on
  /// traversal.
  String _validate(String rawPath) {
    final resolved = p.canonicalize(rawPath);
    if (resolved != _root && !p.isWithin(_root, resolved)) {
      throw const WorkspaceFileException('Path is outside the workspace');
    }
    return resolved;
  }

  @override
  Future<List<WorkspaceFileEntry>> list(String dir) async {
    final resolved = _validate(dir);
    final directory = Directory(resolved);
    if (!await directory.exists()) {
      throw const WorkspaceFileException('Directory not found');
    }
    try {
      final entries = <WorkspaceFileEntry>[];
      await for (final entity in directory.list(
        recursive: false,
        followLinks: false,
      )) {
        if (entity is Link) continue;
        FileStat stat;
        try {
          stat = await entity.stat();
        } catch (_) {
          continue;
        }
        final isDir = stat.type == FileSystemEntityType.directory;
        entries.add(
          WorkspaceFileEntry(
            name: p.basename(entity.path),
            path: entity.path,
            isDirectory: isDir,
            sizeBytes: isDir ? null : stat.size,
            modified: stat.modified,
          ),
        );
      }
      entries.sort((a, b) {
        if (a.isDirectory != b.isDirectory) return a.isDirectory ? -1 : 1;
        return a.name.toLowerCase().compareTo(b.name.toLowerCase());
      });
      return entries;
    } catch (e) {
      if (e is WorkspaceFileException) rethrow;
      throw WorkspaceFileException('Failed to list directory: $e');
    }
  }

  @override
  Future<void> createDirectory(String parentDir, String name) async {
    final target = _validate(p.join(parentDir, name));
    try {
      await Directory(target).create(recursive: true);
    } catch (e) {
      throw WorkspaceFileException('Failed to create directory: $e');
    }
  }

  @override
  Future<void> delete(String path, {bool recursive = false}) async {
    final resolved = _validate(path);
    try {
      final type = await FileSystemEntity.type(resolved);
      if (type == FileSystemEntityType.notFound) {
        throw const WorkspaceFileException('Not found');
      }
      if (type == FileSystemEntityType.directory) {
        await Directory(resolved).delete(recursive: recursive);
      } else {
        await File(resolved).delete();
      }
    } catch (e) {
      if (e is WorkspaceFileException) rethrow;
      throw WorkspaceFileException('Failed to delete: $e');
    }
  }

  @override
  Future<void> rename(String path, String newName) async {
    final resolved = _validate(path);
    final dest = _validate(p.join(p.dirname(resolved), newName));
    try {
      final type = await FileSystemEntity.type(resolved);
      if (type == FileSystemEntityType.directory) {
        await Directory(resolved).rename(dest);
      } else {
        await File(resolved).rename(dest);
      }
    } catch (e) {
      throw WorkspaceFileException('Failed to rename: $e');
    }
  }

  @override
  Future<int> importFiles(String destDir, List<String> sourcePaths) async {
    final resolvedDest = _validate(destDir);
    var imported = 0;
    final failures = <String>[];
    for (final src in sourcePaths) {
      try {
        final dest = p.join(resolvedDest, p.basename(src));
        // On Android the picked file is typically a cached copy from a
        // content provider; copy into the workspace (original retained).
        await File(src).copy(dest);
        imported++;
      } catch (_) {
        failures.add(p.basename(src));
      }
    }
    if (imported == 0 && failures.isNotEmpty) {
      throw WorkspaceFileException(
        'Failed to import: ${failures.join(', ')}',
      );
    }
    return imported;
  }

  @override
  Future<String> readFile(String path, {int maxBytes = 200000}) async {
    final resolved = _validate(path);
    final file = File(resolved);
    if (!await file.exists()) {
      throw const WorkspaceFileException('File not found');
    }
    try {
      final bytes = await file.readAsBytes();
      final truncated = bytes.length > maxBytes
          ? bytes.sublist(0, maxBytes)
          : bytes;
      try {
        return utf8.decode(truncated, allowMalformed: false);
      } on FormatException {
        throw const WorkspaceFileException(
          'binary file — workspace__read_file only handles text',
        );
      }
    } on WorkspaceFileException {
      rethrow;
    } catch (e) {
      throw WorkspaceFileException('Failed to read file: $e');
    }
  }

  @override
  Future<void> writeFile(
    String path,
    String content, {
    bool createParents = true,
  }) async {
    final resolved = _validate(path);
    if (createParents) {
      final dir = Directory(p.dirname(resolved));
      if (!await dir.exists()) {
        await dir.create(recursive: true);
      }
    }
    try {
      await File(resolved).writeAsString(content);
    } catch (e) {
      throw WorkspaceFileException('Failed to write file: $e');
    }
  }

  @override
  Future<WorkspaceFileEntry?> info(String path) async {
    final resolved = _validate(path);
    final type = await FileSystemEntity.type(resolved, followLinks: false);
    if (type == FileSystemEntityType.notFound) return null;
    final isDir = type == FileSystemEntityType.directory;
    final stat = await FileStat.stat(resolved);
    return WorkspaceFileEntry(
      name: p.basename(resolved),
      path: resolved,
      isDirectory: isDir,
      sizeBytes: isDir ? null : stat.size,
      modified: stat.modified,
    );
  }

  @override
  Future<void> openWithDefaultApp(String path) async {
    throw const WorkspaceFileException(
      'Opening files is not supported on this platform',
    );
  }
}

/// Resolves the appropriate [WorkspaceFileService] for [workspace] based on
/// its platform kind.
///
/// PC workspaces use [DesktopWorkspaceFileService]; Android workspaces use
/// [AndroidWorkspaceFileService] rooted at the first declared root path
/// (the app-private workspace directory provisioned at creation time).
final workspaceFileServiceProvider =
    Provider.family<WorkspaceFileService, Workspace>((ref, workspace) {
  if (workspace.platformKind.isAndroid) {
    final root = workspace.rootPaths.isNotEmpty
        ? workspace.rootPaths.first
        : '';
    return AndroidWorkspaceFileService(root);
  }
  return const DesktopWorkspaceFileService();
});
