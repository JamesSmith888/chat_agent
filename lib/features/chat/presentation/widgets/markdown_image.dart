import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../../core/responsive/breakpoints.dart';

/// Widget that renders a single image referenced from Markdown.
///
/// Handles three URL schemes:
/// - `https://` — rendered via [CachedNetworkImage] with loading shimmer and
///   tap-to-fullscreen.
/// - `file:///` — rendered from the local file system (desktop / mobile only;
///   silently hidden on web).
/// - anything else — silently returns [SizedBox.shrink] (security reject; no
///   request is made for unknown schemes).
///
/// Used as the `imageBuilder` callback in the [GptMarkdown] widget so that
/// all Markdown images in the chat bubble go through a single, consistent
/// rendering path.
///
/// **Security**: only HTTPS and file:// schemes are allowed.  Bare
/// `http://` and custom schemes are rejected to prevent MITM leakage and
/// SSRF from crafted markdown payloads.
class MarkdownImage extends StatelessWidget {
  const MarkdownImage({
    super.key,
    required this.url,
    this.maxWidth,
    this.maxHeight,
  });

  final String url;

  /// Maximum width constraint. When null, defaults to [kChatImageMaxWidth]
  /// so chat-bubble imagery stays compact regardless of the surrounding
  /// content-column width. Pass an explicit value (or [double.infinity]) to
  /// opt out for full-bleed surfaces such as the fullscreen viewer.
  final double? maxWidth;

  /// Maximum height constraint. When null, defaults to [kChatImageMaxHeight]
  /// so very tall portrait images don't dominate the message thread.
  final double? maxHeight;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final effectiveMaxWidth = maxWidth ?? kChatImageMaxWidth;
    final effectiveMaxHeight = maxHeight ?? kChatImageMaxHeight;

    if (url.startsWith('https://')) {
      return _NetworkMarkdownImage(
        url: url,
        maxWidth: effectiveMaxWidth,
        maxHeight: effectiveMaxHeight,
        colorScheme: colorScheme,
      );
    }

    if (url.startsWith('file:///') && !kIsWeb) {
      final filePath = Uri.tryParse(url)?.toFilePath() ?? url.substring(7);
      return _LocalFileMarkdownImage(
        filePath: filePath,
        maxWidth: effectiveMaxWidth,
        maxHeight: effectiveMaxHeight,
        colorScheme: colorScheme,
      );
    }

    // Unsupported scheme — render nothing.
    return const SizedBox.shrink();
  }
}

// ---------------------------------------------------------------------------
// HTTPS network image with loading shimmer and tap-to-fullscreen
// ---------------------------------------------------------------------------

class _NetworkMarkdownImage extends StatelessWidget {
  const _NetworkMarkdownImage({
    required this.url,
    required this.colorScheme,
    required this.maxWidth,
    required this.maxHeight,
  });

  final String url;
  final double maxWidth;
  final double maxHeight;
  final ColorScheme colorScheme;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: GestureDetector(
        onTap: () => _openFullscreen(context, _NetworkImageProvider(url)),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: maxWidth,
            maxHeight: maxHeight,
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: CachedNetworkImage(
              imageUrl: url,
              fit: BoxFit.contain,
              placeholder: (context, url) => _ShimmerPlaceholder(
                colorScheme: colorScheme,
              ),
              errorWidget: (context, url, error) => _ErrorPlaceholder(
                colorScheme: colorScheme,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Local file image (desktop / mobile, not web)
// ---------------------------------------------------------------------------

class _LocalFileMarkdownImage extends StatelessWidget {
  const _LocalFileMarkdownImage({
    required this.filePath,
    required this.colorScheme,
    required this.maxWidth,
    required this.maxHeight,
  });

  final String filePath;
  final double maxWidth;
  final double maxHeight;
  final ColorScheme colorScheme;

  @override
  Widget build(BuildContext context) {
    final file = File(filePath);
    final imageProvider = FileImage(file);

    return Align(
      alignment: Alignment.centerLeft,
      child: GestureDetector(
        onTap: () => _openFullscreen(context, imageProvider),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: maxWidth,
            maxHeight: maxHeight,
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image(
              image: imageProvider,
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) => _ErrorPlaceholder(
                colorScheme: colorScheme,
                label: 'Local image not found',
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Fullscreen viewer (InteractiveViewer — built-in Flutter, no extra dep)
// ---------------------------------------------------------------------------

/// Opens a fullscreen interactive viewer for any [imageProvider].
///
/// Exported so that other widgets (e.g. related-images gallery) can reuse
/// the same fullscreen experience without duplicating the overlay logic.
void openMarkdownImageFullscreen(
  BuildContext context,
  ImageProvider imageProvider,
) =>
    _openFullscreen(context, imageProvider);

void _openFullscreen(BuildContext context, ImageProvider imageProvider) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (context) => _FullscreenImagePage(imageProvider: imageProvider),
    ),
  );
}

class _FullscreenImagePage extends StatelessWidget {
  const _FullscreenImagePage({required this.imageProvider});

  final ImageProvider imageProvider;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Center(
        child: InteractiveViewer(
          minScale: 0.5,
          maxScale: 8.0,
          child: Image(
            image: imageProvider,
            fit: BoxFit.contain,
            errorBuilder: (context, error, _) => const Center(
              child: Icon(Icons.broken_image, color: Colors.white54, size: 64),
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Shimmer loading placeholder
// ---------------------------------------------------------------------------

class _ShimmerPlaceholder extends StatefulWidget {
  const _ShimmerPlaceholder({required this.colorScheme});

  final ColorScheme colorScheme;

  @override
  State<_ShimmerPlaceholder> createState() => _ShimmerPlaceholderState();
}

class _ShimmerPlaceholderState extends State<_ShimmerPlaceholder>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
    _animation = Tween<double>(begin: 0.3, end: 0.7).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, _) {
        return Container(
          height: 180,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            color: widget.colorScheme.surfaceContainerHighest
                .withValues(alpha: _animation.value),
          ),
          child: Center(
            child: Icon(
              Icons.image_outlined,
              color: widget.colorScheme.onSurfaceVariant.withValues(alpha: 0.4),
              size: 40,
            ),
          ),
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// Error placeholder
// ---------------------------------------------------------------------------

class _ErrorPlaceholder extends StatelessWidget {
  const _ErrorPlaceholder({
    required this.colorScheme,
    this.label,
  });

  final ColorScheme colorScheme;
  final String? label;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 120,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        color: colorScheme.errorContainer.withValues(alpha: 0.3),
        border: Border.all(
          color: colorScheme.error.withValues(alpha: 0.3),
        ),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.broken_image_outlined,
              color: colorScheme.onErrorContainer,
              size: 32,
            ),
            const SizedBox(height: 4),
            Text(
              label ?? 'Image failed to load',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: colorScheme.onErrorContainer,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Convenience typedef matching GptMarkdown's ImageBuilder
// ---------------------------------------------------------------------------

/// Factory helper for [GptMarkdown]'s `imageBuilder` parameter.
///
/// Usage:
/// ```dart
/// GptMarkdown(
///   text,
///   imageBuilder: markdownImageBuilder(maxWidth: constraints.maxWidth),
/// )
/// ```
Widget Function(BuildContext, String) markdownImageBuilder({
  double? maxWidth,
  double? maxHeight,
}) {
  return (BuildContext context, String url) =>
      MarkdownImage(url: url, maxWidth: maxWidth, maxHeight: maxHeight);
}

// ---------------------------------------------------------------------------
// Helper image provider reference for fullscreen viewer
// ---------------------------------------------------------------------------

class _NetworkImageProvider extends CachedNetworkImageProvider {
  const _NetworkImageProvider(super.url);
}
