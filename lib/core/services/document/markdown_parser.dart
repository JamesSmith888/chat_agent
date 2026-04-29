/// Converts Markdown text into the [DocElement] intermediate representation.
///
/// Uses the standard `package:markdown` parser (CommonMark + GFM extensions)
/// to produce an AST, then recursively converts each node into [DocElement] /
/// [DocInline] IR nodes.  The resulting IR is format-agnostic and can be
/// consumed by [DocxGenerator] or [PdfGenerator].
library;

import 'package:markdown/markdown.dart' as md;

import 'doc_elements.dart';

/// Parse [markdownText] and return the block-level document IR.
List<DocElement> parseMarkdown(String markdownText) {
  final document = md.Document(
    extensionSet: md.ExtensionSet.gitHubWeb,
    encodeHtml: false,
  );
  final lines = markdownText.split('\n');
  final astNodes = document.parseLines(lines);
  return _convertBlocks(astNodes);
}

// ══════════════════════════════════════════════════════════════════════
//  Block-level conversion
// ══════════════════════════════════════════════════════════════════════

List<DocElement> _convertBlocks(List<md.Node> nodes) {
  final result = <DocElement>[];
  for (final node in nodes) {
    final element = _convertBlock(node);
    if (element != null) result.add(element);
  }
  return result;
}

DocElement? _convertBlock(md.Node node) {
  if (node is md.Element) {
    return switch (node.tag) {
      'h1' => DocHeading(level: 1, children: _convertInlines(node.children)),
      'h2' => DocHeading(level: 2, children: _convertInlines(node.children)),
      'h3' => DocHeading(level: 3, children: _convertInlines(node.children)),
      'h4' => DocHeading(level: 4, children: _convertInlines(node.children)),
      'h5' => DocHeading(level: 5, children: _convertInlines(node.children)),
      'h6' => DocHeading(level: 6, children: _convertInlines(node.children)),
      'p' => _convertParagraph(node),
      'pre' => _convertCodeBlock(node),
      'blockquote' => DocBlockQuote(
          children: _convertBlocks(node.children ?? const []),
        ),
      'ol' => _convertOrderedList(node),
      'ul' => _convertUnorderedList(node),
      'table' => _convertTable(node),
      'hr' => const DocHorizontalRule(),
      'img' => DocImage(
          alt: node.attributes['alt'] ?? '',
          src: node.attributes['src'] ?? '',
          title: node.attributes['title'],
        ),
      _ => _fallbackBlock(node),
    };
  }

  // A bare md.Text at block level — wrap in a paragraph.
  if (node is md.Text) {
    final text = node.text.trim();
    if (text.isEmpty) return null;
    return DocParagraph(children: [DocText(text)]);
  }

  return null;
}

/// Paragraphs may contain a single image (standalone) which we promote to
/// block-level [DocImage] for better layout in rendered documents.
DocElement _convertParagraph(md.Element node) {
  final children = node.children;
  if (children != null && children.length == 1) {
    final only = children.first;
    if (only is md.Element && only.tag == 'img') {
      return DocImage(
        alt: only.attributes['alt'] ?? '',
        src: only.attributes['src'] ?? '',
        title: only.attributes['title'],
      );
    }
  }
  return DocParagraph(children: _convertInlines(children));
}

DocCodeBlock _convertCodeBlock(md.Element node) {
  // <pre><code class="language-dart">...</code></pre>
  final codeEl = (node.children?.isNotEmpty == true &&
          node.children!.first is md.Element &&
          (node.children!.first as md.Element).tag == 'code')
      ? node.children!.first as md.Element
      : node;

  String? language;
  final cls = codeEl.attributes['class'] ?? '';
  if (cls.startsWith('language-')) {
    language = cls.substring('language-'.length);
  }

  final code = codeEl.textContent.trimRight();
  return DocCodeBlock(language: language, code: code);
}

DocOrderedList _convertOrderedList(md.Element node) {
  final start = int.tryParse(node.attributes['start'] ?? '1') ?? 1;
  return DocOrderedList(
    items: _convertListItems(node.children),
    startIndex: start,
  );
}

DocUnorderedList _convertUnorderedList(md.Element node) {
  return DocUnorderedList(items: _convertListItems(node.children));
}

List<DocListItem> _convertListItems(List<md.Node>? nodes) {
  if (nodes == null) return const [];
  final items = <DocListItem>[];
  for (final n in nodes) {
    if (n is md.Element && n.tag == 'li') {
      items.add(DocListItem(children: _convertMixedContent(n.children)));
    }
  }
  return items;
}

/// List items may contain both inline text and nested block elements (sub-lists).
/// This helper separates inline runs into [DocParagraph]s and recursively
/// converts block elements.
List<DocElement> _convertMixedContent(List<md.Node>? nodes) {
  if (nodes == null) return const [];
  final result = <DocElement>[];
  final pendingInlines = <DocInline>[];

  void flushInlines() {
    if (pendingInlines.isNotEmpty) {
      result.add(DocParagraph(children: List.of(pendingInlines)));
      pendingInlines.clear();
    }
  }

  for (final n in nodes) {
    if (n is md.Element && _isBlockTag(n.tag)) {
      flushInlines();
      final block = _convertBlock(n);
      if (block != null) result.add(block);
    } else {
      pendingInlines.addAll(_convertInlineNode(n));
    }
  }
  flushInlines();
  return result;
}

bool _isBlockTag(String tag) => const {
      'p', 'h1', 'h2', 'h3', 'h4', 'h5', 'h6',
      'pre', 'blockquote', 'ol', 'ul', 'table', 'hr', 'div',
    }.contains(tag);

// ── Table ───────────────────────────────────────────────────────────

DocTable _convertTable(md.Element node) {
  final headers = <DocTableCell>[];
  final rows = <List<DocTableCell>>[];

  for (final child in node.children ?? <md.Node>[]) {
    if (child is! md.Element) continue;
    if (child.tag == 'thead') {
      for (final tr in child.children ?? <md.Node>[]) {
        if (tr is md.Element && tr.tag == 'tr') {
          headers.addAll(_convertTableRow(tr));
        }
      }
    } else if (child.tag == 'tbody') {
      for (final tr in child.children ?? <md.Node>[]) {
        if (tr is md.Element && tr.tag == 'tr') {
          rows.add(_convertTableRow(tr));
        }
      }
    }
  }
  return DocTable(headers: headers, rows: rows);
}

List<DocTableCell> _convertTableRow(md.Element tr) {
  return [
    for (final td in tr.children ?? <md.Node>[])
      if (td is md.Element && (td.tag == 'td' || td.tag == 'th'))
        DocTableCell(children: _convertInlines(td.children)),
  ];
}

// ── Fallback ────────────────────────────────────────────────────────

DocElement? _fallbackBlock(md.Element node) {
  // Unknown block — try to extract inline content into a paragraph.
  final inlines = _convertInlines(node.children);
  if (inlines.isEmpty) return null;
  return DocParagraph(children: inlines);
}

// ══════════════════════════════════════════════════════════════════════
//  Inline conversion
// ══════════════════════════════════════════════════════════════════════

List<DocInline> _convertInlines(List<md.Node>? nodes) {
  if (nodes == null) return const [];
  final result = <DocInline>[];
  for (final node in nodes) {
    result.addAll(_convertInlineNode(node));
  }
  return result;
}

List<DocInline> _convertInlineNode(md.Node node) {
  if (node is md.Text) {
    return [DocText(node.text)];
  }

  if (node is md.Element) {
    return switch (node.tag) {
      'strong' || 'b' => [
          DocBold(children: _convertInlines(node.children)),
        ],
      'em' || 'i' => [
          DocItalic(children: _convertInlines(node.children)),
        ],
      'code' => [DocCode(node.textContent)],
      'a' => [
          DocLink(
            href: node.attributes['href'] ?? '',
            children: _convertInlines(node.children),
          ),
        ],
      'img' => [
          DocInlineImage(
            alt: node.attributes['alt'] ?? '',
            src: node.attributes['src'] ?? '',
          ),
        ],
      'br' => [const DocLineBreak()],
      _ => _convertInlines(node.children),
    };
  }

  return const [];
}
