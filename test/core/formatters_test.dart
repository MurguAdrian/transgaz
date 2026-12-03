import 'package:flutter_test/flutter_test.dart';
import 'package:transgaz/core/utils/formatters.dart';

void main() {
  group('Formatari', () {
    test('metri cu separator de mii', () {
      expect(groupThousands(0), equals('0'));
      expect(groupThousands(981), equals('981'));
      expect(groupThousands(22291), equals('22.291'));
      expect(groupThousands(1234567), equals('1.234.567'));
      expect(formatMeters(55330), equals('55.330 m'));
      expect(formatSignedMeters(2744), equals('+2.744 m'));
      expect(formatSignedMeters(-150), equals('-150 m'));
    });

    test('viteza cu doua zecimale si virgula', () {
      expect(formatSpeed(1.5067), equals('1,51'));
      expect(formatSpeed(0.0), equals('0,00'));
      expect(formatSpeed(null), equals('—'));
    });

    test('durata in unitati citibile', () {
      expect(formatDuration(45), equals('45 s'));
      expect(formatDuration(1231), equals('20 min 31 s'));
      expect(formatDuration(600), equals('10 min'));
      expect(formatDuration(22320), equals('6 h 12 min'));
      expect(formatDuration(7200), equals('2 h'));
      expect(formatDuration(100000), equals('1 z 3 h'));
      expect(formatDuration(86400), equals('1 z'));
    });

    test('ora si data locala', () {
      final t = DateTime(2026, 11, 21, 9, 5, 7);
      expect(formatClock(t), equals('09:05:07'));
      expect(formatDate(t), equals('21.11.2026'));
      expect(formatDateTime(t), equals('21.11.2026 09:05'));
      expect(isSameLocalDay(t, DateTime(2026, 11, 21, 23, 59)), isTrue);
      expect(isSameLocalDay(t, DateTime(2026, 11, 22, 0, 1)), isFalse);
    });
  });
}
