import 'dart:typed_data';

import '../../core/utils/formatters.dart';
import '../../domain/models/report_data.dart';
import 'xlsx/xlsx_writer.dart';

/// Scrie un raport in format Excel (.xlsx).
class ExcelReportWriter {
  const ExcelReportWriter();

  static const String _navy = '1F3A5F';
  static const String _soft = 'F2F2F2';
  static const String _excludedFill = 'FFF2CC';
  static const String _startFill = 'E2EFDA';

  static const List<String> _headers = <String>[
    'Nr. crt.',
    'Locația',
    'Poziție (m)',
    'Distanță (m)',
    'Sector',
    'Personal repartizat',
    'Ora trecerii',
    'Timp (s)',
    'Timp (min)',
    'Timp (ore)',
    'Viteza (m/s)',
    'Observații',
  ];

  static const List<double> _widths = <double>[
    8,
    46,
    13,
    13,
    12,
    28,
    16,
    11,
    11,
    11,
    13,
    40,
  ];

  /// Momentul ca numar Excel (zile de la 30.12.1899), in ora locala.
  static double excelSerial(DateTime time) {
    final l = time.toLocal();
    final asUtc = DateTime.utc(
      l.year,
      l.month,
      l.day,
      l.hour,
      l.minute,
      l.second,
      l.millisecond,
    );
    return asUtc.difference(DateTime.utc(1899, 12, 30)).inMicroseconds /
        86400000000.0;
  }

  Uint8List build(ReportData data) {
    final wb = XlsxWorkbook();
    final sheet = wb.addSheet('Raport');
    sheet.landscape = true;
    sheet.fitToWidth = true;
    sheet.showGridLines = false;
    for (var c = 0; c < _widths.length; c++) {
      sheet.setColumnWidth(c, _widths[c]);
    }
    final lastCol = _headers.length - 1;

    // Titlu
    sheet.merge(
      0,
      0,
      0,
      lastCol,
      value: 'Raport urmărire PIG – ${data.zoneName}',
      style: const XlsxStyle(
        bold: true,
        fontSize: 16,
        fontColor: 'FFFFFF',
        fill: _navy,
      ),
    );
    sheet.setRowHeight(0, 32);

    // Date generale
    const label = XlsxStyle(bold: true, fill: _soft, border: true);
    const value = XlsxStyle(border: true);
    var r = 2;
    void info(String name, String text) {
      sheet.merge(r, 0, r, 1, value: name, style: label);
      sheet.merge(r, 2, r, 5, value: text, style: value);
      r++;
    }

    final date = data.reportDate;
    info('Zona', data.zoneName);
    info('Data', date == null ? '—' : formatDate(date));
    info(
      'Ora lansării',
      data.launchAt == null ? '—' : formatClock(data.launchAt!),
    );
    info(
      'Stare',
      data.sessionActive
          ? 'Sesiune în curs'
          : (data.sessionClosedAt == null
                ? 'Sesiune încheiată'
                : 'Sesiune încheiată la ${formatDateTime(data.sessionClosedAt!)}'),
    );
    info(
      'Generat',
      '${formatDateTime(data.generatedAt)} · ${data.generatedBy}',
    );

    // Antetul tabelului
    r += 1;
    const header = XlsxStyle(
      bold: true,
      fontColor: 'FFFFFF',
      fill: _navy,
      border: true,
      align: XlsxAlign.center,
      wrap: true,
    );
    for (var c = 0; c < _headers.length; c++) {
      sheet.set(r, c, _headers[c], style: header);
    }
    sheet.setRowHeight(r, 34);
    r++;

    // Randurile cu puncte
    for (final row in data.rows) {
      String? fill;
      if (row.excluded) {
        fill = _excludedFill;
      } else if (row.isStart) {
        fill = _startFill;
      }

      XlsxStyle cell({
        XlsxAlign? align,
        String? numFmt,
        bool wrap = false,
        String? color,
        bool bold = false,
      }) {
        return XlsxStyle(
          border: true,
          fill: fill,
          align: align,
          numFmt: numFmt,
          wrap: wrap,
          fontColor: color,
          bold: bold,
        );
      }

      final passedAt = row.passedAt;
      final sameDay =
          data.launchAt == null ||
          passedAt == null ||
          isSameLocalDay(passedAt, data.launchAt!);
      final timeFmt = sameDay ? 'hh:mm:ss' : 'dd.mm hh:mm:ss';
      final speedColor = row.excluded ? '808080' : null;

      sheet.set(r, 0, row.index, style: cell(align: XlsxAlign.center));
      sheet.set(r, 1, row.name, style: cell(wrap: true, bold: row.isStart));
      sheet.set(r, 2, row.positionM, style: cell(numFmt: '#,##0'));
      sheet.set(r, 3, row.distanceM, style: cell(numFmt: '#,##0'));
      sheet.set(r, 4, row.sector, style: cell(align: XlsxAlign.center));
      sheet.set(r, 5, row.staff.join(', '), style: cell(wrap: true));
      sheet.set(
        r,
        6,
        passedAt == null ? null : excelSerial(passedAt),
        style: cell(align: XlsxAlign.center, numFmt: timeFmt),
      );
      sheet.set(r, 7, row.seconds?.roundToDouble(), style: cell(numFmt: '0'));
      sheet.set(r, 8, row.minutes, style: cell(numFmt: '0.00'));
      sheet.set(r, 9, row.hours, style: cell(numFmt: '0.000'));
      sheet.set(
        r,
        10,
        row.speedMps,
        style: cell(
          numFmt: '0.00',
          color: speedColor,
          bold: !row.excluded && row.speedMps != null,
        ),
      );
      sheet.set(r, 11, row.remark, style: cell(wrap: true));
      r++;
    }

    // Totaluri
    r += 1;
    const totalLabel = XlsxStyle(
      bold: true,
      fill: _soft,
      border: true,
      align: XlsxAlign.right,
    );
    const totalValue = XlsxStyle(
      bold: true,
      border: true,
      align: XlsxAlign.left,
    );
    void total(String name, String text) {
      sheet.merge(r, 0, r, 3, value: name, style: totalLabel);
      sheet.merge(r, 4, r, 6, value: text, style: totalValue);
      r++;
    }

    total(
      'Viteza medie de deplasare',
      data.averageSpeedMps == null
          ? '—'
          : '${formatSpeed(data.averageSpeedMps)} m/s',
    );
    total('Timp de deplasare', formatDuration(data.totalSeconds));
    total('Timp de blocare', formatDuration(data.blockedSeconds));
    total('Distanță inclusă în calcul', formatMeters(data.totalDistanceM));
    total('Distanță parcursă', formatMeters(data.coveredDistanceM));
    total(
      'Ora lansării',
      data.launchAt == null ? '—' : formatClock(data.launchAt!),
    );
    total(
      'Ora ultimei sosiri',
      data.lastArrivalAt == null ? '—' : formatClock(data.lastArrivalAt!),
    );
    total(
      'Puncte înregistrate',
      '${data.completedPoints} din ${data.totalPoints}',
    );

    r += 1;
    sheet.merge(
      r,
      0,
      r,
      lastCol,
      value: 'Raport generat de aplicația Urmărire PIG. Punctele marcate „EXCLUS DIN CALCUL” nu intră în vitezele medii și în totaluri.',
      style: const XlsxStyle(italic: true, fontColor: '808080', fontSize: 10),
    );

    return wb.build();
  }
}
