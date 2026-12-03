import '../../domain/models/point_result.dart';
import '../../domain/models/session_point.dart';
import '../../domain/models/tracking_summary.dart';

/// Rezultatul complet al calculului pentru o sesiune.
class SessionCalculation {
  const SessionCalculation({required this.points, required this.summary});

  final List<PointResult> points;
  final TrackingSummary summary;
}

/// Serviciu de calcul fara dependente de interfata sau de baza de date.
///
/// Nu modifica niciodata orele primite: doar le citeste.
/// Regula tronsonului: distanta si timpul se calculeaza fata de punctul
/// anterior care are ora inregistrata. Daca toate punctele au ora, acesta
/// este chiar punctul anterior din lista.
class SessionCalculator {
  const SessionCalculator();

  SessionCalculation calculate({
    required List<SessionPoint> points,
    required Map<String, DateTime> passedAtByPointId,
  }) {
    final ordered = List<SessionPoint>.of(points)
      ..sort((a, b) => a.order.compareTo(b.order));

    if (ordered.isEmpty) {
      return const SessionCalculation(
        points: <PointResult>[],
        summary: TrackingSummary.empty(totalPoints: 0),
      );
    }

    final results = <PointResult>[];
    SessionPoint? anchorPoint;
    DateTime? anchorTime;

    for (final point in ordered) {
      final passedAt = passedAtByPointId[point.id];

      if (passedAt == null) {
        results.add(
          PointResult(
            point: point,
            passedAt: null,
            isAnchor: false,
            status: SegmentStatus.none,
          ),
        );
        continue;
      }

      if (anchorPoint == null || anchorTime == null) {
        results.add(
          PointResult(
            point: point,
            passedAt: passedAt,
            isAnchor: true,
            status: SegmentStatus.none,
          ),
        );
        anchorPoint = point;
        anchorTime = passedAt;
        continue;
      }

      final distanceM = point.positionM - anchorPoint.positionM;
      final seconds =
          passedAt.difference(anchorTime).inMicroseconds / 1000000.0;

      SegmentStatus status;
      double? speed;
      if (seconds < 0) {
        status = SegmentStatus.negativeTime;
      } else if (seconds == 0) {
        status = SegmentStatus.zeroTime;
      } else if (distanceM <= 0) {
        status = SegmentStatus.invalidDistance;
      } else {
        status = SegmentStatus.ok;
        speed = distanceM / seconds;
      }

      results.add(
        PointResult(
          point: point,
          passedAt: passedAt,
          isAnchor: false,
          status: status,
          distanceM: distanceM,
          seconds: seconds,
          speedMps: speed,
        ),
      );

      anchorPoint = point;
      anchorTime = passedAt;
    }

    return SessionCalculation(
      points: List<PointResult>.unmodifiable(results),
      summary: _summarize(ordered, results),
    );
  }

  TrackingSummary _summarize(
    List<SessionPoint> ordered,
    List<PointResult> results,
  ) {
    var totalDistanceM = 0;
    var totalSeconds = 0.0;
    var blockedSeconds = 0.0;
    double? lastSpeed;

    for (final r in results) {
      if (r.includedInTotals) {
        totalDistanceM += r.distanceM!;
        totalSeconds += r.seconds!;
        lastSpeed = r.speedMps;
      } else if (r.isBlocked) {
        blockedSeconds += r.seconds!;
      }
    }

    final recorded = results.where((r) => r.passedAt != null).toList();
    final launchAt = results.first.passedAt;
    final lastArrival = recorded.isEmpty ? null : recorded.last.passedAt;

    var coveredDistanceM = 0;
    var elapsedSeconds = 0.0;
    var progress = 0.0;

    if (recorded.isNotEmpty) {
      final startPosition = ordered.first.positionM;
      final endPosition = ordered.last.positionM;
      coveredDistanceM = recorded.last.point.positionM - startPosition;
      if (coveredDistanceM < 0) coveredDistanceM = 0;

      final span = endPosition - startPosition;
      if (span > 0) {
        progress = (coveredDistanceM / span).clamp(0.0, 1.0).toDouble();
      }

      if (launchAt != null && lastArrival != null) {
        final e = lastArrival.difference(launchAt).inMicroseconds / 1000000.0;
        elapsedSeconds = e < 0 ? 0.0 : e;
      }
    }

    return TrackingSummary(
      totalPoints: ordered.length,
      completedPoints: recorded.length,
      totalDistanceM: totalDistanceM,
      totalSeconds: totalSeconds,
      blockedSeconds: blockedSeconds,
      coveredDistanceM: coveredDistanceM,
      elapsedSeconds: elapsedSeconds,
      progress: progress,
      averageSpeedMps: totalSeconds > 0 ? totalDistanceM / totalSeconds : null,
      lastSpeedMps: lastSpeed,
      launchAt: launchAt,
      lastArrivalAt: lastArrival,
    );
  }
}
