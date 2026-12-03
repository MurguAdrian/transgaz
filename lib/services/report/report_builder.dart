import '../../core/utils/formatters.dart';
import '../../domain/models/point_result.dart';
import '../../domain/models/report_data.dart';
import '../../domain/models/session_view.dart';

/// Construieste raportul unei sesiuni din starea ei curenta si il descrie in text.
class ReportBuilder {
  const ReportBuilder();

  ReportData build(
    SessionView view, {
    required String generatedBy,
    required DateTime generatedAt,
  }) {
    final rows = <ReportRow>[];
    for (final p in view.points) {
      final r = p.result;
      final remarks = <String>[];

      if (r.isAnchor) remarks.add('Punct de pornire');
      if (p.point.excluded) remarks.add('EXCLUS DIN CALCUL');
      switch (r.status) {
        case SegmentStatus.zeroTime:
          remarks.add('Timp zero – viteză necalculată');
        case SegmentStatus.negativeTime:
          remarks.add(
            'Oră anterioară punctului precedent – viteză necalculată',
          );
        case SegmentStatus.invalidDistance:
          remarks.add('Distanță invalidă – viteză necalculată');
        case SegmentStatus.none:
        case SegmentStatus.ok:
          break;
      }
      final note = p.point.note?.trim();
      if (note != null && note.isNotEmpty) remarks.add(note);

      rows.add(
        ReportRow(
          index: p.index,
          name: p.point.name,
          sector: p.point.sector,
          staff: p.point.staff,
          positionM: p.point.positionM,
          distanceM: r.distanceM,
          passedAt: r.passedAt,
          seconds: r.seconds,
          speedMps: r.speedMps,
          excluded: p.point.excluded,
          isStart: r.isAnchor,
          remark: remarks.join(' · '),
        ),
      );
    }

    final s = view.summary;
    return ReportData(
      sessionId: view.info.id,
      zoneId: view.info.zoneId,
      zoneName: view.info.zoneName,
      sessionActive: view.info.isActive,
      sessionStartedAt: view.info.startedAt,
      sessionClosedAt: view.info.closedAt,
      generatedAt: generatedAt,
      generatedBy: generatedBy,
      rows: List<ReportRow>.unmodifiable(rows),
      totalPoints: s.totalPoints,
      completedPoints: s.completedPoints,
      totalDistanceM: s.totalDistanceM,
      coveredDistanceM: s.coveredDistanceM,
      totalSeconds: s.totalSeconds,
      blockedSeconds: s.blockedSeconds,
      launchAt: s.launchAt,
      lastArrivalAt: s.lastArrivalAt,
      averageSpeedMps: s.averageSpeedMps,
    );
  }

  /// Numele fisierului: doar caractere ASCII, fara spatii.
  static String fileName({
    required String zoneId,
    required DateTime? date,
    required int version,
  }) {
    final safeZone = zoneId
        .replaceAll(RegExp(r'[^A-Za-z0-9\-]'), '-')
        .replaceAll(RegExp(r'-+'), '-');
    final d = date?.toLocal();
    final stamp = d == null
        ? 'fara-data'
        : '${d.year}${d.month.toString().padLeft(2, '0')}${d.day.toString().padLeft(2, '0')}';
    return 'PIG_${safeZone}_${stamp}_v$version.xlsx';
  }

  String _staff(List<String> staff) => staff.isEmpty ? '—' : staff.join(', ');

  /// Rezumat scurt pentru WhatsApp sau e-mail.
  String summaryText(ReportData data) {
    final b = StringBuffer();
    b.writeln('PIG – ${data.zoneName}');
    final date = data.reportDate;
    if (date != null) b.writeln('Data: ${formatDate(date)}');
    b.writeln(
      data.sessionActive
          ? 'Stare: sesiune în curs'
          : 'Stare: sesiune încheiată',
    );
    b.writeln();

    for (final row in data.rows) {
      if (row.passedAt == null) continue;
      final clock = formatClock(row.passedAt!);
      final place = '${row.index} · ${row.name}';
      if (row.isStart) {
        b.writeln(
          'Lansare la ora $clock; punctul $place; personal: ${_staff(row.staff)}',
        );
        continue;
      }
      final line = StringBuffer(
        'A ajuns la ora $clock în punctul $place; personal: ${_staff(row.staff)}',
      );
      if (row.excluded) {
        line.write(' – EXCLUS DIN CALCUL');
      } else if (row.seconds != null && row.speedMps != null) {
        line.write(
          ' (${formatDuration(row.seconds!)}, ${formatSpeed(row.speedMps)} m/s)',
        );
      }
      b.writeln(line);
    }

    b.writeln();
    b.writeln(
      'Viteza medie de deplasare: ${formatSpeed(data.averageSpeedMps)} m/s',
    );
    b.writeln('Timp de deplasare: ${formatDuration(data.totalSeconds)}');
    if (data.blockedSeconds > 0) {
      b.writeln('Timp de blocare: ${formatDuration(data.blockedSeconds)}');
    }
    b.writeln('Distanță parcursă: ${formatMeters(data.coveredDistanceM)}');
    if (data.lastArrivalAt != null) {
      b.writeln('Ultima sosire: ${formatClock(data.lastArrivalAt!)}');
    }
    b.write(
      'Puncte înregistrate: ${data.completedPoints} din ${data.totalPoints}',
    );
    return b.toString();
  }
}
