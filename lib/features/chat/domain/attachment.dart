import 'dart:typed_data';

enum AttachmentType { image, document, audio, video }

abstract final class ChatAttachmentLimits {
  /// Python accepts at most 10,485,760 base64 characters per attachment.
  /// 7 MiB raw bytes leaves room for base64 expansion and JSON framing.
  static const int maxDirectUploadBytes = 7 * 1024 * 1024;

  static const int maxAttachmentCount = 10;
}

abstract final class ChatAttachmentSupport {
  static const Set<String> documentExtensions = {
    'docx',
    'txt',
    'md',
    'csv',
    'xlsx',
    'xls',
  };

  static const Set<String> imageExtensions = {
    'png',
    'jpg',
    'jpeg',
    'gif',
    'webp',
    'bmp',
    'heic',
    'heif',
  };

  static bool isSupportedDocumentName(String name) {
    final ext = extensionOf(name);
    return ext != null && documentExtensions.contains(ext);
  }

  static bool isSupportedImageName(String name) {
    final ext = extensionOf(name);
    return ext != null && imageExtensions.contains(ext);
  }

  static String? extensionOf(String name) {
    final dot = name.lastIndexOf('.');
    if (dot < 0 || dot == name.length - 1) return null;
    return name.substring(dot + 1).toLowerCase();
  }
}

/// A file attachment associated with a user chat message.
///
/// At pick time [bytes] are populated for transport via base64.
/// When persisted to local storage, only metadata is saved — [bytes] is null
/// when a message is loaded from history.
class ChatAttachment {
  const ChatAttachment({
    required this.id,
    required this.type,
    required this.filePath,
    required this.mimeType,
    required this.fileSize,
    this.fileName,
    this.bytes,
  });

  /// Stable local identifier (microsecondsSinceEpoch string at pick time).
  final String id;
  final AttachmentType type;

  /// Platform-local file path, used for thumbnail display.
  final String filePath;

  /// MIME type, e.g. `"image/jpeg"`, `"application/pdf"`.
  final String mimeType;

  /// File size in bytes.
  final int fileSize;

  /// Original filename (may be null for camera captures).
  final String? fileName;

  /// Raw bytes — populated at pick time, null when loaded from persisted history.
  final Uint8List? bytes;

  ChatAttachment copyWith({Uint8List? bytes}) {
    return ChatAttachment(
      id: id,
      type: type,
      filePath: filePath,
      mimeType: mimeType,
      fileSize: fileSize,
      fileName: fileName,
      bytes: bytes ?? this.bytes,
    );
  }
}
