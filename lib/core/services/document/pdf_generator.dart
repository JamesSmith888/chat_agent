/// Generates PDF documents from [DocElement] IR using the `pdf` package.
///
/// CJK (Chinese/Japanese/Korean) text requires a font that covers the Unicode
/// CJK Unified Ideographs block.  This generator lazily downloads *Noto Sans SC*
/// (Simplified Chinese) from Google Fonts on first use and caches the font files
/// under the application support directory.  If the download fails the generator
/// falls back to the built-in Helvetica font (Latin-only) and returns a warning.
library;

import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'doc_elements.dart';

/// Multi-CDN waterfall URLs for Noto Sans SC fonts.
///
/// Each weight has a list of mirrors tried in order — jsDelivr has Chinese CDN
/// nodes and is the primary source; raw.githubusercontent.com and the original
/// GitHub URL serve as fallbacks.
const _regularFontUrls = [
  // jsDelivr — backed by multiple CDN providers, including domestic Chinese
  // nodes.  Most reliable for users in mainland China.
  'https://cdn.jsdelivr.net/gh/notofonts/noto-cjk@main/Sans/OTF/SimplifiedChinese/NotoSansSC-Regular.otf',
  // raw.githubusercontent.com — direct GitHub raw (updated org name).
  'https://raw.githubusercontent.com/notofonts/noto-cjk/main/Sans/OTF/SimplifiedChinese/NotoSansSC-Regular.otf',
  // Original URL (old org, may redirect).
  'https://github.com/googlefonts/noto-cjk/raw/main/Sans/OTF/SimplifiedChinese/NotoSansSC-Regular.otf',
];

const _boldFontUrls = [
  'https://cdn.jsdelivr.net/gh/notofonts/noto-cjk@main/Sans/OTF/SimplifiedChinese/NotoSansSC-Bold.otf',
  'https://raw.githubusercontent.com/notofonts/noto-cjk/main/Sans/OTF/SimplifiedChinese/NotoSansSC-Bold.otf',
  'https://github.com/googlefonts/noto-cjk/raw/main/Sans/OTF/SimplifiedChinese/NotoSansSC-Bold.otf',
];

/// Minimum acceptable font file size (1 MB).  Any download smaller than this
/// is almost certainly a Git LFS pointer, an HTML error page, or a corrupted
/// response — not a valid CJK font (~16 MB expected).
const _minFontBytes = 1024 * 1024;

/// Cached TTF font data — loaded once per process lifetime.
pw.Font? _regularFont;
pw.Font? _boldFont;

/// Timestamp of the last *failed* font load attempt.  A 60-second cooldown
/// prevents tight retry loops when all CDN mirrors are genuinely unreachable.
DateTime? _lastFontFailure;

/// Generate a PDF document as raw bytes.
///
/// [elements] — the document IR (from [parseMarkdown]).
/// [images]   — resolved image binaries keyed by their original source URI.
///
/// Returns a tuple of `(pdfBytes, warning)`.  The warning is non-null if CJK
/// font loading failed (PDF is still generated but Chinese text may render as
/// boxes).
Future<(Uint8List, String?)> generatePdf(
  List<DocElement> elements,
  Map<String, Uint8List> images,
) async {
  String? warning;

  // Attempt to load CJK fonts (retry allowed after cooldown).
  if (_regularFont == null) {
    final now = DateTime.now();
    final canRetry = _lastFontFailure == null ||
        now.difference(_lastFontFailure!) > const Duration(seconds: 60);
    if (canRetry) {
      try {
        final (regular, bold) = await _loadCjkFonts();
        _regularFont = regular;
        _boldFont = bold;
        _lastFontFailure = null; // success — clear cooldown
      } catch (e) {
        debugPrint('[PdfGenerator] CJK font load failed: $e');
        _lastFontFailure = now;
        warning =
            'Chinese font loading failed — CJK characters may not render correctly. '
            'Please check your network connection and retry.';
      }
    }
  }

  if (_regularFont == null) {
    warning ??=
        'Chinese font not available — CJK characters may not render correctly.';
  }

  final baseStyle = pw.TextStyle(
    font: _regularFont,
    fontBold: _boldFont,
    fontSize: 12,
    lineSpacing: 6,
  );

  final pdf = pw.Document(
    theme: pw.ThemeData(
      defaultTextStyle: baseStyle,
      paragraphStyle: baseStyle.copyWith(lineSpacing: 4),
      header0: baseStyle.copyWith(
        fontSize: 26,
        fontWeight: pw.FontWeight.bold,
        color: PdfColor.fromHex('#2F5496'),
      ),
      header1: baseStyle.copyWith(
        fontSize: 22,
        fontWeight: pw.FontWeight.bold,
        color: PdfColor.fromHex('#2F5496'),
      ),
      header2: baseStyle.copyWith(
        fontSize: 18,
        fontWeight: pw.FontWeight.bold,
        color: PdfColor.fromHex('#2F5496'),
      ),
      header3: baseStyle.copyWith(
        fontSize: 15,
        fontWeight: pw.FontWeight.bold,
        color: PdfColor.fromHex('#2F5496'),
      ),
      header4: baseStyle.copyWith(
        fontSize: 13,
        fontWeight: pw.FontWeight.bold,
        color: PdfColor.fromHex('#2F5496'),
      ),
      header5: baseStyle.copyWith(
        fontSize: 12,
        fontWeight: pw.FontWeight.bold,
        color: PdfColor.fromHex('#2F5496'),
      ),
      bulletStyle: baseStyle,
      tableHeader: baseStyle.copyWith(fontWeight: pw.FontWeight.bold),
    ),
  );

  final widgets = <pw.Widget>[];
  for (final el in elements) {
    final w = _renderBlock(el, images, baseStyle);
    if (w != null) widgets.add(w);
  }

  pdf.addPage(pw.MultiPage(
    pageFormat: PdfPageFormat.a4,
    margin: const pw.EdgeInsets.all(56), // ~2 cm
    build: (_) => widgets,
  ));

  final bytes = await pdf.save();
  return (Uint8List.fromList(bytes), warning);
}

// ══════════════════════════════════════════════════════════════════════
//  Block rendering
// ══════════════════════════════════════════════════════════════════════

pw.Widget? _renderBlock(
  DocElement el,
  Map<String, Uint8List> images,
  pw.TextStyle baseStyle,
) {
  return switch (el) {
    DocHeading() => _heading(el, baseStyle),
    DocParagraph() => _paragraph(el, images, baseStyle),
    DocCodeBlock() => _codeBlock(el, baseStyle),
    DocBlockQuote() => _blockQuote(el, images, baseStyle),
    DocOrderedList() => _orderedList(el, images, baseStyle),
    DocUnorderedList() => _unorderedList(el, images, baseStyle),
    DocTable() => _table(el, baseStyle),
    DocHorizontalRule() => pw.Divider(thickness: 0.5),
    DocImage() => _image(el, images, baseStyle),
  };
}

pw.Widget _heading(DocHeading h, pw.TextStyle baseStyle) {
  final sizes = [26.0, 22.0, 18.0, 15.0, 13.0, 12.0];
  final size = sizes[(h.level - 1).clamp(0, 5)];
  final style = baseStyle.copyWith(
    fontSize: size,
    fontWeight: pw.FontWeight.bold,
    color: PdfColor.fromHex('#2F5496'),
  );
  return pw.Padding(
    padding: const pw.EdgeInsets.only(top: 12, bottom: 6),
    child: pw.RichText(
      text: pw.TextSpan(
        children: _buildSpans(h.children, style),
        style: style,
      ),
    ),
  );
}

pw.Widget _paragraph(
  DocParagraph p,
  Map<String, Uint8List> images,
  pw.TextStyle baseStyle,
) {
  // Check if the paragraph contains an inline image — if so render image.
  for (final inline in p.children) {
    if (inline is DocInlineImage) {
      final imgBytes = images[inline.src];
      if (imgBytes != null) {
        return _imageWidget(imgBytes, inline.alt, baseStyle);
      }
    }
  }

  return pw.Padding(
    padding: const pw.EdgeInsets.only(bottom: 8),
    child: pw.RichText(
      text: pw.TextSpan(
        children: _buildSpans(p.children, baseStyle),
        style: baseStyle,
      ),
    ),
  );
}

pw.Widget _codeBlock(DocCodeBlock cb, pw.TextStyle baseStyle) {
  final codeStyle = baseStyle.copyWith(
    font: pw.Font.courier(),
    fontBold: pw.Font.courierBold(),
    fontSize: 9,
  );
  return pw.Padding(
    padding: const pw.EdgeInsets.only(bottom: 8),
    child: pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        color: PdfColor.fromHex('#F2F2F2'),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
      ),
      child: pw.Text(cb.code, style: codeStyle),
    ),
  );
}

pw.Widget _blockQuote(
  DocBlockQuote bq,
  Map<String, Uint8List> images,
  pw.TextStyle baseStyle,
) {
  final children = <pw.Widget>[];
  for (final child in bq.children) {
    final w = _renderBlock(child, images, baseStyle);
    if (w != null) children.add(w);
  }
  return pw.Padding(
    padding: const pw.EdgeInsets.only(bottom: 8),
    child: pw.Container(
      padding: const pw.EdgeInsets.only(left: 12, top: 4, bottom: 4),
      decoration: const pw.BoxDecoration(
        border: pw.Border(
          left: pw.BorderSide(
            color: PdfColors.grey400,
            width: 3,
          ),
        ),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: children,
      ),
    ),
  );
}

pw.Widget _orderedList(
  DocOrderedList ol,
  Map<String, Uint8List> images,
  pw.TextStyle baseStyle,
) {
  final children = <pw.Widget>[];
  var idx = ol.startIndex;
  for (final item in ol.items) {
    children.add(_listItem(item, '${idx++}. ', images, baseStyle));
  }
  return pw.Padding(
    padding: const pw.EdgeInsets.only(bottom: 8, left: 16),
    child: pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: children,
    ),
  );
}

pw.Widget _unorderedList(
  DocUnorderedList ul,
  Map<String, Uint8List> images,
  pw.TextStyle baseStyle,
) {
  final children = <pw.Widget>[];
  for (final item in ul.items) {
    children.add(_listItem(item, '• ', images, baseStyle));
  }
  return pw.Padding(
    padding: const pw.EdgeInsets.only(bottom: 8, left: 16),
    child: pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: children,
    ),
  );
}

pw.Widget _listItem(
  DocListItem item,
  String marker,
  Map<String, Uint8List> images,
  pw.TextStyle baseStyle,
) {
  // First child is typically a paragraph — prepend the marker.
  final children = <pw.Widget>[];
  for (var i = 0; i < item.children.length; i++) {
    final child = item.children[i];
    if (i == 0 && child is DocParagraph) {
      children.add(pw.Padding(
        padding: const pw.EdgeInsets.only(bottom: 4),
        child: pw.RichText(
          text: pw.TextSpan(
            children: [
              pw.TextSpan(text: marker, style: baseStyle),
              ...(_buildSpans(child.children, baseStyle)),
            ],
            style: baseStyle,
          ),
        ),
      ));
    } else {
      final w = _renderBlock(child, images, baseStyle);
      if (w != null) children.add(w);
    }
  }
  return pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: children,
  );
}

pw.Widget _table(DocTable table, pw.TextStyle baseStyle) {
  final headerTexts = table.headers
      .map((c) => _inlinesToPlainText(c.children))
      .toList();
  final dataRows = table.rows
      .map((row) => row.map((c) => _inlinesToPlainText(c.children)).toList())
      .toList();

  return pw.Padding(
    padding: const pw.EdgeInsets.only(bottom: 8),
    child: pw.TableHelper.fromTextArray(
      headers: headerTexts,
      data: dataRows,
      headerStyle: baseStyle.copyWith(fontWeight: pw.FontWeight.bold),
      cellStyle: baseStyle,
      headerDecoration: const pw.BoxDecoration(color: PdfColors.grey200),
      border: pw.TableBorder.all(color: PdfColors.grey400),
      cellPadding: const pw.EdgeInsets.all(5),
    ),
  );
}

pw.Widget _image(
  DocImage image,
  Map<String, Uint8List> images,
  pw.TextStyle baseStyle,
) {
  final bytes = images[image.src];
  if (bytes == null) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 8),
      child: pw.Text(
        '[Image: ${image.alt.isNotEmpty ? image.alt : image.src}]',
        style: baseStyle.copyWith(
          color: PdfColors.grey500,
          fontStyle: pw.FontStyle.italic,
        ),
      ),
    );
  }
  return _imageWidget(bytes, image.alt, baseStyle);
}

pw.Widget _imageWidget(
  Uint8List bytes,
  String alt,
  pw.TextStyle baseStyle,
) {
  final pdfImage = pw.MemoryImage(bytes);
  return pw.Padding(
    padding: const pw.EdgeInsets.only(top: 8, bottom: 8),
    child: pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.center,
      children: [
        pw.Center(
          child: pw.Image(pdfImage, width: 400, fit: pw.BoxFit.contain),
        ),
        if (alt.isNotEmpty)
          pw.Padding(
            padding: const pw.EdgeInsets.only(top: 4),
            child: pw.Text(
              alt,
              style: baseStyle.copyWith(
                fontSize: 10,
                color: PdfColors.grey600,
                fontStyle: pw.FontStyle.italic,
              ),
              textAlign: pw.TextAlign.center,
            ),
          ),
      ],
    ),
  );
}

// ══════════════════════════════════════════════════════════════════════
//  Inline → TextSpan conversion
// ══════════════════════════════════════════════════════════════════════

List<pw.InlineSpan> _buildSpans(
  List<DocInline> inlines,
  pw.TextStyle baseStyle,
) {
  final spans = <pw.InlineSpan>[];
  for (final inline in inlines) {
    _addSpan(spans, inline, baseStyle);
  }
  return spans;
}

void _addSpan(
  List<pw.InlineSpan> spans,
  DocInline inline,
  pw.TextStyle baseStyle,
) {
  switch (inline) {
    case DocText():
      spans.add(pw.TextSpan(text: inline.text, style: baseStyle));
    case DocBold():
      final boldStyle = baseStyle.copyWith(fontWeight: pw.FontWeight.bold);
      for (final child in inline.children) {
        _addSpan(spans, child, boldStyle);
      }
    case DocItalic():
      final italicStyle = baseStyle.copyWith(fontStyle: pw.FontStyle.italic);
      for (final child in inline.children) {
        _addSpan(spans, child, italicStyle);
      }
    case DocCode():
      spans.add(pw.TextSpan(
        text: inline.text,
        style: baseStyle.copyWith(
          font: pw.Font.courier(),
          fontSize: (baseStyle.fontSize ?? 12) - 1,
        ),
      ));
    case DocLink():
      // Render as blue underlined text.
      final linkStyle = baseStyle.copyWith(
        color: PdfColor.fromHex('#0563C1'),
        decoration: pw.TextDecoration.underline,
      );
      for (final child in inline.children) {
        _addSpan(spans, child, linkStyle);
      }
    case DocInlineImage():
      // Inline images become placeholder text in spans context.
      spans.add(pw.TextSpan(
        text: '[${inline.alt}]',
        style: baseStyle.copyWith(
          color: PdfColors.grey500,
          fontStyle: pw.FontStyle.italic,
        ),
      ));
    case DocLineBreak():
      spans.add(pw.TextSpan(text: '\n', style: baseStyle));
  }
}

/// Extract plain text from inline elements.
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

// ══════════════════════════════════════════════════════════════════════
//  CJK font loading
// ══════════════════════════════════════════════════════════════════════

/// Download or load cached Noto Sans SC fonts.
///
/// Files are stored under `<appSupportDir>/fonts/NotoSansSC-Regular.otf` etc.
/// If a cached file exists but is suspiciously small (< [_minFontBytes]) it is
/// considered a corrupt download and re-fetched.
Future<(pw.Font, pw.Font)> _loadCjkFonts() async {
  final dir = await getApplicationSupportDirectory();
  final fontsDir = Directory(p.join(dir.path, 'fonts'));
  if (!fontsDir.existsSync()) {
    fontsDir.createSync(recursive: true);
  }

  final regularFile = File(p.join(fontsDir.path, 'NotoSansSC-Regular.otf'));
  final boldFile = File(p.join(fontsDir.path, 'NotoSansSC-Bold.otf'));

  // Download if not cached (or cached file is too small / corrupt).
  if (!regularFile.existsSync() || regularFile.lengthSync() < _minFontBytes) {
    debugPrint('[PdfGenerator] Downloading Noto Sans SC Regular...');
    await _downloadFontWithFallback(_regularFontUrls, regularFile);
  }
  if (!boldFile.existsSync() || boldFile.lengthSync() < _minFontBytes) {
    debugPrint('[PdfGenerator] Downloading Noto Sans SC Bold...');
    await _downloadFontWithFallback(_boldFontUrls, boldFile);
  }

  final regularBytes = await regularFile.readAsBytes();
  final boldBytes = await boldFile.readAsBytes();

  return (
    pw.Font.ttf(regularBytes.buffer.asByteData()),
    pw.Font.ttf(boldBytes.buffer.asByteData()),
  );
}

/// Try downloading a font from a list of mirror URLs in order.
///
/// The first mirror that returns a response larger than [_minFontBytes] wins.
/// If all mirrors fail, the last exception is re-thrown.
Future<void> _downloadFontWithFallback(
  List<String> urls,
  File target,
) async {
  Object? lastError;
  for (final url in urls) {
    try {
      await _downloadFont(url, target);
      // Validate: a real CJK font is at least ~5 MB.
      if (target.existsSync() && target.lengthSync() >= _minFontBytes) {
        return; // success
      }
      // Downloaded file is too small — likely a Git LFS pointer or error page.
      debugPrint(
        '[PdfGenerator] Download from $url succeeded but file is too small '
        '(${target.lengthSync()} bytes) — trying next mirror.',
      );
      target.deleteSync();
    } catch (e) {
      debugPrint('[PdfGenerator] Mirror failed ($url): $e');
      lastError = e;
      // Clean up partial download.
      if (target.existsSync()) target.deleteSync();
    }
  }
  throw lastError ?? Exception('All font download mirrors failed');
}

Future<void> _downloadFont(String url, File target) async {
  final dio = Dio(BaseOptions(
    connectTimeout: const Duration(seconds: 30),
    receiveTimeout: const Duration(seconds: 120),
    responseType: ResponseType.bytes,
    followRedirects: true,
    maxRedirects: 5,
    headers: {
      // Some CDNs return different content (or block) requests without a
      // recognizable User-Agent.
      'User-Agent': 'ChatAgent/1.0 (Flutter; font-download)',
    },
  ));

  try {
    final response = await dio.get<List<int>>(url);
    if (response.data == null || response.data!.isEmpty) {
      throw Exception('Empty response from $url');
    }
    await target.writeAsBytes(response.data!, flush: true);
    debugPrint(
      '[PdfGenerator] Font downloaded: ${target.path} '
      '(${(response.data!.length / 1024 / 1024).toStringAsFixed(1)} MB)',
    );
  } finally {
    dio.close(force: true);
  }
}
