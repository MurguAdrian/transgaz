import 'session_point.dart';

/// Starea calculului pentru tronsonul care se termina la un punct.
enum SegmentStatus {
  /// Fara tronson: punct fara ora inregistrata sau primul punct inregistrat.
  none,

  /// Tronson calculat corect.
  ok,

  /// Timp zero: viteza nu se calculeaza.
  zeroTime,

  /// Ora este anterioara punctului precedent: viteza nu se calculeaza.
  negativeTime,

  /// Distanta zero sau negativa: viteza nu se calculeaza.
  invalidDistance,
}

/// Rezultatul calculului pentru un punct al sesiunii.
class PointResult {
  const PointResult({
    required this.point,
    required this.passedAt,
    required this.isAnchor,
    required this.status,
    this.distanceM,
    this.seconds,
    this.speedMps,
  });

  final SessionPoint point;

  /// Ora trecerii (null daca punctul nu are inca ora).
  final DateTime? passedAt;

  /// Primul punct cu ora inregistrata: nu are distanta, timp sau viteza.
  final bool isAnchor;

  final SegmentStatus status;

  /// Distanta fata de punctul anterior cu ora inregistrata, in metri.
  final int? distanceM;

  /// Timpul fata de punctul anterior cu ora inregistrata, in secunde.
  final double? seconds;

  /// Viteza pe tronson, in m/s (null cand timpul sau distanta sunt invalide).
  final double? speedMps;

  double? get minutes => seconds == null ? null : seconds! / 60.0;
  double? get hours => seconds == null ? null : seconds! / 3600.0;

  bool get hasTime => passedAt != null;

  /// Tronsonul intra in medii si totaluri.
  bool get includedInTotals => status == SegmentStatus.ok && !point.excluded;

  /// Tronsonul este valid dar punctul este exclus (timp de blocare).
  bool get isBlocked => status == SegmentStatus.ok && point.excluded;
}
