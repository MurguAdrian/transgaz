/// Un rand din raport (un punct al sesiunii).
class ReportRow {
  const ReportRow({
    required this.index,
    required this.name,
    required this.sector,
    required this.staff,
    required this.positionM,
    required this.excluded,
    required this.isStart,
    required this.remark,
    this.distanceM,
    this.passedAt,
    this.seconds,
    this.speedMps,
  });

  final int index;
  final String name;
  final String sector;
  final List<String> staff;
  final int positionM;
  final int? distanceM;
  final DateTime? passedAt;
  final double? seconds;
  final double? speedMps;
  final bool excluded;

  /// Punctul de pornire (nu are distanta, timp sau viteza).
  final bool isStart;

  /// Observatii: starea punctului si observatia adminului.
  final String remark;

  double? get minutes => seconds == null ? null : seconds! / 60.0;
  double? get hours => seconds == null ? null : seconds! / 3600.0;
}

/// Datele unui raport, gata de scris in Excel sau in text.
class ReportData {
  const ReportData({
    required this.sessionId,
    required this.zoneId,
    required this.zoneName,
    required this.sessionActive,
    required this.generatedAt,
    required this.generatedBy,
    required this.rows,
    required this.totalPoints,
    required this.completedPoints,
    required this.totalDistanceM,
    required this.coveredDistanceM,
    required this.totalSeconds,
    required this.blockedSeconds,
    this.sessionStartedAt,
    this.sessionClosedAt,
    this.launchAt,
    this.lastArrivalAt,
    this.averageSpeedMps,
  });

  final String sessionId;
  final String zoneId;
  final String zoneName;
  final bool sessionActive;
  final DateTime? sessionStartedAt;
  final DateTime? sessionClosedAt;
  final DateTime generatedAt;
  final String generatedBy;
  final List<ReportRow> rows;

  final int totalPoints;
  final int completedPoints;

  /// Suma distantelor incluse in calcul, in metri.
  final int totalDistanceM;

  /// Distanta fizica parcursa pana la ultimul punct inregistrat, in metri.
  final int coveredDistanceM;

  /// Timpul de deplasare (tronsoane incluse), in secunde.
  final double totalSeconds;

  /// Timpul de blocare (tronsoane excluse), in secunde.
  final double blockedSeconds;
  final DateTime? launchAt;
  final DateTime? lastArrivalAt;
  final double? averageSpeedMps;

  /// Data raportului: ziua lansarii, sau a pornirii sesiunii.
  DateTime? get reportDate => launchAt ?? sessionStartedAt;
}
