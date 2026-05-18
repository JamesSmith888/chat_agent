import 'dart:io' show Directory, File, Platform;
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:mime/mime.dart';
import 'package:pasteboard/pasteboard.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

import '../../features/chat/domain/attachment.dart';

class ClipboardAttachmentReadResult {
  const ClipboardAttachmentReadResult({
    this.attachments = const [],
    this.shouldFallbackToTextPaste = false,
    this.sawClipboardFiles = false,
    this.unsupportedFileCount = 0,
    this.oversizedFileCount = 0,
  });

  final List<ChatAttachment> attachments;
  final bool shouldFallbackToTextPaste;
  final bool sawClipboardFiles;
  final int unsupportedFileCount;
  final int oversizedFileCount;

  bool get handled =>
      attachments.isNotEmpty ||
      sawClipboardFiles ||
      shouldFallbackToTextPaste ||
      unsupportedFileCount > 0 ||
      oversizedFileCount > 0;
}

/// Reads pasteable chat attachments from the system clipboard on desktop.
///
/// Ordering is intentional: file/document references win over image preview
/// bytes, then substantial text falls back to the native text paste, and only
/// then do raw image bytes become an image attachment. Word and Finder often
/// expose a PNG preview alongside the actual document; reading image first
/// turns pasted Word files into `clipboard_*.png` attachments.
class ClipboardAttachmentReader {
  ClipboardAttachmentReader._();

  static bool get isSupported => ClipboardImageReader.isSupported;

  static Future<ClipboardAttachmentReadResult> readFromClipboard({
    bool allowImages = true,
  }) async {
    if (!isSupported) return const ClipboardAttachmentReadResult();

    final fileResult = await _readFileAttachments(allowImages: allowImages);
    if (fileResult.sawClipboardFiles) return fileResult;

    final hasText = await _clipboardHasText();
    if (hasText) {
      return const ClipboardAttachmentReadResult(
        shouldFallbackToTextPaste: true,
      );
    }

    if (allowImages) {
      final image = await ClipboardImageReader.readImageFromClipboard();
      if (image != null) {
        return ClipboardAttachmentReadResult(attachments: [image]);
      }
    }

    return const ClipboardAttachmentReadResult();
  }

  static Future<ClipboardAttachmentReadResult> _readFileAttachments({
    required bool allowImages,
  }) async {
    List<String> paths;
    try {
      paths = await Pasteboard.files();
    } catch (_) {
      return const ClipboardAttachmentReadResult();
    }
    if (paths.isEmpty) return const ClipboardAttachmentReadResult();

    final attachments = <ChatAttachment>[];
    var unsupported = 0;
    var oversized = 0;

    for (final rawPath in paths) {
      final path = rawPath.trim();
      if (path.isEmpty) continue;
      final name = p.basename(path);
      final isDocument = ChatAttachmentSupport.isSupportedDocumentName(name);
      final isImage =
          allowImages && ChatAttachmentSupport.isSupportedImageName(name);
      if (!isDocument && !isImage) {
        unsupported += 1;
        continue;
      }

      final attachment = await _attachmentFromFile(
        path,
        type: isDocument ? AttachmentType.document : AttachmentType.image,
      );
      if (attachment == null) {
        oversized += 1;
        continue;
      }
      attachments.add(attachment);
    }

    return ClipboardAttachmentReadResult(
      attachments: attachments,
      sawClipboardFiles: true,
      unsupportedFileCount: unsupported,
      oversizedFileCount: oversized,
    );
  }

  static Future<bool> _clipboardHasText() async {
    try {
      final text = await Pasteboard.text;
      return text != null && text.trim().isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  static Future<ChatAttachment?> _attachmentFromFile(
    String path, {
    required AttachmentType type,
  }) async {
    try {
      final file = File(path);
      if (!await file.exists()) return null;
      final stat = await file.stat();
      if (stat.size <= 0 ||
          stat.size > ChatAttachmentLimits.maxDirectUploadBytes) {
        return null;
      }
      final bytes = await file.readAsBytes();
      if (bytes.length > ChatAttachmentLimits.maxDirectUploadBytes) return null;
      final name = p.basename(path);
      final mimeType =
          lookupMimeType(path, headerBytes: bytes.take(16).toList()) ??
          _fallbackMimeForName(name, type);
      final now = DateTime.now();
      return ChatAttachment(
        id: '${now.microsecondsSinceEpoch}_${attachmentsIdSuffix(path)}',
        type: type,
        filePath: path,
        mimeType: mimeType,
        fileSize: bytes.length,
        fileName: name,
        bytes: bytes,
      );
    } catch (_) {
      return null;
    }
  }

  static int attachmentsIdSuffix(String path) => path.hashCode & 0x7fffffff;

  static String _fallbackMimeForName(String name, AttachmentType type) {
    final ext = ChatAttachmentSupport.extensionOf(name);
    if (type == AttachmentType.image) {
      return switch (ext) {
        'jpg' || 'jpeg' => 'image/jpeg',
        'gif' => 'image/gif',
        'webp' => 'image/webp',
        'bmp' => 'image/bmp',
        'heic' || 'heif' => 'image/heic',
        _ => 'image/png',
      };
    }
    return switch (ext) {
      'docx' =>
        'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
      'xlsx' =>
        'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
      'xls' => 'application/vnd.ms-excel',
      'md' => 'text/markdown',
      'csv' => 'text/csv',
      'txt' => 'text/plain',
      _ => 'application/octet-stream',
    };
  }
}

/// Reads image data from the system clipboard on desktop platforms.
///
/// Uses the [pasteboard] package which provides low-level access to the
/// native clipboard (NSPasteboard on macOS, Win32 clipboard on Windows,
/// X11/Wayland on Linux).
///
/// Supported platforms: macOS, Windows, Linux.
/// Returns `null` on unsupported platforms (mobile, web) or when no image
/// is available.
class ClipboardImageReader {
  ClipboardImageReader._();

  /// Maximum allowed pasted image size, aligned with the API attachment cap.
  static const int maxImageSizeBytes =
      ChatAttachmentLimits.maxDirectUploadBytes;

  /// Whether the current platform supports clipboard image reading.
  static bool get isSupported =>
      !kIsWeb && (Platform.isMacOS || Platform.isWindows || Platform.isLinux);

  /// Attempts to read an image from the system clipboard.
  ///
  /// Returns a [ChatAttachment] with [AttachmentType.image] if an image is
  /// found and within [maxImageSizeBytes], or `null` otherwise.
  ///
  /// Never throws — all platform errors are caught and return `null`.
  static Future<ChatAttachment?> readImageFromClipboard() async {
    if (!isSupported) return null;

    try {
      final imageBytes = await Pasteboard.image;
      if (imageBytes == null || imageBytes.isEmpty) return null;
      if (imageBytes.length > maxImageSizeBytes) return null;

      final mimeType = _detectMimeType(imageBytes) ?? 'image/png';
      final ext = _extensionForMime(mimeType);
      final now = DateTime.now();
      final fileName = 'clipboard_${now.millisecondsSinceEpoch}.$ext';

      // Persist to a cache directory so the filePath survives serialization
      // (bytes are intentionally not persisted with attachment metadata).
      // If writing fails, filePath stays empty — in-memory bytes still allow
      // the current session to render the thumbnail; only post-reload display
      // degrades to a placeholder.
      String filePath = '';
      try {
        final cacheDir = await getApplicationCacheDirectory();
        final imageDir = Directory(p.join(cacheDir.path, 'clipboard_images'));
        if (!imageDir.existsSync()) {
          imageDir.createSync(recursive: true);
        }
        final file = File(p.join(imageDir.path, fileName));
        await file.writeAsBytes(imageBytes, flush: true);
        filePath = file.path;
      } catch (_) {
        // Non-fatal: thumbnail rendering falls back to in-memory bytes.
      }

      return ChatAttachment(
        id: now.microsecondsSinceEpoch.toString(),
        type: AttachmentType.image,
        filePath: filePath,
        mimeType: mimeType,
        fileSize: imageBytes.length,
        fileName: fileName,
        bytes: imageBytes,
      );
    } catch (_) {
      return null;
    }
  }

  // ---------------------------------------------------------------------------
  // Magic-byte MIME detection
  // ---------------------------------------------------------------------------

  /// Detects the image MIME type from the magic bytes (file signature) at the
  /// start of [bytes]. Returns `null` if the signature is unrecognized.
  static String? _detectMimeType(Uint8List bytes) {
    if (bytes.length < 4) return null;

    // PNG: 89 50 4E 47
    if (bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4E &&
        bytes[3] == 0x47) {
      return 'image/png';
    }
    // JPEG: FF D8 FF
    if (bytes[0] == 0xFF && bytes[1] == 0xD8 && bytes[2] == 0xFF) {
      return 'image/jpeg';
    }
    // GIF: 47 49 46 38
    if (bytes[0] == 0x47 && bytes[1] == 0x49 && bytes[2] == 0x46) {
      return 'image/gif';
    }
    // WebP: RIFF....WEBP
    if (bytes.length >= 12 &&
        bytes[0] == 0x52 &&
        bytes[1] == 0x49 &&
        bytes[2] == 0x46 &&
        bytes[3] == 0x46 &&
        bytes[8] == 0x57 &&
        bytes[9] == 0x45 &&
        bytes[10] == 0x42 &&
        bytes[11] == 0x50) {
      return 'image/webp';
    }
    // BMP: 42 4D
    if (bytes[0] == 0x42 && bytes[1] == 0x4D) {
      return 'image/bmp';
    }

    return null;
  }

  /// Returns the file extension for a given image MIME type.
  static String _extensionForMime(String mimeType) {
    return switch (mimeType) {
      'image/png' => 'png',
      'image/jpeg' => 'jpeg',
      'image/gif' => 'gif',
      'image/webp' => 'webp',
      'image/bmp' => 'bmp',
      _ => 'png',
    };
  }
}
