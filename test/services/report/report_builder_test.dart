import 'package:flutter_test/flutter_test.dart';
import 'package:transgaz/domain/models/pass_record.dart';
import 'package:transgaz/domain/models/pending_op.dart';
import 'package:transgaz/domain/models/session_info.dart';
import 'package:transgaz/domain/models/session_point.dart';
import 'package:transgaz/domain/models/session_view.dart';
import 'package:transgaz/services/report/excel_report_writer.dart';
import 'package:transgaz/services/report/report_builder.dart';

final info = SessionInfo(
  id: 's1',
  zoneId: 'sud-20',
  zoneName: 'Sud 20',
  status: 'active',
  startedBy: 'Admin',
  startedAt: DateTime(2026, 11, 20, 12, 0, 0),
);

List<SessionPoint> points({String? excludedId}) => <SessionPoint>[
  const SessionPoint(
    id: 'p1',
    order: 1,
    name: 'Gară lansare',
    positionM: 0,
    staff: <String>['Sergiu'],
  ),
  const SessionPoint(id: 'p2', order: 2, name: 'TA Oituz', positionM: 1000),
  SessionPoint(
    id: 'p3',
    order: 3,
    name: 'Pădure',
    positionM: 2500,
    staff: const <String>['Ana', 'Ion'],
    excluded: excludedId == 'p3',
    note: excludedId == 'p3' ? 'PIG blocat 4 h' : null,
  ),
  const SessionPoint(id: 'p4', order: 4, name: 'Final', positionM: 4000),
];

PassRecord rec(String id, DateTime at) => PassRecord(
  pointId: id,
  passedAt: at,
  enteredBy: 'Ion',
  enteredRole: 'engineer',
  manual: false,
  opId: 'op-$id',
);

void main() {
  final t0 = DateTime(2026, 11, 20, 12, 0, 0);
  const builder = ReportBuilder();

  SessionView view({String? excludedId}) => SessionView.build(
    info: info,
    points: points(excludedId: excludedId),
    records: {
      'p1': rec('p1', t0),
      'p2': rec('p2', t0.add(const Duration(seconds: 600))),
      'p3': rec('p3', t0.add(const Duration(seconds: 15000))),
    },
    pending: const <PendingOp>[],
  );

  group('Constructia raportului', () {
    test('randurile pastreaza ordinea, personalul si valorile calculate', () {
      final data = builder.build(
        view(),
        generatedBy: 'Admin',
        generatedAt: DateTime(2026, 11, 20, 18, 0),
      );
      expect(data.rows.length, equals(4));
      expect(data.rows[0].isStart, isTrue);
      expect(data.rows[0].remark, equals('Punct de pornire'));
      expect(data.rows[0].distanceM, isNull);
      expect(data.rows[1].distanceM, equals(1000));
      expect(data.rows[1].seconds, equals(600.0));
      expect(data.rows[1].minutes, equals(10.0));
      expect(data.rows[1].speedMps, closeTo(1000 / 600, 1e-12));
      expect(data.rows[2].staff.join(','), equals('Ana,Ion'));
      expect(data.rows[3].passedAt, isNull);
      expect(data.completedPoints, equals(3));
      expect(data.totalPoints, equals(4));
    });

    test('punctul exclus apare cu marcaj si observatie, iar totalurile il lasa deoparte', () {
      final data = builder.build(
        view(excludedId: 'p3'),
        generatedBy: 'Admin',
        generatedAt: DateTime(2026, 11, 20, 18, 0),
      );
      final row = data.rows[2];
      expect(row.excluded, isTrue);
      expect(row.remark, equals('EXCLUS DIN CALCUL · PIG blocat 4 h'));
      expect(data.totalDistanceM, equals(1000));
      expect(data.totalSeconds, equals(600.0));
      expect(data.blockedSeconds, equals(14400.0));
      expect(data.coveredDistanceM, equals(2500));
      expect(data.averageSpeedMps, closeTo(1000 / 600, 1e-12));
    });

    test('numele fisierului este ASCII, fara spatii', () {
      expect(
        ReportBuilder.fileName(
          zoneId: 'sud-20',
          date: DateTime(2026, 11, 5, 9),
          version: 2,
        ),
        equals('PIG_sud-20_20261105_v2.xlsx'),
      );
      expect(
        ReportBuilder.fileName(
          zoneId: 'Bățani Bogdănești',
          date: null,
          version: 1,
        ),
        equals('PIG_B-ani-Bogd-ne-ti_fara-data_v1.xlsx'),
      );
    });
  });

  group('Rezumatul text', () {
    test('foloseste forma „lansare la ora ...; a ajuns la ora ... in punctul ...; personal: ...”', () {
      final data = builder.build(
        view(),
        generatedBy: 'Admin',
        generatedAt: DateTime(2026, 11, 20, 18, 0),
      );
      final text = builder.summaryText(data);
      expect(text.contains('PIG – Sud 20'), isTrue);
      expect(
        text.contains(
          'Lansare la ora 12:00:00; punctul 1 · Gară lansare; personal: Sergiu',
        ),
        isTrue,
      );
      expect(
        text.contains(
          'A ajuns la ora 12:10:00 în punctul 2 · TA Oituz; personal: —',
        ),
        isTrue,
      );
      expect(text.contains('(10 min, 1,67 m/s)'), isTrue);
      expect(text.contains('Puncte înregistrate: 3 din 4'), isTrue);
      expect(text.contains('Final'), isFalse);
    });

    test('punctul exclus este marcat in rezumat si nu are viteza', () {
      final data = builder.build(
        view(excludedId: 'p3'),
        generatedBy: 'Admin',
        generatedAt: DateTime(2026, 11, 20, 18, 0),
      );
      final text = builder.summaryText(data);
      expect(
        text.contains(
          'punctul 3 · Pădure; personal: Ana, Ion – EXCLUS DIN CALCUL',
        ),
        isTrue,
      );
      expect(text.contains('Timp de blocare: 4 h'), isTrue);
    });
  });

  group('Excel', () {
    test('seria de timp Excel pentru o data cunoscuta', () {
      // 30.12.1899 = 0 ; 01.01.1900 = 2 ; 21.11.2026 02:24:00 = 46347.1
      expect(
        ExcelReportWriter.excelSerial(DateTime(1899, 12, 30)),
        equals(0.0),
      );
      expect(
        ExcelReportWriter.excelSerial(DateTime(2026, 11, 21, 12, 0, 0)),
        closeTo(46347.5, 1e-9),
      );
    });

    test('raportul se genereaza ca arhiva valida', () {
      final data = builder.build(
        view(),
        generatedBy: 'Admin',
        generatedAt: DateTime(2026, 11, 20, 18, 0),
      );
      final bytes = const ExcelReportWriter().build(data);
      expect(bytes.length > 1000, isTrue);
      expect(bytes[0], equals(0x50));
      expect(bytes[1], equals(0x4B));
    });
  });
}
