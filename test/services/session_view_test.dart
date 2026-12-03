import 'package:flutter_test/flutter_test.dart';
import 'package:transgaz/domain/models/pass_record.dart';
import 'package:transgaz/domain/models/pending_op.dart';
import 'package:transgaz/domain/models/session_info.dart';
import 'package:transgaz/domain/models/session_point.dart';
import 'package:transgaz/domain/models/session_view.dart';

const info = SessionInfo(
  id: 's1',
  zoneId: 'z1',
  zoneName: 'Sud 20',
  status: 'active',
  startedBy: 'Admin',
);

List<SessionPoint> points() => const <SessionPoint>[
  SessionPoint(
    id: 'p1',
    order: 1,
    name: 'A',
    positionM: 0,
    staff: <String>['Ana'],
  ),
  SessionPoint(id: 'p2', order: 2, name: 'B', positionM: 1000),
  SessionPoint(id: 'p3', order: 3, name: 'C', positionM: 2500),
  SessionPoint(id: 'p4', order: 4, name: 'D', positionM: 4000),
];

PassRecord record(String pointId, DateTime at, {String by = 'Ion'}) =>
    PassRecord(
      pointId: pointId,
      passedAt: at,
      enteredBy: by,
      enteredRole: 'engineer',
      manual: false,
      opId: 'op-$pointId',
    );

PendingOp pendingOp(
  String pointId,
  DateTime at, {
  String by = 'Maria',
  int created = 1,
}) => PendingOp(
  opId: 'local-$pointId',
  sessionId: 's1',
  pointId: pointId,
  passedAtMs: at.toUtc().millisecondsSinceEpoch,
  enteredBy: by,
  enteredRole: 'engineer',
  manual: false,
  deviceId: 'd',
  createdAtMs: created,
);

void main() {
  final t0 = DateTime.utc(2026, 11, 20, 12, 0, 0);

  group('Vizualizarea sesiunii', () {
    test('urmatorul punct este primul fara ora', () {
      final view = SessionView.build(
        info: info,
        points: points(),
        records: {
          'p1': record('p1', t0),
          'p2': record('p2', t0.add(const Duration(minutes: 10))),
        },
        pending: const <PendingOp>[],
      );
      expect(view.nextPointId, equals('p3'));
      expect(view.lastRecordedIndex, equals(1));
      expect(view.points[0].enteredBy, equals('Ion'));
      expect(view.points[2].result.passedAt, isNull);
      expect(view.summary.completedPoints, equals(2));
    });

    test('ora salvata local apare imediat, marcata ca in asteptare, si intra in calcule', () {
      final view = SessionView.build(
        info: info,
        points: points(),
        records: {'p1': record('p1', t0)},
        pending: [pendingOp('p2', t0.add(const Duration(seconds: 600)))],
      );
      final p2 = view.points[1];
      expect(p2.pending, isTrue);
      expect(p2.enteredBy, equals('Maria'));
      expect(p2.result.seconds, equals(600.0));
      expect(view.nextPointId, equals('p3'));
      expect(view.summary.averageSpeedMps, closeTo(1000 / 600, 1e-12));
    });

    test(
      'ora de pe server are prioritate fata de cea locala pentru acelasi punct',
      () {
        final view = SessionView.build(
          info: info,
          points: points(),
          records: {
            'p1': record('p1', t0),
            'p2': record('p2', t0.add(const Duration(seconds: 600)), by: 'Ion'),
          },
          pending: [pendingOp('p2', t0.add(const Duration(seconds: 900)))],
        );
        final p2 = view.points[1];
        expect(p2.pending, isFalse);
        expect(p2.enteredBy, equals('Ion'));
        expect(p2.result.seconds, equals(600.0));
      },
    );

    test('operatiunile altei sesiuni sunt ignorate', () {
      final other = PendingOp(
        opId: 'x',
        sessionId: 'altaSesiune',
        pointId: 'p1',
        passedAtMs: t0.millisecondsSinceEpoch,
        enteredBy: 'Cineva',
        enteredRole: 'engineer',
        manual: false,
        deviceId: 'd',
        createdAtMs: 1,
      );
      final view = SessionView.build(
        info: info,
        points: points(),
        records: const <String, PassRecord>{},
        pending: [other],
      );
      expect(view.summary.completedPoints, equals(0));
      expect(view.nextPointId, equals('p1'));
      expect(view.lastRecordedIndex, equals(-1));
    });

    test('personalul repartizat se pastreaza pe puncte', () {
      final view = SessionView.build(
        info: info,
        points: points(),
        records: const <String, PassRecord>{},
        pending: const <PendingOp>[],
      );
      expect(view.points.first.point.staff.length, equals(1));
      expect(view.points.first.point.staff.first, equals('Ana'));
      expect(view.points[1].point.staff.length, equals(0));
    });

    test('intervalul de timp permis pentru editarea unei ore vine din vecinii cu ora', () {
      final view = SessionView.build(
        info: info,
        points: points(),
        records: {
          'p1': record('p1', t0),
          'p3': record('p3', t0.add(const Duration(minutes: 30))),
        },
        pending: const <PendingOp>[],
      );
      // p2 (index 1): intre p1 si p3
      expect(view.previousTimeBefore(1), equals(t0));
      expect(
        view.nextTimeAfter(1),
        equals(t0.add(const Duration(minutes: 30))),
      );
      // p1 (index 0): nu are ora inainte
      expect(view.previousTimeBefore(0), isNull);
      // p4 (index 3): nu are ora dupa
      expect(view.nextTimeAfter(3), isNull);
      expect(
        view.previousTimeBefore(3),
        equals(t0.add(const Duration(minutes: 30))),
      );
    });

    test('pozitiile permise pentru editarea distantei sunt intre vecini', () {
      final view = SessionView.build(
        info: info,
        points: points(),
        records: const <String, PassRecord>{},
        pending: const <PendingOp>[],
      );
      expect(view.minPositionFor(0), equals(0));
      expect(view.maxPositionFor(0), equals(999));
      expect(view.minPositionFor(1), equals(1));
      expect(view.maxPositionFor(1), equals(2499));
      expect(view.minPositionFor(3), equals(2501));
      expect(view.maxPositionFor(3), isNull);
    });

    test('ora modificata de admin este marcata ca editata', () {
      final edited = PassRecord(
        pointId: 'p1',
        passedAt: t0,
        enteredBy: 'Ion',
        enteredRole: 'engineer',
        manual: false,
        opId: 'op-p1',
        editedBy: 'Admin',
      );
      final view = SessionView.build(
        info: info,
        points: points(),
        records: {
          'p1': edited,
          'p2': record('p2', t0.add(const Duration(minutes: 5))),
        },
        pending: const <PendingOp>[],
      );
      expect(view.points[0].edited, isTrue);
      expect(view.points[1].edited, isFalse);
    });

    test('SessionPoint.fromMap citeste personalul si excluderea', () {
      final p = SessionPoint.fromMap('p9', {
        'name': 'X',
        'sector': 'Onești',
        'positionM': 123,
        'sortOrder': 9,
        'staff': ['Ana', 'Ion'],
        'excluded': true,
        'note': 'PIG blocat',
      });
      expect(p.order, equals(9));
      expect(p.staff.length, equals(2));
      expect(p.excluded, isTrue);
      expect(p.note, equals('PIG blocat'));
    });
  });
}
