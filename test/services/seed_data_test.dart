import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:transgaz/services/seed/seed_data.dart';

void main() {
  group('Fisierul de initializare (assets/seed/zones.json)', () {
    final text = File(SeedData.assetPath).readAsStringSync();
    final seed = SeedData.parse(text);

    test('are 3 zone si 52 de puncte', () {
      expect(seed.zones.length, equals(3));
      expect(seed.totalPoints, equals(52));
    });

    test('numarul de puncte pe zona este cel din document', () {
      final counts = <String, int>{
        for (final z in seed.zones) z.name: z.points.length,
      };
      expect(counts['Sud 32'], equals(23));
      expect(counts['Sud 20'], equals(10));
      expect(counts['Bățani – Bogdănești'], equals(19));
    });

    test('pozitiile pastrate exact pentru primul si ultimul punct din fiecare zona', () {
      final sud32 = seed.zones.firstWhere((z) => z.id == 'sud-32');
      final sud20 = seed.zones.firstWhere((z) => z.id == 'sud-20');
      final bat = seed.zones.firstWhere((z) => z.id == 'batani-bogdanesti');

      expect(sud32.points.first.positionM, equals(22291));
      expect(sud32.points.last.positionM, equals(65400));
      expect(sud20.points.first.positionM, equals(0));
      expect(sud20.points.last.positionM, equals(15356));
      expect(bat.points.first.positionM, equals(58108));
      expect(bat.points.last.positionM, equals(90882));
    });

    test('identificatorii punctelor sunt unici si stabili', () {
      final ids = <String>{};
      for (final z in seed.zones) {
        for (final p in z.points) {
          expect(ids.add(p.id), isTrue);
        }
      }
      expect(seed.zones.first.points.first.id, equals('sud-32-p01'));
      expect(seed.zones.first.points.last.id, equals('sud-32-p23'));
    });
  });

  group('Validare', () {
    test('pozitii neordonate sunt refuzate', () {
      const bad =
          '{"zones":[{"id":"z","name":"Z","description":"","sortOrder":1,"points":['
          '{"name":"A","positionM":100},{"name":"B","positionM":50}]}]}';
      var thrown = false;
      try {
        SeedData.parse(bad);
      } on FormatException {
        thrown = true;
      }
      expect(thrown, isTrue);
    });

    test('zona fara puncte este refuzata', () {
      const bad =
          '{"zones":[{"id":"z","name":"Z","description":"","sortOrder":1,"points":[]}]}';
      var thrown = false;
      try {
        SeedData.parse(bad);
      } on FormatException {
        thrown = true;
      }
      expect(thrown, isTrue);
    });
  });
}
