/// Pre-built Office Open XML (OOXML) style definitions for the DOCX generator.
///
/// These constants produce a `word/styles.xml` document that defines heading,
/// body, code-block, block-quote, and table styles with sensible defaults for
/// CJK + Latin mixed-language documents.  The values follow the ECMA-376
/// standard and are tested against Microsoft Word 2021, LibreOffice 7+, and
/// WPS Office 2024.
library;

/// OOXML namespace shorthand used throughout the generator.
const nsW = 'http://schemas.openxmlformats.org/wordprocessingml/2006/main';
const nsR = 'http://schemas.openxmlformats.org/officeDocument/2006/relationships';
const nsA = 'http://schemas.openxmlformats.org/drawingml/2006/main';
const nsWp = 'http://schemas.openxmlformats.org/drawingml/2006/wordprocessingDrawing';
const nsPic = 'http://schemas.openxmlformats.org/drawingml/2006/picture';
const nsRelDoc = 'http://schemas.openxmlformats.org/officeDocument/2006/relationships';
const nsContentTypes = 'http://schemas.openxmlformats.org/package/2006/content-types';
const nsRels = 'http://schemas.openxmlformats.org/package/2006/relationships';

/// Default font names.
const defaultLatinFont = 'Calibri';
const defaultEastAsiaFont = 'Microsoft YaHei';
const codeFont = 'Courier New';

/// Half-point sizes for heading levels (Word measures font size in half-points).
const headingSizesHp = [52, 36, 28, 24, 22, 20]; // H1=26pt … H6=10pt

/// Body text size in half-points (12pt = 24 half-points).
const bodySizeHp = 24;

/// Line spacing: 1.5× (in 240ths of a line — 360 = 1.5×).
const lineSpacing240 = 360;

/// Generate the complete `word/styles.xml` content.
String buildStylesXml() {
  return '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<w:styles xmlns:w="$nsW">
  <w:docDefaults>
    <w:rPrDefault>
      <w:rPr>
        <w:rFonts w:ascii="$defaultLatinFont" w:eastAsia="$defaultEastAsiaFont"
                  w:hAnsi="$defaultLatinFont" w:cs="$defaultLatinFont"/>
        <w:sz w:val="$bodySizeHp"/>
        <w:szCs w:val="$bodySizeHp"/>
        <w:lang w:val="en-US" w:eastAsia="zh-CN"/>
      </w:rPr>
    </w:rPrDefault>
    <w:pPrDefault>
      <w:pPr>
        <w:spacing w:line="$lineSpacing240" w:lineRule="auto" w:after="160"/>
      </w:pPr>
    </w:pPrDefault>
  </w:docDefaults>

  <!-- Normal (body text) -->
  <w:style w:type="paragraph" w:styleId="Normal" w:default="1">
    <w:name w:val="Normal"/>
    <w:qFormat/>
  </w:style>

${_headingStyles()}

  <!-- Code Block -->
  <w:style w:type="paragraph" w:styleId="CodeBlock">
    <w:name w:val="Code Block"/>
    <w:basedOn w:val="Normal"/>
    <w:pPr>
      <w:shd w:val="clear" w:color="auto" w:fill="F2F2F2"/>
      <w:spacing w:before="120" w:after="120" w:line="240" w:lineRule="auto"/>
      <w:ind w:left="360"/>
    </w:pPr>
    <w:rPr>
      <w:rFonts w:ascii="$codeFont" w:eastAsia="$defaultEastAsiaFont"
                w:hAnsi="$codeFont" w:cs="$codeFont"/>
      <w:sz w:val="20"/>
      <w:szCs w:val="20"/>
    </w:rPr>
  </w:style>

  <!-- Block Quote -->
  <w:style w:type="paragraph" w:styleId="BlockQuote">
    <w:name w:val="Block Quote"/>
    <w:basedOn w:val="Normal"/>
    <w:pPr>
      <w:pBdr>
        <w:left w:val="single" w:sz="18" w:space="8" w:color="BFBFBF"/>
      </w:pBdr>
      <w:ind w:left="480"/>
      <w:spacing w:before="120" w:after="120"/>
    </w:pPr>
    <w:rPr>
      <w:color w:val="595959"/>
      <w:i/>
    </w:rPr>
  </w:style>

  <!-- Inline Code -->
  <w:style w:type="character" w:styleId="InlineCode">
    <w:name w:val="Inline Code"/>
    <w:rPr>
      <w:rFonts w:ascii="$codeFont" w:hAnsi="$codeFont" w:cs="$codeFont"/>
      <w:sz w:val="20"/>
      <w:szCs w:val="20"/>
      <w:shd w:val="clear" w:color="auto" w:fill="F2F2F2"/>
    </w:rPr>
  </w:style>

  <!-- Hyperlink -->
  <w:style w:type="character" w:styleId="Hyperlink">
    <w:name w:val="Hyperlink"/>
    <w:rPr>
      <w:color w:val="0563C1"/>
      <w:u w:val="single"/>
    </w:rPr>
  </w:style>

  <!-- Table Grid -->
  <w:style w:type="table" w:styleId="TableGrid">
    <w:name w:val="Table Grid"/>
    <w:tblPr>
      <w:tblBorders>
        <w:top w:val="single" w:sz="4" w:space="0" w:color="auto"/>
        <w:left w:val="single" w:sz="4" w:space="0" w:color="auto"/>
        <w:bottom w:val="single" w:sz="4" w:space="0" w:color="auto"/>
        <w:right w:val="single" w:sz="4" w:space="0" w:color="auto"/>
        <w:insideH w:val="single" w:sz="4" w:space="0" w:color="auto"/>
        <w:insideV w:val="single" w:sz="4" w:space="0" w:color="auto"/>
      </w:tblBorders>
    </w:tblPr>
  </w:style>

  <!-- List Paragraph -->
  <w:style w:type="paragraph" w:styleId="ListParagraph">
    <w:name w:val="List Paragraph"/>
    <w:basedOn w:val="Normal"/>
    <w:pPr>
      <w:ind w:left="720"/>
    </w:pPr>
  </w:style>
</w:styles>''';
}

String _headingStyles() {
  final buf = StringBuffer();
  for (var i = 1; i <= 6; i++) {
    final sizeHp = headingSizesHp[i - 1];
    buf.writeln('''
  <w:style w:type="paragraph" w:styleId="Heading$i">
    <w:name w:val="heading $i"/>
    <w:basedOn w:val="Normal"/>
    <w:next w:val="Normal"/>
    <w:qFormat/>
    <w:pPr>
      <w:keepNext/>
      <w:keepLines/>
      <w:spacing w:before="240" w:after="120"/>
      <w:outlineLvl w:val="${i - 1}"/>
    </w:pPr>
    <w:rPr>
      <w:b/>
      <w:bCs/>
      <w:sz w:val="$sizeHp"/>
      <w:szCs w:val="$sizeHp"/>
      <w:color w:val="2F5496"/>
    </w:rPr>
  </w:style>''');
  }
  return buf.toString();
}

/// `word/settings.xml` — minimal document settings.
String buildSettingsXml() {
  return '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<w:settings xmlns:w="$nsW">
  <w:defaultTabStop w:val="720"/>
  <w:characterSpacingControl w:val="doNotCompress"/>
  <w:compat>
    <w:useFELayout/>
  </w:compat>
</w:settings>''';
}

/// `word/fontTable.xml` — declares fonts referenced by the document.
String buildFontTableXml() {
  return '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<w:fonts xmlns:w="$nsW">
  <w:font w:name="$defaultLatinFont">
    <w:panose1 w:val="020F0502020204030204"/>
    <w:charset w:val="00"/>
    <w:family w:val="swiss"/>
    <w:pitch w:val="variable"/>
  </w:font>
  <w:font w:name="$defaultEastAsiaFont">
    <w:panose1 w:val="020B0503020204020204"/>
    <w:charset w:val="86"/>
    <w:family w:val="swiss"/>
    <w:pitch w:val="variable"/>
  </w:font>
  <w:font w:name="$codeFont">
    <w:panose1 w:val="02070309020205020404"/>
    <w:charset w:val="00"/>
    <w:family w:val="modern"/>
    <w:pitch w:val="fixed"/>
  </w:font>
</w:fonts>''';
}

/// MIME type mapping for image file extensions embedded in the DOCX.
String mimeForExtension(String ext) {
  return switch (ext.toLowerCase()) {
    '.jpg' || '.jpeg' => 'image/jpeg',
    '.png' => 'image/png',
    '.gif' => 'image/gif',
    '.webp' => 'image/webp',
    '.bmp' => 'image/bmp',
    '.svg' => 'image/svg+xml',
    _ => 'application/octet-stream',
  };
}
