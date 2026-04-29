/// Top-level coordinator for exporting draft content to DOCX or PDF.
///
/// This is the entry point called by [DesktopToolExecutor] when the Python
/// agent invokes `desktop__export_document`.  It orchestrates the full
/// pipeline:
///
///   1. Parse Markdown content → [DocElement] IR
///   2. Extract image references from the IR
///   3. Resolve images (local file read + network download)
///   4. Call [generateDocx] or [generatePdf] to produce the binary
///   5. Write to disk and return metadata
///
/// The result map follows the same `{ok, data, error}` contract as all
/// [DesktopToolExecutor] commands.
library;

import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;

import 'doc_elements.dart';
import 'docx_generator.dart' as docx;
import 'image_resolver.dart' as resolver;
import 'markdown_parser.dart' as parser;
import 'pdf_generator.dart' as pdf;

/// Maximum Markdown content length (same as Python's `_DRAFT_MAX_TOTAL_CHARS`).
const _maxContentChars = 500000;

/// Execute the export pipeline.
///
/// Expected [args] keys:
///   - `content` (String, required): Markdown text to convert.
///   - `format` (String): `"docx"` (default) or `"pdf"`.
///   - `filename` (String): Output file name without extension (default `"document"`).
///   - `output_dir` (String): Directory to write to (default `~/Documents`).
Future<Map<String, dynamic>> exportDocument(
  Map<String, dynamic> args,
) async {
  final content = args['content'] as String? ?? '';
  final format = (args['format'] as String? ?? 'docx').toLowerCase();
  var filename = args['filename'] as String? ?? 'document';
  final outputDir = args['output_dir'] as String?;

  // ── Validation ──────────────────────────────────────────────────
  if (content.isEmpty) {
    return _error('No content provided for export');
  }
  if (content.length > _maxContentChars) {
    return _error(
      'Content too large (${content.length} chars, max $_maxContentChars)',
    );
  }
  if (format != 'docx' && format != 'pdf') {
    return _error('Unsupported format: $format (use "docx" or "pdf")');
  }

  // Sanitise filename — strip unsafe characters, limit length.
  filename = filename
      .replaceAll(RegExp(r'[^\w\s\-\u4e00-\u9fff]'), '') // keep CJK + alphanum
      .trim();
  if (filename.isEmpty) filename = 'document';
  if (filename.length > 100) filename = filename.substring(0, 100);

  try {
    // ── 1. Parse Markdown ───────────────────────────────────────
    debugPrint('[DocumentExporter] Parsing ${content.length} chars of Markdown');
    final elements = parser.parseMarkdown(content);

    // ── 2. Collect image sources ────────────────────────────────
    final imageSources = _collectImageSources(elements);
    debugPrint(
      '[DocumentExporter] Found ${imageSources.length} image reference(s)',
    );

    // ── 3. Resolve images ───────────────────────────────────────
    final images = await resolver.resolveImages(imageSources);
    debugPrint(
      '[DocumentExporter] Resolved ${images.length}/${imageSources.length} '
      'images (${_totalBytes(images)} bytes total)',
    );

    // ── 3a. Fail-fast when any image reference could not be resolved ───
    //
    // Production observation 2026-04-27: when one or more images failed
    // to download (typically because the OSS pre-signed URL had its
    // ``%2B`` / ``%3D`` re-encoded by Dio's Uri parser), the exporter
    // silently produced a Word document missing those images.  The LLM
    // then summarised the export as a success and the user only noticed
    // the missing images afterwards.
    //
    // The right behaviour is to surface a structured error so the Python
    // export tool can ``ModelRetry`` the agent with explicit guidance to
    // KEEP the markdown image references intact.  Phase 1 of this commit
    // already addresses the root cause (file:// scheme bypasses the
    // re-encode bug); this branch is the defence-in-depth layer for any
    // residual http(s) image that still slips through.
    if (imageSources.isNotEmpty && images.length < imageSources.length) {
      final resolved = images.keys.toSet();
      final failed = imageSources
          .where((src) => !resolved.contains(src))
          .toList(growable: false);
      debugPrint(
        '[DocumentExporter] image_fetch_failed: '
        '${failed.length}/${imageSources.length} unresolved',
      );
      return {
        'ok': false,
        'error': 'image_fetch_failed',
        'data': {
          'failed_urls': failed,
          'resolved_count': images.length,
          'total_count': imageSources.length,
          'message':
              'Could not download ${failed.length} of '
              '${imageSources.length} images referenced by the markdown. '
              'Keep the markdown image references intact and retry the '
              'export step; do NOT remove the image lines.',
        },
      };
    }

    // ── 4. Generate binary ──────────────────────────────────────
    Uint8List fileBytes;
    String? warning;
    final ext = format == 'pdf' ? '.pdf' : '.docx';

    if (format == 'pdf') {
      final (pdfBytes, pdfWarning) = await pdf.generatePdf(elements, images);
      fileBytes = pdfBytes;
      warning = pdfWarning;
    } else {
      fileBytes = docx.generateDocx(elements, images);
    }

    // ── 5. Write to disk ────────────────────────────────────────
    final dir = _resolveOutputDir(outputDir);
    final outputPath = p.join(dir, '$filename$ext');

    // Ensure the directory exists.
    final dirObj = Directory(dir);
    if (!dirObj.existsSync()) {
      dirObj.createSync(recursive: true);
    }

    // Avoid overwriting: append (1), (2) etc. if file exists.
    var finalPath = outputPath;
    var counter = 1;
    while (File(finalPath).existsSync()) {
      finalPath = p.join(dir, '$filename ($counter)$ext');
      counter++;
    }

    await File(finalPath).writeAsBytes(fileBytes, flush: true);

    final sizeMb = (fileBytes.length / 1024 / 1024).toStringAsFixed(2);

    debugPrint(
      '[DocumentExporter] Exported $format: $finalPath ($sizeMb MB)',
    );

    final result = StringBuffer()
      ..writeln('✅ Document exported successfully')
      ..writeln('Format: ${format.toUpperCase()}')
      ..writeln('Path: $finalPath')
      ..writeln('Size: $sizeMb MB')
      ..writeln('Images embedded: ${images.length}/${imageSources.length}');
    if (warning != null) {
      result.writeln('⚠️ Warning: $warning');
    }

    return _success(result.toString());
  } catch (e, st) {
    debugPrint('[DocumentExporter] Export failed: $e\n$st');
    return _error('Export failed: $e');
  }
}

// ══════════════════════════════════════════════════════════════════════
//  Helpers
// ══════════════════════════════════════════════════════════════════════

/// Recursively collect all image source URIs from the element tree.
Set<String> _collectImageSources(List<DocElement> elements) {
  final sources = <String>{};
  for (final el in elements) {
    _collectFromElement(el, sources);
  }
  return sources;
}

void _collectFromElement(DocElement el, Set<String> sources) {
  switch (el) {
    case DocImage():
      if (el.src.isNotEmpty) sources.add(el.src);
    case DocParagraph():
      for (final inline in el.children) {
        _collectFromInline(inline, sources);
      }
    case DocHeading():
      for (final inline in el.children) {
        _collectFromInline(inline, sources);
      }
    case DocBlockQuote():
      for (final child in el.children) {
        _collectFromElement(child, sources);
      }
    case DocOrderedList():
      for (final item in el.items) {
        for (final child in item.children) {
          _collectFromElement(child, sources);
        }
      }
    case DocUnorderedList():
      for (final item in el.items) {
        for (final child in item.children) {
          _collectFromElement(child, sources);
        }
      }
    case DocTable():
      // Tables don't contain images in our model.
      break;
    case DocCodeBlock():
    case DocHorizontalRule():
      break;
  }
}

void _collectFromInline(DocInline inline, Set<String> sources) {
  switch (inline) {
    case DocInlineImage():
      if (inline.src.isNotEmpty) sources.add(inline.src);
    case DocBold():
      for (final c in inline.children) {
        _collectFromInline(c, sources);
      }
    case DocItalic():
      for (final c in inline.children) {
        _collectFromInline(c, sources);
      }
    case DocLink():
      for (final c in inline.children) {
        _collectFromInline(c, sources);
      }
    case DocText():
    case DocCode():
    case DocLineBreak():
      break;
  }
}

/// Resolve the output directory — default to `~/Documents`.
String _resolveOutputDir(String? explicit) {
  if (explicit != null && explicit.isNotEmpty) {
    var dir = explicit;
    if (dir.startsWith('~/') || dir == '~') {
      final home = Platform.environment['HOME'] ??
          Platform.environment['USERPROFILE'] ??
          '';
      dir = dir.replaceFirst('~', home);
    }
    return p.canonicalize(dir);
  }

  // Default: ~/Documents
  final home = Platform.environment['HOME'] ??
      Platform.environment['USERPROFILE'] ??
      '';
  if (home.isEmpty) return Directory.current.path;
  return p.join(home, 'Documents');
}

int _totalBytes(Map<String, Uint8List> images) {
  var total = 0;
  for (final v in images.values) {
    total += v.length;
  }
  return total;
}

Map<String, dynamic> _error(String message) =>
    {'ok': false, 'data': null, 'error': message};

Map<String, dynamic> _success([dynamic data]) =>
    {'ok': true, 'data': data, 'error': null};
