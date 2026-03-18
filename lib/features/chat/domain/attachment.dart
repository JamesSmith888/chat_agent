import 'dart:typed_data';

enum AttachmentType { image, document, audio, video }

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
