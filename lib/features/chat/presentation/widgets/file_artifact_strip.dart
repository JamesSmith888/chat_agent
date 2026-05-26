import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../../../../core/notifications/app_notifier.dart';
import '../../../../core/responsive/breakpoints.dart';
import '../../../../core/services/desktop_tool_executor.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../l10n/app_localizations.dart';

// ---------------------------------------------------------------------------
// File artifact extraction helpers
// ---------------------------------------------------------------------------

/// Tools whose result contains a file path we can offer quick actions on.
const _fileArtifactTools = {
  'desktop__export_document',
  'desktop__write_file',
};

/// Pre-compiled patterns to extract file paths from tool results.
final _exportPathRe = RegExp(r'Path:\s*(.+)$', multiLine: true);
final _writePathRe = RegExp(r'Written \d+ bytes to (.+)$', multiLine: true);

/// Attempts to extract a local file path from a tool result string.
/// Returns `null` if the tool is not a file-producing tool or no path
/// can be parsed from the result.
String? extractFilePathFromToolResult(String? result, String toolName) {
  if (result == null || result.isEmpty) return null;
  if (!_fileArtifactTools.contains(toolName)) return null;

  RegExpMatch? m;
  if (toolName == 'desktop__export_document') {
    m = _exportPathRe.firstMatch(result);
  } else if (toolName == 'desktop__write_file') {
    m = _writePathRe.firstMatch(result);
  }
  if (m == null) return null;
  final path = m.group(1)?.trim();
  if (path == null || path.isEmpty) return null;
  return path;
}

// ---------------------------------------------------------------------------
// File path link detection in markdown text (for assistant message bubbles)
// ---------------------------------------------------------------------------

/// Pattern that matches absolute file paths (Unix-style) in plain text.
/// Only matches paths that include at least one slash after the root and end
/// with a filename containing a dot-extension.
/// NOTE: This regex should only be applied to segments already stripped of
/// code blocks / inline code spans (see [linkifyFilePaths]).
final _absolutePathRe = RegExp(
  r'(?<![(\[])'  // not preceded by ( or [ (already in a markdown link)
  r'(/(?:[\w\-.~\u4e00-\u9fff\u3000-\u303f]+/)+' // at least one dir component (supports CJK)
  r'[\w\-.~\u4e00-\u9fff\u3000-\u303f]+\.\w{1,10}' // filename.ext
  r')'
  r'(?![)\]\w.])', // not followed by ) ] or word/dot chars (extension must be complete)
);

/// Matches fenced code blocks and inline code spans.
final _codeSpanRe = RegExp(r'```[\s\S]*?```|`[^`\n]+`');

/// Wraps detected absolute file paths in [markdown] with `file://` links
/// so that `gpt_markdown` renders them as clickable.
///
/// Properly skips content inside fenced code blocks and inline code spans,
/// then applies path detection only to the remaining plain-text segments.
/// Example: `/Users/x/Documents/test.docx` → `[test.docx](file:///Users/x/Documents/test.docx)`
String linkifyFilePaths(String markdown) {
  if (kIsWeb || !isDesktopPlatform) return markdown;

  final buffer = StringBuffer();
  int lastEnd = 0;

  for (final m in _codeSpanRe.allMatches(markdown)) {
    // Linkify the plain-text segment before this code span
    buffer.write(_linkifySegment(markdown.substring(lastEnd, m.start)));
    // Preserve code span verbatim
    buffer.write(m.group(0));
    lastEnd = m.end;
  }
  // Linkify the remaining tail after the last code span
  buffer.write(_linkifySegment(markdown.substring(lastEnd)));

  return buffer.toString();
}

/// Applies path-to-link conversion on a plain-text segment (no code).
String _linkifySegment(String text) {
  return text.replaceAllMapped(_absolutePathRe, (m) {
    final path = m.group(1)!;
    final filename = p.basename(path);
    return '[$filename](file://$path)';
  });
}

/// Returns `true` if [url] is a `file://` scheme URL pointing to a local path.
bool isFileUrl(String url) => url.startsWith('file://');

/// Extracts the local file path from a `file://` URL.
String fileUrlToPath(String url) => Uri.parse(url).toFilePath();

/// Handles a `file://` link tap: opens the file with the default app.
void handleFileUrlTap(String url) {
  final path = fileUrlToPath(url);
  DesktopToolExecutor.openWithDefaultApp({'path': path});
}

// ---------------------------------------------------------------------------
// FileArtifactStrip — compact inline chip (not full-width)
// ---------------------------------------------------------------------------

/// A compact, inline chip displayed below the tool card header when a
/// file-producing tool completes successfully.
///
/// Styled like a small rounded code-block chip rather than a full-width bar.
/// Provides: file icon + filename + open / copy-path / reveal actions via
/// a right-click/long-press popup or inline mini-icons.
///
/// Only rendered on desktop platforms.
class FileArtifactStrip extends StatelessWidget {
  const FileArtifactStrip({
    super.key,
    required this.filePath,
  });

  final String filePath;

  /// Whether the strip should be shown at all.
  static bool shouldShow(String? result, String toolName) {
    if (kIsWeb) return false;
    if (!isDesktopPlatform) return false;
    return extractFilePathFromToolResult(result, toolName) != null;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l10n = AppLocalizations.of(context)!;

    final filename = p.basename(filePath);
    final ext = p.extension(filePath).toLowerCase();
    final icon = _iconForExtension(ext);

    final revealLabel = Platform.isMacOS
        ? l10n.fileArtifactRevealMac
        : l10n.fileArtifactRevealOther;

    // Compact inline chip — wraps content, does NOT expand full width.
    return UnconstrainedBox(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(top: 4, bottom: 2),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(AppSpacing.sm),
          border: Border.all(
            color: colorScheme.outlineVariant.withValues(alpha: 0.4),
            width: 0.5,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: colorScheme.primary),
            const SizedBox(width: 6),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 200),
              child: Text(
                filename,
                style: theme.textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w500,
                  fontSize: 12,
                  color: colorScheme.onSurface,
                  fontFamily: 'monospace',
                ),
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
              ),
            ),
            const SizedBox(width: 8),
            _ChipAction(
              icon: Icons.open_in_new_rounded,
              tooltip: l10n.fileArtifactOpen,
              onPressed: () => _onOpen(filePath),
            ),
            _ChipAction(
              icon: Icons.content_copy_rounded,
              tooltip: l10n.fileArtifactCopyPath,
              onPressed: () => _onCopyPath(context, filePath),
            ),
            _ChipAction(
              icon: Platform.isMacOS
                  ? Icons.folder_open_rounded
                  : Icons.folder_rounded,
              tooltip: revealLabel,
              onPressed: () => _onReveal(filePath),
            ),
          ],
        ),
      ),
    );
  }

  static void _onOpen(String path) {
    DesktopToolExecutor.openWithDefaultApp({'path': path});
  }

  static void _onCopyPath(BuildContext context, String path) {
    Clipboard.setData(ClipboardData(text: path));
    final container = ProviderScope.containerOf(context);
    final l10n = AppLocalizations.of(context)!;
    container.read(appNotifierProvider.notifier).success(l10n.fileArtifactPathCopied);
  }

  static void _onReveal(String path) {
    DesktopToolExecutor.revealInFileManager(path);
  }

  static IconData _iconForExtension(String ext) {
    return switch (ext) {
      '.docx' || '.doc' => Icons.description_rounded,
      '.pdf' => Icons.picture_as_pdf_rounded,
      '.xlsx' || '.xls' || '.csv' => Icons.table_chart_rounded,
      '.png' || '.jpg' || '.jpeg' || '.gif' || '.webp' => Icons.image_rounded,
      '.html' || '.htm' => Icons.language_rounded,
      '.txt' || '.md' => Icons.text_snippet_rounded,
      _ => Icons.insert_drive_file_rounded,
    };
  }
}

/// Tiny icon button for the chip actions.
class _ChipAction extends StatelessWidget {
  const _ChipAction({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Tooltip(
      message: tooltip,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppSpacing.xs),
        onTap: onPressed,
        child: Padding(
          padding: const EdgeInsets.all(3),
          child: Icon(
            icon,
            size: 13,
            color: colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
          ),
        ),
      ),
    );
  }
}
