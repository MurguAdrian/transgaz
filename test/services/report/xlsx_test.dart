import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:transgaz/services/report/xlsx/xlsx_writer.dart';
import 'package:transgaz/services/report/xlsx/zip_writer.dart';

/// Citeste o arhiva ZIP cu fisiere necomprimate (cum o produce ZipWriter).
Map<String, String> readStoredZip(Uint8List bytes) {
  final data = ByteData.sublistView(bytes);
  final result = <String, String>{};
  var offset = 0;
  while (offset + 30 <= bytes.length &&
      data.getUint32(offset, Endian.little) == 0x04034B50) {
    final method = data.getUint16(offset + 8, Endian.little);
    final size = data.getUint32(offset + 18, Endian.little);
    final nameLength = data.getUint16(offset + 26, Endian.little);
    final extraLength = data.getUint16(offset + 28, Endian.little);
    expect(method, equals(0));
    final nameStart = offset + 30;
    final name = utf8.decode(bytes.sublist(nameStart, nameStart + nameLength));
    final dataStart = nameStart + nameLength + extraLength;
    final content = bytes.sublist(dataStart, dataStart + size);
    expect(
      ZipWriter.crc32(content),
      equals(data.getUint32(offset + 14, Endian.little)),
    );
    result[name] = utf8.decode(content);
    offset = dataStart + size;
  }
  return result;
}

void main() {
  group('ZIP', () {
    test('CRC-32 cunoscut', () {
      expect(ZipWriter.crc32(utf8.encode('123456789')), equals(0xCBF43926));
      expect(ZipWriter.crc32(<int>[]), equals(0));
    });

    test('arhiva contine fisierele in ordine si cu continutul corect', () {
      final zip = ZipWriter()
        ..addString('a.txt', 'Salut')
        ..addString('dir/b.txt', 'Șțăîâ – diacritice');
      final files = readStoredZip(zip.build());
      expect(files.keys.join(','), equals('a.txt,dir/b.txt'));
      expect(files['a.txt'], equals('Salut'));
      expect(files['dir/b.txt'], equals('Șțăîâ – diacritice'));
    });
  });

  group('XLSX', () {
    test('contine partile obligatorii', () {
      final wb = XlsxWorkbook();
      wb.addSheet('Raport').set(0, 0, 'x');
      final files = readStoredZip(wb.build());
      expect(files.containsKey('[Content_Types].xml'), isTrue);
      expect(files.containsKey('_rels/.rels'), isTrue);
      expect(files.containsKey('xl/workbook.xml'), isTrue);
      expect(files.containsKey('xl/_rels/workbook.xml.rels'), isTrue);
      expect(files.containsKey('xl/styles.xml'), isTrue);
      expect(files.containsKey('xl/worksheets/sheet1.xml'), isTrue);
      expect(files.keys.first, equals('[Content_Types].xml'));
    });

    test('textul este escapat, iar caracterele de control sunt eliminate', () {
      final wb = XlsxWorkbook();
      wb.addSheet('Raport').set(0, 0, 'A & B <c> "d"\u0001e');
      final sheet = readStoredZip(wb.build())['xl/worksheets/sheet1.xml']!;
      expect(sheet.contains('A &amp; B &lt;c&gt; &quot;d&quot;e'), isTrue);
      expect(sheet.contains('\u0001'), isFalse);
    });

    test('referinte de celula peste coloana Z', () {
      final wb = XlsxWorkbook();
      final s = wb.addSheet('Raport');
      s.set(0, 25, 'Z');
      s.set(0, 26, 'AA');
      s.set(2, 27, 'AB');
      final xml = readStoredZip(wb.build())['xl/worksheets/sheet1.xml']!;
      expect(xml.contains('r="Z1"'), isTrue);
      expect(xml.contains('r="AA1"'), isTrue);
      expect(xml.contains('r="AB3"'), isTrue);
      expect(xml.contains('<dimension ref="A1:AB3"/>'), isTrue);
    });

    test(
      'stilurile identice se refolosesc, iar cele diferite primesc alt indice',
      () {
        final wb = XlsxWorkbook();
        final s = wb.addSheet('Raport');
        const bold = XlsxStyle(bold: true);
        s.set(0, 0, 'a', style: bold);
        s.set(0, 1, 'b', style: bold);
        s.set(0, 2, 'c', style: const XlsxStyle(italic: true));
        final files = readStoredZip(wb.build());
        final xml = files['xl/worksheets/sheet1.xml']!;
        expect(xml.contains('r="A1" s="1"'), isTrue);
        expect(xml.contains('r="B1" s="1"'), isTrue);
        expect(xml.contains('r="C1" s="2"'), isTrue);
        expect(files['xl/styles.xml']!.contains('<cellXfs count="3">'), isTrue);
      },
    );

    test('valorile numerice invalide nu produc XML invalid', () {
      final wb = XlsxWorkbook();
      final s = wb.addSheet('Raport');
      s.set(0, 0, double.nan);
      s.set(0, 1, double.infinity);
      s.set(0, 2, 12.5);
      final xml = readStoredZip(wb.build())['xl/worksheets/sheet1.xml']!;
      expect(xml.contains('NaN'), isFalse);
      expect(xml.contains('Infinity'), isFalse);
      expect(xml.contains('<v>12.5</v>'), isTrue);
    });

    test('numele foii este curatat', () {
      expect(XlsxSheet('Raport: 1/2 [test]').name, equals('Raport  1 2  test'));
      expect(XlsxSheet('').name, equals('Foaie'));
      expect(XlsxSheet('x' * 50).name.length, equals(31));
    });
  });
}
