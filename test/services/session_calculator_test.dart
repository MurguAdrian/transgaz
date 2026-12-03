import 'package:flutter_test/flutter_test.dart';
import 'package:transgaz/domain/models/point_result.dart';
import 'package:transgaz/domain/models/session_point.dart';
import 'package:transgaz/services/calculation/session_calculator.dart';
import 'package:transgaz/services/time/time_resolver.dart';

List<SessionPoint> buildPoints({String? excludedId}) {
  const positions = <int>[0, 1000, 2500, 4000, 6000];
  return List<SessionPoint>.generate(positions.length, (i) {
    final id = 'p${i + 1}';
    return SessionPoint(
      id: id,
      order: i + 1,
      name: 'Punct ${i + 1}',
      positionM: positions[i],
      excluded: id == excludedId,
      note: id == excludedId ? 'PIG blocat 4 h' : null,
    );
  });
}

const calculator = SessionCalculator();

void main() {
  final t0 = DateTime(2026, 11, 20, 12, 0, 0);

  group('Tronson normal', () {
    test('1. timp normal intre doua puncte', () {
      final result = calculator.calculate(
        points: buildPoints(),
        passedAtByPointId: {
          'p1': t0,
          'p2': t0.add(const Duration(minutes: 10)),
        },
      );
      final p2 = result.points[1];
      expect(p2.status, equals(SegmentStatus.ok));
      expect(p2.distanceM, equals(1000));
      expect(p2.seconds, equals(600.0));
      expect(p2.minutes, equals(10.0));
      expect(p2.hours, closeTo(1 / 6, 1e-12));
      expect(p2.speedMps, closeTo(1000 / 600, 1e-12));
      expect(result.summary.averageSpeedMps, closeTo(1000 / 600, 1e-12));
      expect(result.summary.lastSpeedMps, closeTo(1000 / 600, 1e-12));
    });

    test('2. trecerea peste miezul noptii', () {
      final p1 = DateTime(2026, 11, 20, 23, 50, 0);
      final p2 = TimeResolver.resolveAfter(
        reference: p1,
        hour: 0,
        minute: 10,
        second: 0,
      );
      expect(p2, equals(DateTime(2026, 11, 21, 0, 10, 0)));

      final result = calculator.calculate(
        points: buildPoints(),
        passedAtByPointId: {'p1': p1, 'p2': p2},
      );
      expect(result.points[1].seconds, equals(1200.0));
      expect(result.points[1].speedMps, closeTo(1000 / 1200, 1e-12));
    });

    test('3. sesiune de mai multe zile', () {
      final result = calculator.calculate(
        points: buildPoints(),
        passedAtByPointId: {
          'p1': DateTime(2026, 11, 20, 8, 0, 0),
          'p2': DateTime(2026, 11, 22, 8, 0, 0),
        },
      );
      expect(result.points[1].seconds, equals(172800.0));
      expect(result.points[1].speedMps, closeTo(1000 / 172800, 1e-12));
    });
  });

  group('Timp invalid', () {
    test('4. timp zero: fara viteza si fara intrare in totaluri', () {
      final result = calculator.calculate(
        points: buildPoints(),
        passedAtByPointId: {'p1': t0, 'p2': t0},
      );
      final p2 = result.points[1];
      expect(p2.status, equals(SegmentStatus.zeroTime));
      expect(p2.speedMps, isNull);
      expect(p2.includedInTotals, isFalse);
      expect(result.summary.averageSpeedMps, isNull);
      expect(result.summary.totalDistanceM, equals(0));
    });

    test('5. timp invalid (ora anterioara): fara viteza si fara intrare in totaluri', () {
      final result = calculator.calculate(
        points: buildPoints(),
        passedAtByPointId: {
          'p1': t0,
          'p2': t0.subtract(const Duration(minutes: 5)),
        },
      );
      final p2 = result.points[1];
      expect(p2.status, equals(SegmentStatus.negativeTime));
      expect(p2.speedMps, isNull);
      expect(p2.includedInTotals, isFalse);
      expect(result.summary.totalSeconds, equals(0.0));
    });
  });

  group('Puncte excluse', () {
    // p1 0 m la 12:00:00; p2 1000 m la +600 s; p3 2500 m la +15000 s (blocat 4 h);
    // p4 4000 m la +15600 s.
    Map<String, DateTime> times() => {
      'p1': t0,
      'p2': t0.add(const Duration(seconds: 600)),
      'p3': t0.add(const Duration(seconds: 15000)),
      'p4': t0.add(const Duration(seconds: 15600)),
    };

    test('6. punct exclus: ramane vizibil, nu intra in medii, tronsonul urmator porneste de la el', () {
      final result = calculator.calculate(
        points: buildPoints(excludedId: 'p3'),
        passedAtByPointId: times(),
      );
      final p3 = result.points[2];
      final p4 = result.points[3];

      expect(p3.point.excluded, isTrue);
      expect(p3.point.note, equals('PIG blocat 4 h'));
      expect(p3.speedMps, isNotNull);
      expect(p3.includedInTotals, isFalse);
      expect(p3.isBlocked, isTrue);

      expect(p4.seconds, equals(600.0));
      expect(p4.distanceM, equals(1500));
      expect(p4.speedMps, closeTo(1500 / 600, 1e-12));

      final s = result.summary;
      expect(s.totalDistanceM, equals(2500));
      expect(s.totalSeconds, equals(1200.0));
      expect(s.averageSpeedMps, closeTo(2500 / 1200, 1e-12));
      expect(s.blockedSeconds, equals(14400.0));
      expect(s.coveredDistanceM, equals(4000));
      expect(s.lastSpeedMps, closeTo(1500 / 600, 1e-12));
    });

    test(
      '7. reintroducerea punctului exclus in calcul si refacerea totalurilor',
      () {
        final input = times();
        final excluded = calculator.calculate(
          points: buildPoints(excludedId: 'p3'),
          passedAtByPointId: input,
        );
        final included = calculator.calculate(
          points: buildPoints(),
          passedAtByPointId: input,
        );

        expect(excluded.summary.totalDistanceM, equals(2500));
        expect(included.summary.totalDistanceM, equals(4000));
        expect(included.summary.totalSeconds, equals(15600.0));
        expect(included.summary.blockedSeconds, equals(0.0));
        expect(included.summary.averageSpeedMps, closeTo(4000 / 15600, 1e-12));
        expect(included.points[2].includedInTotals, isTrue);
      },
    );
  });

  group('Medii', () {
    test(
      '8. viteza medie = suma distantelor / suma timpilor, nu media vitezelor',
      () {
        // p1->p2: 1000 m in 100 s = 10 m/s; p2->p3: 1500 m in 1500 s = 1 m/s.
        final result = calculator.calculate(
          points: buildPoints(),
          passedAtByPointId: {
            'p1': t0,
            'p2': t0.add(const Duration(seconds: 100)),
            'p3': t0.add(const Duration(seconds: 1600)),
          },
        );
        expect(result.summary.averageSpeedMps, closeTo(2500 / 1600, 1e-12));
        expect(result.summary.averageSpeedMps, isNot(closeTo(5.5, 1e-6)));
        expect(result.summary.totalSeconds, equals(1600.0));
      },
    );
  });

  group('Punctul de pornire si alte cazuri', () {
    test('9. punctul de pornire nu are distanta, timp sau viteza', () {
      final result = calculator.calculate(
        points: buildPoints(),
        passedAtByPointId: {'p1': t0},
      );
      final p1 = result.points[0];
      expect(p1.isAnchor, isTrue);
      expect(p1.distanceM, isNull);
      expect(p1.seconds, isNull);
      expect(p1.speedMps, isNull);
      expect(p1.status, equals(SegmentStatus.none));
      expect(result.summary.launchAt, equals(t0));
      expect(result.summary.averageSpeedMps, isNull);
      expect(result.summary.coveredDistanceM, equals(0));
    });

    test('punct lipsa: tronsonul se calculeaza de la ultimul punct cu ora', () {
      final result = calculator.calculate(
        points: buildPoints(),
        passedAtByPointId: {
          'p1': t0,
          'p3': t0.add(const Duration(seconds: 1500)),
        },
      );
      final p2 = result.points[1];
      final p3 = result.points[2];
      expect(p2.hasTime, isFalse);
      expect(p2.status, equals(SegmentStatus.none));
      expect(p3.distanceM, equals(2500));
      expect(p3.seconds, equals(1500.0));
      expect(p3.speedMps, closeTo(2500 / 1500, 1e-12));
    });

    test('progresul si numarul de puncte', () {
      final result = calculator.calculate(
        points: buildPoints(),
        passedAtByPointId: {
          'p1': t0,
          'p2': t0.add(const Duration(seconds: 100)),
          'p3': t0.add(const Duration(seconds: 200)),
        },
      );
      final s = result.summary;
      expect(s.totalPoints, equals(5));
      expect(s.completedPoints, equals(3));
      expect(s.isComplete, isFalse);
      expect(s.progress, closeTo(2500 / 6000, 1e-12));
      expect(s.elapsedSeconds, equals(200.0));
      expect(s.lastArrivalAt, equals(t0.add(const Duration(seconds: 200))));
    });

    test(
      'punctele pot veni in orice ordine, iar orele primite nu se modifica',
      () {
        final shuffled = buildPoints().reversed.toList();
        final input = <String, DateTime>{
          'p1': t0,
          'p2': t0.add(const Duration(seconds: 600)),
        };
        final copy = Map<String, DateTime>.of(input);

        final result = calculator.calculate(
          points: shuffled,
          passedAtByPointId: input,
        );

        expect(result.points.first.point.id, equals('p1'));
        expect(result.points[1].speedMps, closeTo(1000 / 600, 1e-12));
        expect(input, equals(copy));
      },
    );

    test('fara nicio ora si fara puncte', () {
      final none = calculator.calculate(
        points: buildPoints(),
        passedAtByPointId: const <String, DateTime>{},
      );
      expect(none.summary.completedPoints, equals(0));
      expect(none.summary.progress, equals(0.0));
      expect(none.summary.launchAt, isNull);

      final empty = calculator.calculate(
        points: const <SessionPoint>[],
        passedAtByPointId: const <String, DateTime>{},
      );
      expect(empty.points.length, equals(0));
      expect(empty.summary.totalPoints, equals(0));
    });
  });
}
