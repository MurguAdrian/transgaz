import 'package:flutter_test/flutter_test.dart';
import 'package:transgaz/services/time/time_resolver.dart';

void main() {
  group('TimeResolver', () {
    test('ora ulterioara ramane in aceeasi zi', () {
      final r = TimeResolver.resolveAfter(
        reference: DateTime(2026, 11, 20, 10, 0, 0),
        hour: 10,
        minute: 30,
        second: 15,
      );
      expect(r, equals(DateTime(2026, 11, 20, 10, 30, 15)));
    });

    test('ora egala cu referinta ramane in aceeasi zi', () {
      final r = TimeResolver.resolveAfter(
        reference: DateTime(2026, 11, 20, 10, 0, 0),
        hour: 10,
        minute: 0,
        second: 0,
      );
      expect(r, equals(DateTime(2026, 11, 20, 10, 0, 0)));
    });

    test(
      'ora anterioara trece in ziua urmatoare, inclusiv la schimbare de luna',
      () {
        final r = TimeResolver.resolveAfter(
          reference: DateTime(2026, 11, 30, 23, 55, 0),
          hour: 0,
          minute: 5,
          second: 0,
        );
        expect(r, equals(DateTime(2026, 12, 1, 0, 5, 0)));
      },
    );

    test('ora invalida este refuzata', () {
      var thrown = false;
      try {
        TimeResolver.resolveAfter(
          reference: DateTime(2026, 11, 20),
          hour: 24,
          minute: 0,
          second: 0,
        );
      } on ArgumentError {
        thrown = true;
      }
      expect(thrown, isTrue);
    });
  });
}
