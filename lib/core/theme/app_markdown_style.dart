import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';

/// Returns a [MarkdownStyleSheet] tuned for Material 3 surfaces.
///
/// Fixes two visual issues present in the default [MarkdownStyleSheet.fromTheme]:
///
/// 1. **Horizontal rule (`---`)** — default width is `5.0 px`, which is
///    visually heavy.  Reduced to `1.0 px` with [ColorScheme.outlineVariant].
///
/// 2. **Table borders** — default uses [ThemeData.dividerColor] which can be
///    opaque and contrast-heavy.  Replaced with [ColorScheme.outlineVariant]
///    at `0.5 px` width for a lightweight, unobtrusive grid.
///
/// All other styles are inherited from [MarkdownStyleSheet.fromTheme] so this
/// helper stays in sync with theme changes automatically.
MarkdownStyleSheet buildAppMarkdownStyleSheet(BuildContext context) {
  final theme = Theme.of(context);
  final cs = theme.colorScheme;

  return MarkdownStyleSheet.fromTheme(theme).copyWith(
    // ── Horizontal rule ────────────────────────────────────────────────────
    // Default is 5.0 px — far too heavy.  1.0 px matches Material 3 Divider.
    horizontalRuleDecoration: BoxDecoration(
      border: Border(
        top: BorderSide(
          width: 1.0,
          color: cs.outlineVariant,
        ),
      ),
    ),
    // ── Table ──────────────────────────────────────────────────────────────
    // Thin hairline border in the tonal outline colour keeps the grid visible
    // without dominating the content.
    tableBorder: TableBorder.all(
      color: cs.outlineVariant,
      width: 0.5,
    ),
    tableCellsPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    tableHead: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
    tableBody: theme.textTheme.bodySmall,
  );
}
