import 'package:flutter/material.dart';
import 'package:gpt_markdown/custom_widgets/markdown_config.dart';
import 'package:gpt_markdown/gpt_markdown.dart';
import 'package:url_launcher/url_launcher.dart';

import 'code_block_widget.dart';
import 'markdown_image.dart';
import 'mermaid_diagram_widget.dart';

typedef AppMarkdownLinkHandler =
    Future<void> Function(String url, String? title);

/// Shared rich Markdown renderer for AI-generated or user-authored dynamic
/// content surfaces.
///
/// Chat bubbles and Skill instruction previews both use this widget so code
/// blocks, Mermaid diagrams, tables, links, and image scheme allow-lists stay
/// consistent. Static policy/marketplace pages can continue using
/// `MarkdownBody` with `buildAppMarkdownStyleSheet`.
class AppMarkdown extends StatelessWidget {
  const AppMarkdown({
    super.key,
    required this.data,
    this.isStreaming = false,
    this.style,
    this.enableLinkNavigation = true,
    this.onLinkTap,
  });

  final String data;
  final bool isStreaming;
  final TextStyle? style;

  /// Whether links should open externally when [onLinkTap] is not provided.
  final bool enableLinkNavigation;

  /// Optional link handler. When omitted and [enableLinkNavigation] is true,
  /// links open with [LaunchMode.externalApplication].
  final AppMarkdownLinkHandler? onLinkTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final gptThemeData = _buildGptMarkdownThemeData(theme);

    Widget buildGpt(String text) {
      final core = GptMarkdown(
        text,
        style:
            style ??
            theme.textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurface,
              height: 1.5,
            ),
        onLinkTap: _linkHandler(),
        codeBuilder: _buildCodeBlock,
        tableBuilder: _buildMarkdownTable,
        imageBuilder: (context, url) => MarkdownImage(url: url),
        useDollarSignsForLatex: true,
      );

      return GptMarkdownTheme(gptThemeData: gptThemeData, child: core);
    }

    if (!isStreaming) {
      return buildGpt(data);
    }

    final splitIdx = data.lastIndexOf('\n\n');
    if (splitIdx <= 0) {
      return buildGpt(data);
    }

    final frozen = data.substring(0, splitIdx);
    final tail = data.substring(splitIdx + 2);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        KeyedSubtree(
          key: ValueKey('md_frozen_${frozen.length}'),
          child: buildGpt(frozen),
        ),
        if (tail.isNotEmpty) buildGpt(tail),
      ],
    );
  }

  Future<void> Function(String url, String? title)? _linkHandler() {
    final customHandler = onLinkTap;
    if (customHandler != null) return customHandler;
    if (!enableLinkNavigation) return null;
    return (url, title) async {
      final uri = Uri.tryParse(url);
      if (uri == null) return;
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    };
  }
}

ThemeData? _cachedGptMarkdownTheme;
GptMarkdownThemeData? _cachedGptMarkdownThemeData;

GptMarkdownThemeData _buildGptMarkdownThemeData(ThemeData theme) {
  if (identical(_cachedGptMarkdownTheme, theme) &&
      _cachedGptMarkdownThemeData != null) {
    return _cachedGptMarkdownThemeData!;
  }
  _cachedGptMarkdownTheme = theme;
  final colorScheme = theme.colorScheme;
  _cachedGptMarkdownThemeData = GptMarkdownThemeData(
    brightness: theme.brightness,
    h1: theme.textTheme.titleLarge?.copyWith(
      color: colorScheme.onSurface,
      fontWeight: FontWeight.w700,
    ),
    h2: theme.textTheme.titleMedium?.copyWith(
      color: colorScheme.onSurface,
      fontWeight: FontWeight.w600,
    ),
    h3: theme.textTheme.titleSmall?.copyWith(
      color: colorScheme.onSurface,
      fontWeight: FontWeight.w600,
    ),
    hrLineColor: colorScheme.outlineVariant,
    linkColor: colorScheme.primary,
    linkHoverColor: colorScheme.primary,
    autoAddDividerLineAfterH1: false,
  );
  return _cachedGptMarkdownThemeData!;
}

Widget _buildCodeBlock(
  BuildContext context,
  String language,
  String code,
  bool closed,
) {
  final lang = language.trim().toLowerCase();
  if (lang == 'mermaid') {
    return MermaidDiagramWidget(source: code, closed: closed);
  }
  return CodeBlockWidget(language: language, code: code, closed: closed);
}

Widget _buildMarkdownTable(
  BuildContext context,
  List<CustomTableRow> tableRows,
  TextStyle textStyle,
  GptMarkdownConfig config,
) {
  if (tableRows.isEmpty) return const SizedBox.shrink();

  final colorScheme = Theme.of(context).colorScheme;
  final borderColor = colorScheme.outlineVariant;
  final int maxCols = tableRows.fold(
    0,
    (max, row) => row.fields.length > max ? row.fields.length : max,
  );

  Widget buildCell(CustomTableField field, bool isHeader) {
    final cellStyle = isHeader
        ? textStyle.copyWith(fontWeight: FontWeight.w600)
        : textStyle;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      child: MdWidget(
        context,
        field.data.trim(),
        false,
        config: config.copyWith(style: cellStyle),
      ),
    );
  }

  final scrollController = ScrollController();
  return Scrollbar(
    controller: scrollController,
    child: SingleChildScrollView(
      controller: scrollController,
      scrollDirection: Axis.horizontal,
      child: Table(
        textDirection: config.textDirection,
        defaultColumnWidth: const IntrinsicColumnWidth(),
        defaultVerticalAlignment: TableCellVerticalAlignment.middle,
        border: TableBorder.all(color: borderColor, width: 0.5),
        children: tableRows.map((row) {
          return TableRow(
            decoration: row.isHeader
                ? BoxDecoration(color: colorScheme.surfaceContainerHigh)
                : null,
            children: List.generate(maxCols, (colIdx) {
              final field = colIdx < row.fields.length
                  ? row.fields[colIdx]
                  : CustomTableField(data: '');
              final cell = buildCell(field, row.isHeader);
              return switch (field.alignment) {
                TextAlign.center => Center(child: cell),
                TextAlign.right => Align(
                  alignment: Alignment.centerRight,
                  child: cell,
                ),
                _ => Align(alignment: Alignment.centerLeft, child: cell),
              };
            }),
          );
        }).toList(),
      ),
    ),
  );
}
