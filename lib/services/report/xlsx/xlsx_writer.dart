import 'dart:typed_data';

import 'zip_writer.dart';

enum XlsxAlign { left, center, right }

/// Aspectul unei celule.
class XlsxStyle {
  const XlsxStyle({
    this.bold = false,
    this.italic = false,
    this.fontSize = 11,
    this.fontColor,
    this.fill,
    this.border = false,
    this.align,
    this.wrap = false,
    this.numFmt,
  });

  final bool bold;
  final bool italic;
  final double fontSize;

  /// Culoare text, ca "RRGGBB".
  final String? fontColor;

  /// Culoare de fundal, ca "RRGGBB".
  final String? fill;
  final bool border;
  final XlsxAlign? align;
  final bool wrap;

  /// Cod de format numeric (de exemplu "0.00" sau "hh:mm:ss").
  final String? numFmt;

  String get key =>
      '$bold|$italic|$fontSize|$fontColor|$fill|$border|${align?.name}|$wrap|$numFmt';
}

class _Cell {
  const _Cell(this.value, this.style);

  final Object? value;
  final XlsxStyle style;
}

class _Merge {
  const _Merge(this.r1, this.c1, this.r2, this.c2);

  final int r1;
  final int c1;
  final int r2;
  final int c2;
}

/// O foaie de calcul. Randurile si coloanele se numeroteaza de la 0.
class XlsxSheet {
  XlsxSheet(String name) : name = _safeName(name);

  final String name;
  final Map<int, Map<int, _Cell>> _cells = <int, Map<int, _Cell>>{};
  final List<_Merge> _merges = <_Merge>[];
  final Map<int, double> _columnWidths = <int, double>{};
  final Map<int, double> _rowHeights = <int, double>{};

  /// Numarul de randuri blocate sus (antetul tabelului).
  int freezeRows = 0;
  bool landscape = false;
  bool fitToWidth = false;
  bool showGridLines = true;

  static String _safeName(String name) {
    final cleaned = name.replaceAll(RegExp(r'[\[\]:*?/\\]'), ' ').trim();
    final result = cleaned.isEmpty ? 'Foaie' : cleaned;
    return result.length > 31 ? result.substring(0, 31) : result;
  }

  /// [value] poate fi String, int, double sau null (celula doar cu stil).
  void set(
    int row,
    int col,
    Object? value, {
    XlsxStyle style = const XlsxStyle(),
  }) {
    _cells.putIfAbsent(row, () => <int, _Cell>{})[col] = _Cell(value, style);
  }

  /// Uneste celulele si aplica stilul pe tot intervalul.
  void merge(
    int r1,
    int c1,
    int r2,
    int c2, {
    Object? value,
    XlsxStyle style = const XlsxStyle(),
  }) {
    for (var r = r1; r <= r2; r++) {
      for (var c = c1; c <= c2; c++) {
        set(r, c, (r == r1 && c == c1) ? value : null, style: style);
      }
    }
    _merges.add(_Merge(r1, c1, r2, c2));
  }

  void setColumnWidth(int col, double width) => _columnWidths[col] = width;

  void setRowHeight(int row, double height) => _rowHeights[row] = height;
}

/// Generator minimal de fisiere .xlsx (Office Open XML), fara dependente externe.
class XlsxWorkbook {
  final List<XlsxSheet> sheets = <XlsxSheet>[];

  XlsxSheet addSheet(String name) {
    final sheet = XlsxSheet(name);
    sheets.add(sheet);
    return sheet;
  }

  Uint8List build() {
    if (sheets.isEmpty) addSheet('Foaie1');
    final styles = _StyleRegistry();
    final sheetXml = <String>[for (final s in sheets) _sheetXml(s, styles)];

    final zip = ZipWriter();
    zip.addString('[Content_Types].xml', _contentTypes());
    zip.addString('_rels/.rels', _rootRels());
    zip.addString('xl/workbook.xml', _workbook());
    zip.addString('xl/_rels/workbook.xml.rels', _workbookRels());
    zip.addString('xl/styles.xml', styles.toXml());
    for (var i = 0; i < sheetXml.length; i++) {
      zip.addString('xl/worksheets/sheet${i + 1}.xml', sheetXml[i]);
    }
    return zip.build();
  }

  static const String _header =
      '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>\n';
  static const String _ns =
      'http://schemas.openxmlformats.org/spreadsheetml/2006/main';
  static const String _rel =
      'http://schemas.openxmlformats.org/officeDocument/2006/relationships';

  String _contentTypes() {
    final b = StringBuffer(_header)
      ..write(
        '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">',
      )
      ..write(
        '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>',
      )
      ..write('<Default Extension="xml" ContentType="application/xml"/>')
      ..write(
        '<Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>',
      )
      ..write(
        '<Override PartName="/xl/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.styles+xml"/>',
      );
    for (var i = 0; i < sheets.length; i++) {
      b.write(
        '<Override PartName="/xl/worksheets/sheet${i + 1}.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>',
      );
    }
    b.write('</Types>');
    return b.toString();
  }

  String _rootRels() {
    return '$_header<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
        '<Relationship Id="rId1" Type="$_rel/officeDocument" Target="xl/workbook.xml"/>'
        '</Relationships>';
  }

  String _workbook() {
    final b = StringBuffer(_header)
      ..write('<workbook xmlns="$_ns" xmlns:r="$_rel">')
      ..write('<bookViews><workbookView/></bookViews><sheets>');
    for (var i = 0; i < sheets.length; i++) {
      b.write(
        '<sheet name="${_esc(sheets[i].name)}" sheetId="${i + 1}" r:id="rId${i + 1}"/>',
      );
    }
    b.write('</sheets></workbook>');
    return b.toString();
  }

  String _workbookRels() {
    final b = StringBuffer(_header)
      ..write(
        '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">',
      );
    for (var i = 0; i < sheets.length; i++) {
      b.write(
        '<Relationship Id="rId${i + 1}" Type="$_rel/worksheet" Target="worksheets/sheet${i + 1}.xml"/>',
      );
    }
    b.write(
      '<Relationship Id="rId${sheets.length + 1}" Type="$_rel/styles" Target="styles.xml"/>',
    );
    b.write('</Relationships>');
    return b.toString();
  }

  String _sheetXml(XlsxSheet sheet, _StyleRegistry styles) {
    var maxRow = 0;
    var maxCol = 0;
    for (final r in sheet._cells.keys) {
      if (r > maxRow) maxRow = r;
      for (final c in sheet._cells[r]!.keys) {
        if (c > maxCol) maxCol = c;
      }
    }

    final b = StringBuffer(_header)..write('<worksheet xmlns="$_ns">');
    if (sheet.fitToWidth) {
      b.write('<sheetPr><pageSetUpPr fitToPage="1"/></sheetPr>');
    }
    b.write('<dimension ref="A1:${_ref(maxRow, maxCol)}"/>');

    b.write('<sheetViews><sheetView workbookViewId="0"');
    if (!sheet.showGridLines) b.write(' showGridLines="0"');
    b.write('>');
    if (sheet.freezeRows > 0) {
      b.write(
        '<pane ySplit="${sheet.freezeRows}" topLeftCell="A${sheet.freezeRows + 1}" activePane="bottomLeft" state="frozen"/>',
      );
      b.write('<selection pane="bottomLeft"/>');
    }
    b.write('</sheetView></sheetViews>');
    b.write('<sheetFormatPr defaultRowHeight="15"/>');

    if (sheet._columnWidths.isNotEmpty) {
      b.write('<cols>');
      final cols = sheet._columnWidths.keys.toList()..sort();
      for (final c in cols) {
        b.write(
          '<col min="${c + 1}" max="${c + 1}" width="${sheet._columnWidths[c]}" customWidth="1"/>',
        );
      }
      b.write('</cols>');
    }

    b.write('<sheetData>');
    final rows = sheet._cells.keys.toList()..sort();
    for (final r in rows) {
      final height = sheet._rowHeights[r];
      b.write('<row r="${r + 1}"');
      if (height != null) b.write(' ht="$height" customHeight="1"');
      b.write('>');
      final cells = sheet._cells[r]!;
      final cols = cells.keys.toList()..sort();
      for (final c in cols) {
        final cell = cells[c]!;
        final ref = _ref(r, c);
        final s = styles.indexOf(cell.style);
        final styleAttr = s == 0 ? '' : ' s="$s"';
        final v = cell.value;
        if (v == null) {
          b.write('<c r="$ref"$styleAttr/>');
        } else if (v is num) {
          if (v is double && (v.isNaN || v.isInfinite)) {
            b.write('<c r="$ref"$styleAttr/>');
          } else {
            b.write('<c r="$ref"$styleAttr><v>$v</v></c>');
          }
        } else {
          b.write(
            '<c r="$ref"$styleAttr t="inlineStr"><is><t xml:space="preserve">${_esc(v.toString())}</t></is></c>',
          );
        }
      }
      b.write('</row>');
    }
    b.write('</sheetData>');

    if (sheet._merges.isNotEmpty) {
      b.write('<mergeCells count="${sheet._merges.length}">');
      for (final m in sheet._merges) {
        b.write('<mergeCell ref="${_ref(m.r1, m.c1)}:${_ref(m.r2, m.c2)}"/>');
      }
      b.write('</mergeCells>');
    }

    b.write(
      '<pageMargins left="0.4" right="0.4" top="0.5" bottom="0.5" header="0.3" footer="0.3"/>',
    );
    if (sheet.landscape || sheet.fitToWidth) {
      b.write('<pageSetup paperSize="9"');
      if (sheet.landscape) b.write(' orientation="landscape"');
      if (sheet.fitToWidth) b.write(' fitToWidth="1" fitToHeight="0"');
      b.write('/>');
    }
    b.write('</worksheet>');
    return b.toString();
  }

  static String _ref(int row, int col) => '${_colLetters(col)}${row + 1}';

  static String _colLetters(int col) {
    var n = col + 1;
    final letters = StringBuffer();
    final reversed = <String>[];
    while (n > 0) {
      final rem = (n - 1) % 26;
      reversed.add(String.fromCharCode(65 + rem));
      n = (n - 1) ~/ 26;
    }
    for (final l in reversed.reversed) {
      letters.write(l);
    }
    return letters.toString();
  }

  /// Escapare XML si eliminarea caracterelor de control interzise.
  static String _esc(String text) {
    final b = StringBuffer();
    for (final unit in text.runes) {
      if (unit == 0x9 ||
          unit == 0xA ||
          unit == 0xD ||
          (unit >= 0x20 && unit <= 0xD7FF) ||
          (unit >= 0xE000 && unit <= 0xFFFD) ||
          (unit >= 0x10000 && unit <= 0x10FFFF)) {
        switch (unit) {
          case 0x26:
            b.write('&amp;');
          case 0x3C:
            b.write('&lt;');
          case 0x3E:
            b.write('&gt;');
          case 0x22:
            b.write('&quot;');
          default:
            b.writeCharCode(unit);
        }
      }
    }
    return b.toString();
  }
}

/// Aduna stilurile folosite si produce styles.xml.
class _StyleRegistry {
  final List<String> _fonts = <String>[
    '<font><sz val="11"/><name val="Calibri"/><family val="2"/></font>',
  ];
  final List<String> _fills = <String>[
    '<fill><patternFill patternType="none"/></fill>',
    '<fill><patternFill patternType="gray125"/></fill>',
  ];
  final List<String> _borders = <String>[
    '<border><left/><right/><top/><bottom/><diagonal/></border>',
  ];
  final Map<String, int> _numFmts = <String, int>{};
  final List<String> _xfs = <String>[
    '<xf numFmtId="0" fontId="0" fillId="0" borderId="0" xfId="0"/>',
  ];
  final Map<String, int> _styleIndex = <String, int>{const XlsxStyle().key: 0};

  static const String _thin =
      '<border><left style="thin"><color rgb="FFBFBFBF"/></left><right style="thin"><color rgb="FFBFBFBF"/></right>'
      '<top style="thin"><color rgb="FFBFBFBF"/></top><bottom style="thin"><color rgb="FFBFBFBF"/></bottom><diagonal/></border>';

  int _indexIn(List<String> list, String xml) {
    final i = list.indexOf(xml);
    if (i >= 0) return i;
    list.add(xml);
    return list.length - 1;
  }

  int indexOf(XlsxStyle style) {
    final existing = _styleIndex[style.key];
    if (existing != null) return existing;

    final fontParts = StringBuffer('<font>');
    if (style.bold) fontParts.write('<b/>');
    if (style.italic) fontParts.write('<i/>');
    fontParts.write('<sz val="${style.fontSize}"/>');
    if (style.fontColor != null)
      fontParts.write('<color rgb="FF${style.fontColor}"/>');
    fontParts.write('<name val="Calibri"/><family val="2"/></font>');
    final fontId = _indexIn(_fonts, fontParts.toString());

    var fillId = 0;
    if (style.fill != null) {
      fillId = _indexIn(
        _fills,
        '<fill><patternFill patternType="solid"><fgColor rgb="FF${style.fill}"/><bgColor indexed="64"/></patternFill></fill>',
      );
    }

    final borderId = style.border ? _indexIn(_borders, _thin) : 0;

    var numFmtId = 0;
    if (style.numFmt != null) {
      numFmtId = _numFmts.putIfAbsent(
        style.numFmt!,
        () => 164 + _numFmts.length,
      );
    }

    final xf = StringBuffer(
      '<xf numFmtId="$numFmtId" fontId="$fontId" fillId="$fillId" borderId="$borderId" xfId="0"',
    );
    if (numFmtId != 0) xf.write(' applyNumberFormat="1"');
    xf.write(' applyFont="1"');
    if (fillId != 0) xf.write(' applyFill="1"');
    if (borderId != 0) xf.write(' applyBorder="1"');

    // Toate celulele cu stil sunt centrate vertical (si cele din randuri inalte).
    xf.write(' applyAlignment="1"><alignment vertical="center"');
    if (style.align != null) xf.write(' horizontal="${style.align!.name}"');
    if (style.wrap) xf.write(' wrapText="1"');
    xf.write('/></xf>');

    _xfs.add(xf.toString());
    final index = _xfs.length - 1;
    _styleIndex[style.key] = index;
    return index;
  }

  String toXml() {
    final b =
        StringBuffer(
          '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>\n',
        )..write(
          '<styleSheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">',
        );
    if (_numFmts.isNotEmpty) {
      b.write('<numFmts count="${_numFmts.length}">');
      _numFmts.forEach((code, id) {
        b.write(
          '<numFmt numFmtId="$id" formatCode="${XlsxWorkbook._esc(code)}"/>',
        );
      });
      b.write('</numFmts>');
    }
    b.write('<fonts count="${_fonts.length}">${_fonts.join()}</fonts>');
    b.write('<fills count="${_fills.length}">${_fills.join()}</fills>');
    b.write('<borders count="${_borders.length}">${_borders.join()}</borders>');
    b.write(
      '<cellStyleXfs count="1"><xf numFmtId="0" fontId="0" fillId="0" borderId="0"/></cellStyleXfs>',
    );
    b.write('<cellXfs count="${_xfs.length}">${_xfs.join()}</cellXfs>');
    b.write(
      '<cellStyles count="1"><cellStyle name="Normal" xfId="0" builtinId="0"/></cellStyles>',
    );
    b.write('</styleSheet>');
    return b.toString();
  }
}
