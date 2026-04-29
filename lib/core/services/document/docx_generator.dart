/// Generates Office Open XML (OOXML) `.docx` files from [DocElement] IR.
///
/// A DOCX file is a ZIP archive containing XML parts (ECMA-376 / ISO 29500).
/// This generator produces the minimal required set:
///
///   [Content_Types].xml          — MIME type registry
///   _rels/.rels                  — top-level relationships
///   word/document.xml            — main document body
///   word/styles.xml              — paragraph & character styles
///   word/settings.xml            — document settings
///   word/fontTable.xml           — font declarations
///   word/_rels/document.xml.rels — image relationship targets
///   word/media/imageN.ext        — embedded image binaries
///
/// Design note: we generate XML via string interpolation rather than a DOM
/// builder because OOXML documents have a fixed, well-known structure.  This
/// is the same approach used by python-docx internally — faster and simpler
/// for write-only generation than constructing and serialising a DOM tree.
library;

import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;

import 'doc_elements.dart';
import 'docx_styles.dart';

/// Page geometry in EMU (English Metric Unit, 1 inch = 914_400 EMU).
/// A4: 210 × 297 mm.  Margins: 2.54 cm (1 inch) each side.
const _pageWidthEmu = 12240 * 635; // ≈ 7_772_400  (A4 width in twips × emu/twip)
const _marginEmu = 914400; // 1 inch
const _contentWidthEmu = _pageWidthEmu - 2 * _marginEmu; // usable area

/// Maximum image width in the document body (in EMU).
const _maxImageWidthEmu = _contentWidthEmu;

/// Generate a `.docx` archive as raw bytes.
///
/// [elements] — the document IR (from [parseMarkdown]).
/// [images]   — resolved image binaries keyed by their original source URI.
Uint8List generateDocx(
  List<DocElement> elements,
  Map<String, Uint8List> images,
) {
  final ctx = _DocxContext();

  // Register images into the context (relationship IDs + media entries).
  for (final entry in images.entries) {
    ctx.registerImage(entry.key, entry.value);
  }

  // Render the main document body XML.
  final bodyXml = _renderBody(elements, ctx);

  // Assemble the ZIP archive.
  final archive = Archive();

  _addTextFile(archive, '[Content_Types].xml', _buildContentTypes(ctx));
  _addTextFile(archive, '_rels/.rels', _buildTopRels());
  _addTextFile(archive, 'word/document.xml', _buildDocumentXml(bodyXml));
  _addTextFile(archive, 'word/styles.xml', buildStylesXml());
  _addTextFile(archive, 'word/settings.xml', buildSettingsXml());
  _addTextFile(archive, 'word/fontTable.xml', buildFontTableXml());
  _addTextFile(archive, 'word/_rels/document.xml.rels', _buildDocRels(ctx));

  // Embed image binaries.
  for (final img in ctx.imageEntries) {
    archive.addFile(ArchiveFile(
      'word/media/${img.filename}',
      img.data.length,
      img.data,
    ));
  }

  final encoded = ZipEncoder().encode(archive);
  return Uint8List.fromList(encoded!);
}

// ══════════════════════════════════════════════════════════════════════
//  Context — tracks images and relationship IDs
// ══════════════════════════════════════════════════════════════════════

class _ImageEntry {
  _ImageEntry({
    required this.rId,
    required this.filename,
    required this.data,
    required this.widthEmu,
    required this.heightEmu,
  });
  final String rId;
  final String filename;
  final Uint8List data;
  final int widthEmu;
  final int heightEmu;
}

class _DocxContext {
  int _nextRId = 4; // rId1–3 reserved for styles/settings/fontTable
  int _nextImgIndex = 1;
  final _srcToEntry = <String, _ImageEntry>{};

  List<_ImageEntry> get imageEntries => _srcToEntry.values.toList();

  void registerImage(String src, Uint8List data) {
    if (_srcToEntry.containsKey(src)) return;

    final ext = _inferExtension(src, data);
    final filename = 'image${_nextImgIndex++}$ext';
    final rId = 'rId${_nextRId++}';

    // Decode to get pixel dimensions for correct aspect-ratio embedding.
    int wEmu = _maxImageWidthEmu;
    int hEmu = (_maxImageWidthEmu * 0.6).round(); // fallback 5:3

    final decoded = img.decodeImage(data);
    if (decoded != null && decoded.width > 0 && decoded.height > 0) {
      final aspect = decoded.height / decoded.width;
      wEmu = _maxImageWidthEmu;
      hEmu = (wEmu * aspect).round();
      // Cap height at ~80% of page height to avoid spilling across pages.
      const maxHeightEmu = 8000000;
      if (hEmu > maxHeightEmu) {
        hEmu = maxHeightEmu;
        wEmu = (hEmu / aspect).round();
      }
    }

    _srcToEntry[src] = _ImageEntry(
      rId: rId,
      filename: filename,
      data: data,
      widthEmu: wEmu,
      heightEmu: hEmu,
    );
  }

  _ImageEntry? entryFor(String src) => _srcToEntry[src];

  String _inferExtension(String src, Uint8List data) {
    // Try from the source URI first.
    final uriExt = p.extension(Uri.tryParse(src)?.path ?? '').toLowerCase();
    if (const {'.jpg', '.jpeg', '.png', '.gif', '.webp', '.bmp'}
        .contains(uriExt)) {
      return uriExt == '.jpeg' ? '.jpg' : uriExt;
    }
    // Fallback: magic-byte detection.
    if (data.length >= 3) {
      if (data[0] == 0xFF && data[1] == 0xD8) return '.jpg';
      if (data[0] == 0x89 && data[1] == 0x50 && data[2] == 0x4E) return '.png';
      if (data[0] == 0x47 && data[1] == 0x49 && data[2] == 0x46) return '.gif';
    }
    return '.png'; // safe default
  }
}

// ══════════════════════════════════════════════════════════════════════
//  Package-level XML parts
// ══════════════════════════════════════════════════════════════════════

void _addTextFile(Archive archive, String path, String content) {
  final bytes = utf8.encode(content);
  archive.addFile(ArchiveFile(path, bytes.length, bytes));
}

String _buildContentTypes(_DocxContext ctx) {
  final imageTypes = <String>{};
  for (final e in ctx.imageEntries) {
    imageTypes.add(
      '<Override PartName="/word/media/${e.filename}" '
      'ContentType="${mimeForExtension(p.extension(e.filename))}"/>',
    );
  }

  return '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Types xmlns="$nsContentTypes">
  <Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>
  <Default Extension="xml" ContentType="application/xml"/>
  <Override PartName="/word/document.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml"/>
  <Override PartName="/word/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.styles+xml"/>
  <Override PartName="/word/settings.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.settings+xml"/>
  <Override PartName="/word/fontTable.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.fontTable+xml"/>
  ${imageTypes.join('\n  ')}
</Types>''';
}

String _buildTopRels() {
  return '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="$nsRels">
  <Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="word/document.xml"/>
</Relationships>''';
}

String _buildDocRels(_DocxContext ctx) {
  final imageRels = ctx.imageEntries.map((e) =>
      '  <Relationship Id="${e.rId}" '
      'Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/image" '
      'Target="media/${e.filename}"/>');

  return '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="$nsRels">
  <Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles" Target="styles.xml"/>
  <Relationship Id="rId2" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/settings" Target="settings.xml"/>
  <Relationship Id="rId3" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/fontTable" Target="fontTable.xml"/>
  ${imageRels.join('\n  ')}
</Relationships>''';
}

String _buildDocumentXml(String bodyXml) {
  return '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<w:document xmlns:w="$nsW"
            xmlns:r="$nsR"
            xmlns:wp="$nsWp"
            xmlns:a="$nsA"
            xmlns:pic="$nsPic">
  <w:body>
$bodyXml
    <w:sectPr>
      <w:pgSz w:w="11906" w:h="16838"/>
      <w:pgMar w:top="1440" w:right="1440" w:bottom="1440" w:left="1440"
               w:header="720" w:footer="720" w:gutter="0"/>
    </w:sectPr>
  </w:body>
</w:document>''';
}

// ══════════════════════════════════════════════════════════════════════
//  Body rendering — DocElement → OOXML paragraphs
// ══════════════════════════════════════════════════════════════════════

String _renderBody(List<DocElement> elements, _DocxContext ctx) {
  final buf = StringBuffer();
  for (final el in elements) {
    buf.write(_renderBlock(el, ctx));
  }
  return buf.toString();
}

String _renderBlock(DocElement el, _DocxContext ctx) {
  return switch (el) {
    DocHeading() => _renderHeading(el, ctx),
    DocParagraph() => _renderParagraph(el, ctx),
    DocCodeBlock() => _renderCodeBlock(el),
    DocBlockQuote() => _renderBlockQuote(el, ctx),
    DocOrderedList() => _renderOrderedList(el, ctx),
    DocUnorderedList() => _renderUnorderedList(el, ctx),
    DocTable() => _renderTable(el, ctx),
    DocHorizontalRule() => _renderHorizontalRule(),
    DocImage() => _renderImage(el, ctx),
  };
}

String _renderHeading(DocHeading h, _DocxContext ctx) {
  final runs = _renderInlines(h.children, ctx);
  return '''
    <w:p>
      <w:pPr><w:pStyle w:val="Heading${h.level}"/></w:pPr>
      $runs
    </w:p>
''';
}

String _renderParagraph(DocParagraph p, _DocxContext ctx) {
  final runs = _renderInlines(p.children, ctx);
  return '    <w:p>$runs</w:p>\n';
}

String _renderCodeBlock(DocCodeBlock cb) {
  // Each line becomes a separate paragraph with the CodeBlock style.
  final lines = cb.code.split('\n');
  final buf = StringBuffer();
  for (final line in lines) {
    buf.writeln('''    <w:p>
      <w:pPr><w:pStyle w:val="CodeBlock"/></w:pPr>
      <w:r><w:t xml:space="preserve">${_esc(line)}</w:t></w:r>
    </w:p>''');
  }
  return buf.toString();
}

String _renderBlockQuote(DocBlockQuote bq, _DocxContext ctx) {
  // Render children with the BlockQuote paragraph style.
  final buf = StringBuffer();
  for (final child in bq.children) {
    if (child is DocParagraph) {
      final runs = _renderInlines(child.children, ctx);
      buf.writeln('''    <w:p>
      <w:pPr><w:pStyle w:val="BlockQuote"/></w:pPr>
      $runs
    </w:p>''');
    } else {
      buf.write(_renderBlock(child, ctx));
    }
  }
  return buf.toString();
}

String _renderOrderedList(DocOrderedList ol, _DocxContext ctx) {
  final buf = StringBuffer();
  var index = ol.startIndex;
  for (final item in ol.items) {
    buf.write(_renderListItem(item, '${index++}. ', ctx));
  }
  return buf.toString();
}

String _renderUnorderedList(DocUnorderedList ul, _DocxContext ctx) {
  final buf = StringBuffer();
  for (final item in ul.items) {
    buf.write(_renderListItem(item, '• ', ctx));
  }
  return buf.toString();
}

String _renderListItem(DocListItem item, String marker, _DocxContext ctx) {
  final buf = StringBuffer();
  for (var i = 0; i < item.children.length; i++) {
    final child = item.children[i];
    if (i == 0 && child is DocParagraph) {
      // Prepend the bullet/number marker to the first paragraph.
      final runs = _renderInlines(child.children, ctx);
      buf.writeln('''    <w:p>
      <w:pPr><w:pStyle w:val="ListParagraph"/></w:pPr>
      <w:r><w:t xml:space="preserve">${_esc(marker)}</w:t></w:r>$runs
    </w:p>''');
    } else {
      buf.write(_renderBlock(child, ctx));
    }
  }
  return buf.toString();
}

String _renderTable(DocTable table, _DocxContext ctx) {
  final buf = StringBuffer();
  buf.writeln('    <w:tbl>');
  buf.writeln('      <w:tblPr>'
      '<w:tblStyle w:val="TableGrid"/>'
      '<w:tblW w:w="0" w:type="auto"/>'
      '<w:tblLook w:val="04A0" w:firstRow="1" w:lastRow="0" '
      'w:firstColumn="1" w:lastColumn="0" w:noHBand="0" w:noVBand="1"/>'
      '</w:tblPr>');

  // Header row.
  if (table.headers.isNotEmpty) {
    buf.writeln('      <w:tr>');
    for (final cell in table.headers) {
      buf.writeln('        <w:tc>'
          '<w:tcPr><w:shd w:val="clear" w:color="auto" w:fill="D9E2F3"/></w:tcPr>'
          '<w:p><w:pPr><w:jc w:val="center"/></w:pPr>'
          '<w:r><w:rPr><w:b/></w:rPr>'
          '<w:t xml:space="preserve">${_esc(_inlinesToPlainText(cell.children))}</w:t>'
          '</w:r></w:p></w:tc>');
    }
    buf.writeln('      </w:tr>');
  }

  // Data rows.
  for (final row in table.rows) {
    buf.writeln('      <w:tr>');
    for (final cell in row) {
      buf.writeln('        <w:tc><w:p>${_renderInlines(cell.children, ctx)}</w:p></w:tc>');
    }
    buf.writeln('      </w:tr>');
  }

  buf.writeln('    </w:tbl>');
  return buf.toString();
}

String _renderHorizontalRule() {
  return '''    <w:p>
      <w:pPr>
        <w:pBdr>
          <w:bottom w:val="single" w:sz="6" w:space="1" w:color="auto"/>
        </w:pBdr>
      </w:pPr>
    </w:p>
''';
}

String _renderImage(DocImage image, _DocxContext ctx) {
  final entry = ctx.entryFor(image.src);
  if (entry == null) {
    // Image not resolved — insert a placeholder paragraph.
    return '''    <w:p>
      <w:r><w:rPr><w:i/><w:color w:val="999999"/></w:rPr>
      <w:t xml:space="preserve">[Image: ${_esc(image.alt.isNotEmpty ? image.alt : image.src)}]</w:t></w:r>
    </w:p>
''';
  }
  return '''    <w:p>
      <w:pPr><w:jc w:val="center"/></w:pPr>
      <w:r>
        <w:drawing>
          <wp:inline distT="0" distB="0" distL="0" distR="0">
            <wp:extent cx="${entry.widthEmu}" cy="${entry.heightEmu}"/>
            <wp:docPr id="${entry.rId.replaceAll('rId', '')}" name="${_esc(image.alt)}"/>
            <a:graphic>
              <a:graphicData uri="http://schemas.openxmlformats.org/drawingml/2006/picture">
                <pic:pic>
                  <pic:nvPicPr>
                    <pic:cNvPr id="0" name="${_esc(entry.filename)}"/>
                    <pic:cNvPicPr/>
                  </pic:nvPicPr>
                  <pic:blipFill>
                    <a:blip r:embed="${entry.rId}"/>
                    <a:stretch><a:fillRect/></a:stretch>
                  </pic:blipFill>
                  <pic:spPr>
                    <a:xfrm>
                      <a:off x="0" y="0"/>
                      <a:ext cx="${entry.widthEmu}" cy="${entry.heightEmu}"/>
                    </a:xfrm>
                    <a:prstGeom prst="rect"><a:avLst/></a:prstGeom>
                  </pic:spPr>
                </pic:pic>
              </a:graphicData>
            </a:graphic>
          </wp:inline>
        </w:drawing>
      </w:r>
    </w:p>
${image.alt.isNotEmpty ? '    <w:p><w:pPr><w:jc w:val="center"/></w:pPr><w:r><w:rPr><w:i/><w:sz w:val="20"/><w:szCs w:val="20"/><w:color w:val="666666"/></w:rPr><w:t xml:space="preserve">${_esc(image.alt)}</w:t></w:r></w:p>\n' : ''}''';
}

// ══════════════════════════════════════════════════════════════════════
//  Inline rendering — DocInline → <w:r> runs
// ══════════════════════════════════════════════════════════════════════

String _renderInlines(List<DocInline> inlines, _DocxContext ctx) {
  final buf = StringBuffer();
  for (final inline in inlines) {
    buf.write(_renderInline(inline, ctx));
  }
  return buf.toString();
}

String _renderInline(
  DocInline inline,
  _DocxContext ctx, {
  bool bold = false,
  bool italic = false,
}) {
  return switch (inline) {
    DocText() => _run(inline.text, bold: bold, italic: italic),
    DocBold() => inline.children
        .map((c) => _renderInline(c, ctx, bold: true, italic: italic))
        .join(),
    DocItalic() => inline.children
        .map((c) => _renderInline(c, ctx, bold: bold, italic: true))
        .join(),
    DocCode() =>
      '<w:r><w:rPr><w:rStyle w:val="InlineCode"/></w:rPr>'
          '<w:t xml:space="preserve">${_esc(inline.text)}</w:t></w:r>',
    DocLink() =>
      // Render link text with underline + blue colour (no external hyperlink rel).
      '<w:r><w:rPr><w:rStyle w:val="Hyperlink"/></w:rPr>'
          '<w:t xml:space="preserve">${_esc(_inlinesToPlainText(inline.children))}</w:t></w:r>',
    DocInlineImage() => _renderInlineImage(inline, ctx),
    DocLineBreak() => '<w:r><w:br/></w:r>',
  };
}

String _renderInlineImage(DocInlineImage img, _DocxContext ctx) {
  // Delegate to block-level image rendering if we have the binary.
  final entry = ctx.entryFor(img.src);
  if (entry == null) {
    return '<w:r><w:rPr><w:i/><w:color w:val="999999"/></w:rPr>'
        '<w:t xml:space="preserve">[Image: ${_esc(img.alt.isNotEmpty ? img.alt : img.src)}]</w:t></w:r>';
  }
  // Inline image within a run.
  return '''<w:r>
        <w:drawing>
          <wp:inline distT="0" distB="0" distL="0" distR="0">
            <wp:extent cx="${entry.widthEmu}" cy="${entry.heightEmu}"/>
            <wp:docPr id="${entry.rId.replaceAll('rId', '')}" name="${_esc(img.alt)}"/>
            <a:graphic>
              <a:graphicData uri="http://schemas.openxmlformats.org/drawingml/2006/picture">
                <pic:pic>
                  <pic:nvPicPr>
                    <pic:cNvPr id="0" name="${_esc(entry.filename)}"/>
                    <pic:cNvPicPr/>
                  </pic:nvPicPr>
                  <pic:blipFill>
                    <a:blip r:embed="${entry.rId}"/>
                    <a:stretch><a:fillRect/></a:stretch>
                  </pic:blipFill>
                  <pic:spPr>
                    <a:xfrm>
                      <a:off x="0" y="0"/>
                      <a:ext cx="${entry.widthEmu}" cy="${entry.heightEmu}"/>
                    </a:xfrm>
                    <a:prstGeom prst="rect"><a:avLst/></a:prstGeom>
                  </pic:spPr>
                </pic:pic>
              </a:graphicData>
            </a:graphic>
          </wp:inline>
        </w:drawing>
      </w:r>''';
}

/// Produce a single `<w:r>` text run with optional bold/italic formatting.
String _run(String text, {bool bold = false, bool italic = false}) {
  if (text.isEmpty) return '';
  final rPr = StringBuffer();
  if (bold || italic) {
    rPr.write('<w:rPr>');
    if (bold) rPr.write('<w:b/><w:bCs/>');
    if (italic) rPr.write('<w:i/><w:iCs/>');
    rPr.write('</w:rPr>');
  }
  return '<w:r>$rPr<w:t xml:space="preserve">${_esc(text)}</w:t></w:r>';
}

/// XML-escape text for safe embedding in OOXML.
String _esc(String s) => s
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;')
    .replaceAll("'", '&apos;');

/// Extract plain text from a list of inline elements (for table cells, links).
String _inlinesToPlainText(List<DocInline> inlines) {
  final buf = StringBuffer();
  for (final i in inlines) {
    switch (i) {
      case DocText():
        buf.write(i.text);
      case DocBold():
        buf.write(_inlinesToPlainText(i.children));
      case DocItalic():
        buf.write(_inlinesToPlainText(i.children));
      case DocCode():
        buf.write(i.text);
      case DocLink():
        buf.write(_inlinesToPlainText(i.children));
      case DocInlineImage():
        buf.write(i.alt);
      case DocLineBreak():
        buf.write('\n');
    }
  }
  return buf.toString();
}
