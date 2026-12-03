import '../../services/calculation/session_calculator.dart';
import 'pass_record.dart';
import 'pending_op.dart';
import 'point_result.dart';
import 'session_info.dart';
import 'session_point.dart';
import 'tracking_summary.dart';

/// Un punct gata de afisat: calcule + cine a introdus ora + starea sincronizarii.
class PointView {
  const PointView({
    required this.index,
    required this.result,
    this.enteredBy,
    this.manual = false,
    this.pending = false,
    this.failed = false,
    this.edited = false,
  });

  /// Numarul curent (de la 1).
  final int index;
  final PointResult result;
  final String? enteredBy;
  final bool manual;

  /// Ora este salvata doar pe acest dispozitiv, inca netrimisa.
  final bool pending;

  /// Trimiterea a fost respinsa de server.
  final bool failed;

  /// Ora a fost modificata de admin.
  final bool edited;

  SessionPoint get point => result.point;
}

/// Starea completa a unei sesiuni, pregatita pentru afisare.
class SessionView {
  const SessionView({
    required this.info,
    required this.points,
    required this.summary,
    required this.nextPointId,
    required this.lastRecordedIndex,
  });

  final SessionInfo info;
  final List<PointView> points;
  final TrackingSummary summary;

  /// Primul punct fara ora (urmatorul care trebuie inregistrat).
  final String? nextPointId;

  /// Indexul (de la 0) al ultimului punct cu ora, sau -1.
  final int lastRecordedIndex;

  /// Cea mai apropiata ora inregistrata inainte de punctul cu indexul [index] (de la 0).
  DateTime? previousTimeBefore(int index) {
    for (var i = index - 1; i >= 0; i--) {
      final t = points[i].result.passedAt;
      if (t != null) return t;
    }
    return null;
  }

  /// Cea mai apropiata ora inregistrata dupa punctul cu indexul [index] (de la 0).
  DateTime? nextTimeAfter(int index) {
    for (var i = index + 1; i < points.length; i++) {
      final t = points[i].result.passedAt;
      if (t != null) return t;
    }
    return null;
  }

  /// Pozitia minima permisa pentru punctul [index] (strict mai mare decat a celui anterior).
  int minPositionFor(int index) =>
      index <= 0 ? 0 : points[index - 1].point.positionM + 1;

  /// Pozitia maxima permisa pentru punctul [index] (strict mai mica decat a celui urmator), sau null.
  int? maxPositionFor(int index) =>
      index >= points.length - 1 ? null : points[index + 1].point.positionM - 1;

  /// Combina datele de pe server cu operatiunile locale in asteptare.
  /// Inregistrarea de pe server are prioritate fata de cea locala.
  factory SessionView.build({
    required SessionInfo info,
    required List<SessionPoint> points,
    required Map<String, PassRecord> records,
    required List<PendingOp> pending,
    SessionCalculator calculator = const SessionCalculator(),
  }) {
    final pendingByPoint = <String, PendingOp>{};
    for (final op in pending) {
      if (op.sessionId != info.id) continue;
      final existing = pendingByPoint[op.pointId];
      if (existing == null || op.createdAtMs < existing.createdAtMs) {
        pendingByPoint[op.pointId] = op;
      }
    }

    final times = <String, DateTime>{};
    for (final entry in records.entries) {
      times[entry.key] = entry.value.passedAt;
    }
    for (final entry in pendingByPoint.entries) {
      times.putIfAbsent(entry.key, () => entry.value.passedAt);
    }

    final calculation = calculator.calculate(
      points: points,
      passedAtByPointId: times,
    );

    final views = <PointView>[];
    String? nextId;
    var lastRecorded = -1;
    for (var i = 0; i < calculation.points.length; i++) {
      final result = calculation.points[i];
      final id = result.point.id;
      final record = records[id];
      final op = record == null ? pendingByPoint[id] : null;

      if (result.passedAt != null) {
        lastRecorded = i;
      } else {
        nextId ??= id;
      }

      views.add(
        PointView(
          index: i + 1,
          result: result,
          enteredBy: record?.enteredBy ?? op?.enteredBy,
          manual: record?.manual ?? op?.manual ?? false,
          pending: op != null,
          failed: op?.failed ?? false,
          edited: record?.edited ?? false,
        ),
      );
    }

    return SessionView(
      info: info,
      points: List<PointView>.unmodifiable(views),
      summary: calculation.summary,
      nextPointId: nextId,
      lastRecordedIndex: lastRecorded,
    );
  }
}
