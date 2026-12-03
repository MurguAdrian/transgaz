/// Totalurile si indicatorii unei sesiuni.
class TrackingSummary {
  const TrackingSummary({
    required this.totalPoints,
    required this.completedPoints,
    required this.totalDistanceM,
    required this.totalSeconds,
    required this.blockedSeconds,
    required this.coveredDistanceM,
    required this.elapsedSeconds,
    required this.progress,
    this.averageSpeedMps,
    this.lastSpeedMps,
    this.launchAt,
    this.lastArrivalAt,
  });

  const TrackingSummary.empty({required this.totalPoints})
    : completedPoints = 0,
      totalDistanceM = 0,
      totalSeconds = 0,
      blockedSeconds = 0,
      coveredDistanceM = 0,
      elapsedSeconds = 0,
      progress = 0,
      averageSpeedMps = null,
      lastSpeedMps = null,
      launchAt = null,
      lastArrivalAt = null;

  final int totalPoints;
  final int completedPoints;

  /// Suma distantelor tronsoanelor incluse in calcul, in metri.
  final int totalDistanceM;

  /// Suma timpilor tronsoanelor incluse in calcul (timp de deplasare), in secunde.
  final double totalSeconds;

  /// Suma timpilor tronsoanelor care se termina intr-un punct exclus, in secunde.
  final double blockedSeconds;

  /// Distanta fizica parcursa de la punctul de pornire pana la ultimul punct
  /// inregistrat (include si tronsoanele excluse), in metri.
  final int coveredDistanceM;

  /// Timpul de la ora lansarii pana la ultima sosire, in secunde.
  final double elapsedSeconds;

  /// Progres intre 0 si 1, dupa pozitia ultimului punct inregistrat.
  final double progress;

  /// Viteza medie = distanta totala inclusa / timpul total inclus (nu media vitezelor).
  final double? averageSpeedMps;

  /// Viteza ultimului tronson inclus in calcul.
  final double? lastSpeedMps;

  /// Ora lansarii: ora primului punct din lista.
  final DateTime? launchAt;

  /// Ora ultimului punct cu ora inregistrata.
  final DateTime? lastArrivalAt;

  bool get isComplete => totalPoints > 0 && completedPoints == totalPoints;
}
