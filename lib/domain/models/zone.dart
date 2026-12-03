/// O zona de conducta (de exemplu Sud 32).
class Zone {
  const Zone({
    required this.id,
    required this.name,
    required this.description,
    required this.sortOrder,
    this.activeSessionId,
  });

  final String id;
  final String name;
  final String description;
  final int sortOrder;

  /// Sesiunea activa a zonei, daca exista.
  final String? activeSessionId;

  factory Zone.fromMap(String id, Map<String, dynamic> data) {
    return Zone(
      id: id,
      name: (data['name'] as String?) ?? '',
      description: (data['description'] as String?) ?? '',
      sortOrder: (data['sortOrder'] as num?)?.toInt() ?? 0,
      activeSessionId: data['activeSessionId'] as String?,
    );
  }
}
