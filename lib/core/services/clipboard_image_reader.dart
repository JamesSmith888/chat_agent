import 'dart:io' show Directory, File, Platform;
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:pasteboard/pasteboard.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

import '../../features/chat/domain/attachment.dart';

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

  /// Maximum allowed pasted image size (20 MB), aligned with the file-picker
  /// limit in `_AttachmentPickerSheet._maxFileSizeBytes`.
  static const int maxImageSizeBytes = 20 * 1024 * 1024;

  /// Whether the current platform supports clipboard image reading.
  static bool get isSupported =>
      !kIsWeb &&
      (Platform.isMacOS || Platform.isWindows || Platform.isLinux);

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
