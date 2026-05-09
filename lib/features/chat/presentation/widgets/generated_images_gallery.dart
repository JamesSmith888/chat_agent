import 'dart:async';
import 'dart:io';
import 'dart:math' show min;
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/notifications/app_notifier.dart';
import '../../../../core/responsive/breakpoints.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/chat_message.dart';
import 'markdown_image.dart';

/// Pre-compiled regex extracting image URLs from markdown ``![alt](url …)``
/// syntax. Matches up to the first whitespace or closing paren so optional
/// title segments such as ``![alt](url "title")`` are handled correctly.
final RegExp generatedImageMarkdownUrlRegex = RegExp(r'!\[[^\]]*\]\(([^)\s]+)');

/// Extracts markdown image URLs for generated-image side-channel de-duplication.
Set<String> extractGeneratedImageMarkdownUrls(String markdownContent) {
  return {
    for (final match in generatedImageMarkdownUrlRegex.allMatches(
      markdownContent,
    ))
      if ((match.group(1) ?? '').isNotEmpty) match.group(1)!,
  };
}

/// Horizontally scrollable gallery surfacing AI-generated images delivered
/// out-of-band via the ``generated_image`` SSE event.
class GeneratedImagesGallery extends StatefulWidget {
  const GeneratedImagesGallery({
    super.key,
    required this.images,
    required this.markdownContent,
  });

  final List<GeneratedImageItem> images;
  final String markdownContent;

  @override
  State<GeneratedImagesGallery> createState() => _GeneratedImagesGalleryState();
}

class _GeneratedImagesGalleryState extends State<GeneratedImagesGallery> {
  static const double _mobileTileExtent = 148;
  static const double _desktopTileExtent = 164;
  static const double _actionButtonSize = 24;

  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final inlineUrls = extractGeneratedImageMarkdownUrls(
      widget.markdownContent,
    );
    final pending = widget.images
        .where((i) => i.imageUrl.isNotEmpty && !inlineUrls.contains(i.imageUrl))
        .toList(growable: false);
    if (pending.isEmpty) {
      return const SizedBox.shrink();
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final availableWidth = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : kChatContentMaxWidth;
        final targetExtent = isDesktop(context)
            ? _desktopTileExtent
            : _mobileTileExtent;
        final tileExtent = min(targetExtent, availableWidth).toDouble();

        return SizedBox(
          height: tileExtent,
          child: Scrollbar(
            controller: _scrollController,
            thumbVisibility: isDesktop(context) && pending.length > 1,
            child: ListView.separated(
              controller: _scrollController,
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              padding: EdgeInsets.zero,
              itemCount: pending.length,
              separatorBuilder: (context, index) =>
                  const SizedBox(width: AppSpacing.xs),
              itemBuilder: (context, index) => _GeneratedImageTile(
                image: pending[index],
                extent: tileExtent,
                actionButtonSize: _actionButtonSize,
              ),
            ),
          ),
        );
      },
    );
  }
}

class _GeneratedImageTile extends StatefulWidget {
  const _GeneratedImageTile({
    required this.image,
    required this.extent,
    required this.actionButtonSize,
  });

  final GeneratedImageItem image;
  final double extent;
  final double actionButtonSize;

  @override
  State<_GeneratedImageTile> createState() => _GeneratedImageTileState();
}

class _GeneratedImageTileState extends State<_GeneratedImageTile> {
  bool _saving = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return SizedBox(
      width: widget.extent,
      height: widget.extent,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Semantics(
            button: true,
            label: l10n.chatGeneratedImageViewTooltip,
            child: GestureDetector(
              onTap: _openFullscreen,
              behavior: HitTestBehavior.opaque,
              child: _GeneratedImagePreview(
                imageUrl: widget.image.imageUrl,
                borderRadius: AppRadius.xs,
              ),
            ),
          ),
          Positioned(
            top: AppSpacing.xs,
            right: AppSpacing.xs,
            child: _GeneratedImageActionBar(
              size: widget.actionButtonSize,
              saving: _saving,
              onSave: _saveImage,
              onCopy: _copyLink,
              saveTooltip: l10n.chatGeneratedImageSaveTooltip,
              copyTooltip: l10n.chatGeneratedImageCopyTooltip,
            ),
          ),
        ],
      ),
    );
  }

  void _openFullscreen() {
    final l10n = AppLocalizations.of(context)!;
    final notifier = ProviderScope.containerOf(
      context,
    ).read(appNotifierProvider.notifier);
    final provider = markdownImageProviderForUrl(widget.image.imageUrl);
    if (provider == null) {
      notifier.warning(l10n.chatGeneratedImageOpenFailed);
      return;
    }
    openMarkdownImageFullscreen(context, provider);
  }

  Future<void> _copyLink() async {
    final l10n = AppLocalizations.of(context)!;
    final notifier = ProviderScope.containerOf(
      context,
    ).read(appNotifierProvider.notifier);
    await Clipboard.setData(ClipboardData(text: widget.image.imageUrl));
    notifier.success(l10n.chatGeneratedImageLinkCopied);
  }

  Future<void> _saveImage() async {
    if (_saving) return;
    final l10n = AppLocalizations.of(context)!;
    final notifier = ProviderScope.containerOf(
      context,
    ).read(appNotifierProvider.notifier);

    setState(() => _saving = true);
    try {
      final path = await _GeneratedImageSaver.save(
        widget.image,
        dialogTitle: l10n.chatGeneratedImageSaveDialogTitle,
      );
      if (!mounted) return;
      if (path == null) return;
      notifier.success(l10n.chatGeneratedImageSaved);
    } catch (error) {
      if (!mounted) return;
      notifier.error(l10n.chatGeneratedImageSaveFailed(error.toString()));
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }
}

class _GeneratedImagePreview extends StatelessWidget {
  const _GeneratedImagePreview({
    required this.imageUrl,
    required this.borderRadius,
  });

  final String imageUrl;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final provider = markdownImageProviderForUrl(imageUrl);
    final radius = BorderRadius.circular(borderRadius);

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: colorScheme.shadow.withValues(alpha: 0.10),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: ColoredBox(
          color: colorScheme.surfaceContainerHighest,
          child: provider == null
              ? _GeneratedImagePlaceholder(colorScheme: colorScheme)
              : Image(
                  image: provider,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) =>
                      _GeneratedImagePlaceholder(colorScheme: colorScheme),
                ),
        ),
      ),
    );
  }
}

class _GeneratedImagePlaceholder extends StatelessWidget {
  const _GeneratedImagePlaceholder({required this.colorScheme});

  final ColorScheme colorScheme;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Icon(
        Icons.broken_image_outlined,
        size: 28,
        color: colorScheme.onSurfaceVariant.withValues(alpha: 0.48),
      ),
    );
  }
}

class _GeneratedImageActionBar extends StatelessWidget {
  const _GeneratedImageActionBar({
    required this.size,
    required this.saving,
    required this.onSave,
    required this.onCopy,
    required this.saveTooltip,
    required this.copyTooltip,
  });

  final double size;
  final bool saving;
  final VoidCallback onSave;
  final VoidCallback onCopy;
  final String saveTooltip;
  final String copyTooltip;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _GeneratedImageActionButton(
          icon: Icons.download_rounded,
          tooltip: saveTooltip,
          size: size,
          onPressed: saving ? null : onSave,
          busy: saving,
        ),
        const SizedBox(width: 2),
        _GeneratedImageActionButton(
          icon: Icons.link_rounded,
          tooltip: copyTooltip,
          size: size,
          onPressed: onCopy,
        ),
      ],
    );
  }
}

class _GeneratedImageActionButton extends StatelessWidget {
  const _GeneratedImageActionButton({
    required this.icon,
    required this.tooltip,
    required this.size,
    required this.onPressed,
    this.busy = false,
  });

  final IconData icon;
  final String tooltip;
  final double size;
  final VoidCallback? onPressed;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Tooltip(
      message: tooltip,
      child: Material(
        color: colorScheme.surface.withValues(alpha: 0.82),
        shape: const CircleBorder(),
        elevation: 2,
        shadowColor: colorScheme.shadow.withValues(alpha: 0.18),
        child: InkResponse(
          onTap: onPressed,
          radius: size / 2,
          containedInkWell: true,
          customBorder: const CircleBorder(),
          child: SizedBox.square(
            dimension: size,
            child: Center(
              child: busy
                  ? SizedBox.square(
                      dimension: 11,
                      child: CircularProgressIndicator(
                        strokeWidth: 1.6,
                        color: colorScheme.primary,
                      ),
                    )
                  : Icon(
                      icon,
                      size: 13,
                      color: onPressed == null
                          ? colorScheme.onSurfaceVariant.withValues(alpha: 0.38)
                          : colorScheme.onSurface,
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GeneratedImageSaver {
  static const int _maxImageBytes = 20 * 1024 * 1024;
  static const Duration _networkTimeout = Duration(seconds: 20);
  static const Set<String> _allowedExtensions = {
    'jpg',
    'jpeg',
    'png',
    'webp',
    'gif',
  };

  static Future<String?> save(
    GeneratedImageItem image, {
    required String dialogTitle,
  }) async {
    final bytes = await _readImageBytes(image.imageUrl);
    final fileName = _suggestedFileName(image);
    final isDesktopIo =
        !kIsWeb && (Platform.isMacOS || Platform.isWindows || Platform.isLinux);

    final targetPath = await FilePicker.platform.saveFile(
      dialogTitle: dialogTitle,
      fileName: fileName,
      type: FileType.custom,
      allowedExtensions: _allowedExtensions.toList(growable: false),
      bytes: isDesktopIo ? null : bytes,
      lockParentWindow: true,
    );
    if (targetPath == null || targetPath.isEmpty) {
      return null;
    }

    if (isDesktopIo) {
      await File(targetPath).writeAsBytes(bytes, flush: true);
    }
    return targetPath;
  }

  static Future<Uint8List> _readImageBytes(String imageUrl) async {
    if (imageUrl.startsWith('file:///') && !kIsWeb) {
      final filePath =
          Uri.tryParse(imageUrl)?.toFilePath() ??
          imageUrl.substring('file://'.length);
      final file = File(filePath);
      final length = await file.length();
      _checkLength(length);
      return file.readAsBytes();
    }

    if (imageUrl.startsWith('https://')) {
      if (kIsWeb) {
        final uri = Uri.parse(imageUrl);
        final data = await NetworkAssetBundle(
          uri,
        ).load(uri.toString()).timeout(_networkTimeout);
        _checkLength(data.lengthInBytes);
        return data.buffer.asUint8List();
      }
      return _downloadBytes(imageUrl);
    }

    throw UnsupportedError('Unsupported generated image URL scheme.');
  }

  static Future<Uint8List> _downloadBytes(String imageUrl) async {
    final uri = Uri.parse(imageUrl);
    final client = HttpClient()..connectionTimeout = _networkTimeout;
    try {
      final request = await client.getUrl(uri).timeout(_networkTimeout);
      final response = await request.close().timeout(_networkTimeout);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw HttpException(
          'Image download failed with HTTP ${response.statusCode}',
          uri: uri,
        );
      }
      if (response.contentLength > 0) {
        _checkLength(response.contentLength);
      }

      final builder = BytesBuilder(copy: false);
      var total = 0;
      await for (final chunk in response.timeout(_networkTimeout)) {
        total += chunk.length;
        _checkLength(total);
        builder.add(chunk);
      }
      return builder.takeBytes();
    } finally {
      client.close(force: true);
    }
  }

  static void _checkLength(int length) {
    if (length > _maxImageBytes) {
      throw StateError('Image is larger than 20 MB.');
    }
  }

  static String _suggestedFileName(GeneratedImageItem image) {
    final uri = Uri.tryParse(image.imageUrl);
    final rawName = _lastNonEmptySegment(uri?.pathSegments ?? const []);
    final sanitized = _sanitizeFileName(rawName ?? '');
    final extension =
        _extensionFromName(sanitized) ??
        _extensionFromAspectRatioSafeUrl(image.imageUrl) ??
        'png';
    if (sanitized.isNotEmpty && _extensionFromName(sanitized) != null) {
      return sanitized;
    }
    return 'generated-image-${DateTime.now().millisecondsSinceEpoch}.$extension';
  }

  static String _sanitizeFileName(String value) {
    final decoded = Uri.decodeComponent(value);
    return decoded
        .replaceAll(RegExp(r'[\\/:*?"<>|\x00-\x1F]'), '-')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  static String? _extensionFromAspectRatioSafeUrl(String imageUrl) {
    final path = Uri.tryParse(imageUrl)?.path.toLowerCase() ?? '';
    return _extensionFromName(path);
  }

  static String? _extensionFromName(String value) {
    final match = RegExp(r'\.([a-z0-9]{2,5})$').firstMatch(value.toLowerCase());
    final ext = match?.group(1);
    if (ext == null || !_allowedExtensions.contains(ext)) return null;
    return ext == 'jpeg' ? 'jpg' : ext;
  }

  static String? _lastNonEmptySegment(List<String> segments) {
    for (var i = segments.length - 1; i >= 0; i -= 1) {
      final segment = segments[i];
      if (segment.isNotEmpty) return segment;
    }
    return null;
  }
}
