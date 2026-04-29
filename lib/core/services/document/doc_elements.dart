/// Document Intermediate Representation (IR) for Markdown → DOCX / PDF conversion.
///
/// Follows a classic compiler-IR design (cf. CommonMark AST, pandoc AST, mdast):
/// a tree of **block-level** elements ([DocElement]) containing **inline-level**
/// spans ([DocInline]).  Two independent renderers ([DocxGenerator], [PdfGenerator])
/// consume the same IR — adding a new output format only requires a new renderer.
library;

// ─────────────────────── Block-level elements ───────────────────────

/// A block-level document element (paragraph, heading, list, etc.).
sealed class DocElement {
  const DocElement();
}

/// A heading (H1–H6).
final class DocHeading extends DocElement {
  const DocHeading({required this.level, required this.children});

  /// 1 = H1, 2 = H2, … 6 = H6.
  final int level;
  final List<DocInline> children;
}

/// A paragraph of inline content.
final class DocParagraph extends DocElement {
  const DocParagraph({required this.children});
  final List<DocInline> children;
}

/// A fenced or indented code block.
final class DocCodeBlock extends DocElement {
  const DocCodeBlock({this.language, required this.code});

  /// Optional info-string (e.g. ``"dart"``, ``"python"``).
  final String? language;
  final String code;
}

/// A block quote (``>`` prefix in Markdown).
final class DocBlockQuote extends DocElement {
  const DocBlockQuote({required this.children});
  final List<DocElement> children;
}

/// An ordered list (``1. …``).
final class DocOrderedList extends DocElement {
  const DocOrderedList({required this.items, this.startIndex = 1});
  final List<DocListItem> items;
  final int startIndex;
}

/// An unordered (bullet) list.
final class DocUnorderedList extends DocElement {
  const DocUnorderedList({required this.items});
  final List<DocListItem> items;
}

/// A table (GFM pipe-table syntax).
final class DocTable extends DocElement {
  const DocTable({required this.headers, required this.rows});
  final List<DocTableCell> headers;
  final List<List<DocTableCell>> rows;
}

/// A thematic break (``---`` / ``***`` / ``___``).
final class DocHorizontalRule extends DocElement {
  const DocHorizontalRule();
}

/// An image reference at block level (standalone ``![alt](src)``).
final class DocImage extends DocElement {
  const DocImage({required this.alt, required this.src, this.title});
  final String alt;
  final String src;
  final String? title;
}

// ─────────────────────── Inline elements ────────────────────────────

/// An inline span within a paragraph or heading.
sealed class DocInline {
  const DocInline();
}

/// Plain text.
final class DocText extends DocInline {
  const DocText(this.text);
  final String text;
}

/// **Bold** span.
final class DocBold extends DocInline {
  const DocBold({required this.children});
  final List<DocInline> children;
}

/// *Italic* span.
final class DocItalic extends DocInline {
  const DocItalic({required this.children});
  final List<DocInline> children;
}

/// Inline `code` span.
final class DocCode extends DocInline {
  const DocCode(this.text);
  final String text;
}

/// A hyperlink.
final class DocLink extends DocInline {
  const DocLink({required this.href, required this.children});
  final String href;
  final List<DocInline> children;
}

/// An inline image (inside a paragraph alongside text).
final class DocInlineImage extends DocInline {
  const DocInlineImage({required this.alt, required this.src});
  final String alt;
  final String src;
}

/// A hard line break (``<br>`` or trailing double-space).
final class DocLineBreak extends DocInline {
  const DocLineBreak();
}

// ─────────────────────── Container helpers ──────────────────────────

/// A single item within an ordered or unordered list.
///
/// Items may contain nested block elements (including sub-lists).
final class DocListItem {
  const DocListItem({required this.children});
  final List<DocElement> children;
}

/// A single cell within a table row.
final class DocTableCell {
  const DocTableCell({required this.children});
  final List<DocInline> children;
}
