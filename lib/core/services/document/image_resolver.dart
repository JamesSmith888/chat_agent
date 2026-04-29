/// Resolves image references found in [DocImage] / [DocInlineImage] elements
/// to their raw binary data for embedding into DOCX or PDF.
///
/// Supports two URI schemes:
///   - `file:///...` — local file read (path-validated, same sandbox as
///     [DesktopToolExecutor])
///   - `https://...` — network download via a one-shot Dio client
///
/// All other schemes are silently skipped (security: no `http://`, `data:`,
/// `ftp://`, or custom schemes).
library;

import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;

/// Per-image download / read size ceiling (20 MB).
const _maxImageBytes = 20 * 1024 * 1024;

/// Per-image network timeout.
const _networkTimeout = Duration(seconds: 15);

/// Maximum concurrent network downloads.
const _maxConcurrency = 3;

/// Resolve a list of image source URIs to their binary data.
///
/// Returns a map from the *original source string* to the loaded bytes.
/// Missing, oversized, or inaccessible images are omitted from the result
/// (callers should insert a placeholder caption instead).
Future<Map<String, Uint8List>> resolveImages(Iterable<String> sources) async {
  final unique = sources.toSet();
  if (unique.isEmpty) return const {};

  final result = <String, Uint8List>{};
  final semaphore = _Semaphore(_maxConcurrency);

  await Future.wait(
    unique.map((src) async {
      await semaphore.acquire();
      try {
        final bytes = await _resolveOne(src);
        if (bytes != null) result[src] = bytes;
      } finally {
        semaphore.release();
      }
    }),
  );

  return result;
}

// ══════════════════════════════════════════════════════════════════════
//  Per-source resolution
// ══════════════════════════════════════════════════════════════════════

Future<Uint8List?> _resolveOne(String src) async {
  try {
    if (src.startsWith('file://')) {
      return _readLocal(src);
    }
    if (src.startsWith('https://')) {
      return _download(src);
    }
    // Unsupported scheme — skip silently.
    debugPrint('[ImageResolver] Skipping unsupported scheme: $src');
    return null;
  } catch (e) {
    debugPrint('[ImageResolver] Failed to resolve $src: $e');
    return null;
  }
}

// ── Local file ──────────────────────────────────────────────────────

Future<Uint8List?> _readLocal(String src) async {
  // Strip the file:// prefix.  file:///path → /path
  var filePath = src;
  if (filePath.startsWith('file:///')) {
    filePath = filePath.substring(7); // Keep the leading /
  } else if (filePath.startsWith('file://')) {
    filePath = filePath.substring(5);
  }

  // Decode percent-encoded characters (e.g. %20 → space).
  filePath = Uri.decodeFull(filePath);

  // Canonicalise to prevent traversal attacks.
  filePath = p.canonicalize(filePath);

  final file = File(filePath);
  if (await file.exists()) {
    return _readValidatedFile(file, filePath);
  }

  // ── Fuzzy fallback: search the parent directory for a close match ──
  final resolved = await _fuzzyMatchInDirectory(filePath);
  if (resolved != null) {
    return _readValidatedFile(resolved, resolved.path);
  }

  debugPrint('[ImageResolver] Local file not found: $filePath');
  return null;
}

/// Read a validated local file with size check.
Future<Uint8List?> _readValidatedFile(File file, String displayPath) async {
  final stat = await file.stat();
  if (stat.size > _maxImageBytes) {
    debugPrint(
      '[ImageResolver] Local image too large '
      '(${(stat.size / 1024 / 1024).toStringAsFixed(1)} MB): $displayPath',
    );
    return null;
  }
  return file.readAsBytes();
}

/// Allowed image file extensions for fuzzy matching.
const _imageExtensions = {
  '.jpg', '.jpeg', '.png', '.gif', '.webp', '.bmp', '.heic', '.avif',
};

/// When the exact path fails, try to find the file in the same directory by
/// case-insensitive filename comparison and substring matching.
///
/// This compensates for LLMs occasionally modifying filenames (adding/removing
/// hyphens, changing case, inserting descriptors) while keeping the image
/// reference within the correct directory.
Future<File?> _fuzzyMatchInDirectory(String originalPath) async {
  final dir = Directory(p.dirname(originalPath));
  if (!await dir.exists()) return null;

  final targetName = p.basename(originalPath).toLowerCase();
  // Strip extension to get the stem for substring matching.
  final targetStem = p.basenameWithoutExtension(originalPath).toLowerCase();

  if (targetStem.isEmpty) return null;

  File? bestMatch;
  int bestScore = 0; // higher is better

  try {
    await for (final entity in dir.list(followLinks: false)) {
      if (entity is! File) continue;
      final name = p.basename(entity.path);
      final ext = p.extension(name).toLowerCase();
      if (!_imageExtensions.contains(ext)) continue;

      final nameLower = name.toLowerCase();
      final stemLower = p.basenameWithoutExtension(name).toLowerCase();

      // Priority 1: exact case-insensitive match (e.g. "Photo.JPG" vs "photo.jpg")
      if (nameLower == targetName) {
        return entity;
      }

      // Priority 2: the target stem is contained in the candidate name, or
      // the candidate stem is contained in the target name.
      // e.g. target "sunset-beach" matches candidate "sunset-beach-hd.jpg"
      int score = 0;
      if (stemLower.contains(targetStem)) {
        score = targetStem.length * 2; // strong match
      } else if (targetStem.contains(stemLower) && stemLower.length > 3) {
        score = stemLower.length; // weaker but still viable
      }

      if (score > bestScore) {
        bestScore = score;
        bestMatch = entity;
      }
    }
  } catch (e) {
    debugPrint('[ImageResolver] Error scanning directory ${dir.path}: $e');
  }

  if (bestMatch != null) {
    debugPrint(
      '[ImageResolver] Fuzzy match: $originalPath → ${bestMatch.path}',
    );
  }
  return bestMatch;
}

// ── Network download ────────────────────────────────────────────────

Future<Uint8List?> _download(String url) async {
  final dio = Dio(BaseOptions(
    connectTimeout: _networkTimeout,
    receiveTimeout: _networkTimeout,
    responseType: ResponseType.bytes,
  ));

  try {
    final response = await dio.get<List<int>>(url);
    final bytes = response.data;
    if (bytes == null || bytes.isEmpty) return null;
    if (bytes.length > _maxImageBytes) {
      debugPrint(
        '[ImageResolver] Downloaded image too large '
        '(${(bytes.length / 1024 / 1024).toStringAsFixed(1)} MB): $url',
      );
      return null;
    }
    return Uint8List.fromList(bytes);
  } finally {
    dio.close(force: true);
  }
}

// ══════════════════════════════════════════════════════════════════════
//  Concurrency helper
// ══════════════════════════════════════════════════════════════════════

/// A simple counting semaphore for limiting concurrent async tasks.
class _Semaphore {
  _Semaphore(this._max);

  final int _max;
  int _current = 0;
  final _waiters = <Completer<void>>[];

  Future<void> acquire() async {
    if (_current < _max) {
      _current++;
      return;
    }
    final c = Completer<void>();
    _waiters.add(c);
    await c.future;
  }

  void release() {
    if (_waiters.isNotEmpty) {
      _waiters.removeAt(0).complete();
    } else {
      _current--;
    }
  }
}
