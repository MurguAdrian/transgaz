/// Un punct de observare dintr-o sesiune (copie a punctului din zona de baza).
class SessionPoint {
  const SessionPoint({
    required this.id,
    required this.order,
    required this.name,
    required this.positionM,
    this.sector = 'Onești',
    this.staff = const <String>[],
    this.excluded = false,
    this.note,
  });

  /// Identificatorul este acelasi cu al punctului din zona (si cu al inregistrarii).
  final String id;

  /// Ordinea in lista (crescatoare, de la punctul de pornire spre sosire).
  final int order;
  final String sector;
  final String name;

  /// Pozitia pe conducta, in metri.
  final int positionM;

  /// Persoanele repartizate la acest punct.
  final List<String> staff;

  /// Punct exclus din calculul mediilor si totalurilor.
  final bool excluded;

  /// Observatia adminului pentru acest punct (de exemplu "PIG blocat 4 h").
  final String? note;

  factory SessionPoint.fromMap(String id, Map<String, dynamic> data) {
    final rawStaff = data['staff'];
    return SessionPoint(
      id: id,
      order: (data['sortOrder'] as num?)?.toInt() ?? 0,
      sector: (data['sector'] as String?) ?? 'Onești',
      name: (data['name'] as String?) ?? '',
      positionM: (data['positionM'] as num?)?.toInt() ?? 0,
      staff: rawStaff is List
          ? rawStaff.whereType<String>().toList(growable: false)
          : const <String>[],
      excluded: (data['excluded'] as bool?) ?? false,
      note: (data['note'] as String?) ?? (data['exclusionNote'] as String?),
    );
  }

  SessionPoint copyWith({
    int? order,
    String? name,
    int? positionM,
    List<String>? staff,
    bool? excluded,
    String? note,
    bool clearNote = false,
  }) {
    return SessionPoint(
      id: id,
      order: order ?? this.order,
      sector: sector,
      name: name ?? this.name,
      positionM: positionM ?? this.positionM,
      staff: staff ?? this.staff,
      excluded: excluded ?? this.excluded,
      note: clearNote ? null : (note ?? this.note),
    );
  }
}
