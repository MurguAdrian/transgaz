import 'dart:convert';

/// Un punct predefinit din fisierul de initializare.
class SeedPoint {
  const SeedPoint({
    required this.id,
    required this.order,
    required this.name,
    required this.positionM,
  });

  final String id;
  final int order;
  final String name;
  final int positionM;
}

/// O zona predefinita din fisierul de initializare.
class SeedZone {
  const SeedZone({
    required this.id,
    required this.name,
    required this.description,
    required this.sortOrder,
    required this.points,
  });

  final String id;
  final String name;
  final String description;
  final int sortOrder;
  final List<SeedPoint> points;
}

/// Zonele si punctele predefinite, citite din assets/seed/zones.json
/// (sursa unica a datelor initiale).
class SeedData {
  const SeedData(this.zones);

  static const String assetPath = 'assets/seed/zones.json';

  final List<SeedZone> zones;

  int get totalPoints => zones.fold<int>(0, (sum, z) => sum + z.points.length);

  /// Citeste si valideaza continutul fisierului. Arunca [FormatException]
  /// la orice abatere (puncte lipsa, pozitii neordonate, identificatori dubli).
  factory SeedData.parse(String jsonText) {
    final dynamic decoded = jsonDecode(jsonText);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Fisierul de initializare nu este valid.');
    }
    final rawZones = decoded['zones'];
    if (rawZones is! List || rawZones.isEmpty) {
      throw const FormatException('Fisierul nu contine zone.');
    }

    final zoneIds = <String>{};
    final zones = <SeedZone>[];

    for (final rawZone in rawZones) {
      if (rawZone is! Map<String, dynamic>) {
        throw const FormatException(
          'Zona invalida in fisierul de initializare.',
        );
      }
      final id = rawZone['id'];
      final name = rawZone['name'];
      final description = rawZone['description'];
      final sortOrder = rawZone['sortOrder'];
      final rawPoints = rawZone['points'];

      if (id is! String || id.isEmpty || !zoneIds.add(id)) {
        throw FormatException('Identificator de zona lipsa sau dublat: $id');
      }
      if (name is! String || name.trim().isEmpty) {
        throw FormatException('Zona $id nu are denumire.');
      }
      if (description is! String) {
        throw FormatException('Zona $name nu are descriere.');
      }
      if (sortOrder is! int) {
        throw FormatException('Zona $name nu are ordine.');
      }
      if (rawPoints is! List || rawPoints.isEmpty) {
        throw FormatException('Zona $name nu are puncte.');
      }

      final points = <SeedPoint>[];
      var previous = -1;
      for (var i = 0; i < rawPoints.length; i++) {
        final rawPoint = rawPoints[i];
        if (rawPoint is! Map<String, dynamic>) {
          throw FormatException('Punct invalid in zona $name.');
        }
        final pointName = rawPoint['name'];
        final positionM = rawPoint['positionM'];
        if (pointName is! String || pointName.trim().isEmpty) {
          throw FormatException('Punct fara denumire in zona $name.');
        }
        if (positionM is! int || positionM <= previous) {
          throw FormatException(
            'Pozitie invalida sau neordonata: $name / $pointName',
          );
        }
        previous = positionM;
        final number = (i + 1).toString().padLeft(2, '0');
        points.add(
          SeedPoint(
            id: '$id-p$number',
            order: i + 1,
            name: pointName,
            positionM: positionM,
          ),
        );
      }

      zones.add(
        SeedZone(
          id: id,
          name: name,
          description: description,
          sortOrder: sortOrder,
          points: List<SeedPoint>.unmodifiable(points),
        ),
      );
    }

    return SeedData(List<SeedZone>.unmodifiable(zones));
  }
}
