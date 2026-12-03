import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/models/pass_record.dart';
import '../../domain/models/session_info.dart';
import '../../domain/models/session_point.dart';
import '../../domain/models/zone.dart';

/// Acces la sesiuni, punctele lor si inregistrari in Firestore.
class SessionRepository {
  SessionRepository(this._db);

  final FirebaseFirestore _db;

  static const Duration _commitTimeout = Duration(seconds: 15);

  CollectionReference<Map<String, dynamic>> get _sessions =>
      _db.collection('sessions');

  DateTime? _date(Object? value) => value is Timestamp ? value.toDate() : null;

  SessionInfo _info(String id, Map<String, dynamic> d) {
    return SessionInfo(
      id: id,
      zoneId: (d['zoneId'] as String?) ?? '',
      zoneName: (d['zoneName'] as String?) ?? '',
      status: (d['status'] as String?) ?? 'closed',
      startedBy: (d['startedBy'] as String?) ?? '',
      startedAt: _date(d['startedAt']),
      closedAt: _date(d['closedAt']),
      closedBy: d['closedBy'] as String?,
    );
  }

  /// Sesiunile unei zone, cele mai noi primele.
  Stream<List<SessionInfo>> watchZoneSessions(String zoneId) {
    return _sessions
        .where('zoneId', isEqualTo: zoneId)
        .orderBy('startedAt', descending: true)
        .snapshots()
        .map(
          (s) => s.docs
              .map((doc) => _info(doc.id, doc.data()))
              .toList(growable: false),
        );
  }

  Stream<SessionInfo?> watchSession(String sessionId) {
    return _sessions.doc(sessionId).snapshots().map((doc) {
      final data = doc.data();
      if (!doc.exists || data == null) return null;
      return _info(doc.id, data);
    });
  }

  Stream<List<SessionPoint>> watchPoints(String sessionId) {
    return _sessions
        .doc(sessionId)
        .collection('points')
        .orderBy('sortOrder')
        .snapshots()
        .map(
          (s) => s.docs
              .where((doc) => doc.data()['removed'] != true)
              .map((doc) => SessionPoint.fromMap(doc.id, doc.data()))
              .toList(growable: false),
        );
  }

  Stream<Map<String, PassRecord>> watchRecords(String sessionId) {
    return _sessions.doc(sessionId).collection('records').snapshots().map((s) {
      final map = <String, PassRecord>{};
      for (final doc in s.docs) {
        final d = doc.data();
        final passedAt = _date(d['passedAt']);
        if (passedAt == null) continue;
        map[doc.id] = PassRecord(
          pointId: doc.id,
          passedAt: passedAt,
          enteredBy: (d['enteredBy'] as String?) ?? '',
          enteredRole: (d['enteredRole'] as String?) ?? '',
          manual: (d['manual'] as bool?) ?? false,
          opId: (d['opId'] as String?) ?? '',
          receivedAt: _date(d['receivedAt']),
          editedBy: d['editedBy'] as String?,
          editedAt: _date(d['editedAt']),
        );
      }
      return map;
    });
  }

  /// Porneste o sesiune noua (doar admin). Copiaza punctele zonei in sesiune,
  /// intr-o singura operatiune atomica. Fiecare punct retine punctul anterior
  /// (`prevPointId`), ca serverul sa poata impune ordinea inregistrarilor.
  /// Cere internet.
  Future<String> startSession({
    required Zone zone,
    required String startedBy,
  }) async {
    const server = GetOptions(source: Source.server);
    final zoneRef = _db.collection('zones').doc(zone.id);

    final zoneSnap = await zoneRef.get(server);
    final activeId = zoneSnap.data()?['activeSessionId'] as String?;
    if (activeId != null) {
      final active = await _sessions.doc(activeId).get(server);
      if (active.exists && active.data()?['status'] == 'active') {
        throw StateError('Zona are deja o sesiune activă.');
      }
    }

    final pointsSnap = await zoneRef
        .collection('points')
        .orderBy('sortOrder')
        .get(server);
    final points = pointsSnap.docs
        .where((d) => d.data()['deleted'] != true)
        .toList();
    if (points.isEmpty) {
      throw StateError(
        'Zona nu are puncte. Încarcă mai întâi punctele predefinite.',
      );
    }

    final sessionRef = _sessions.doc();
    final batch = _db.batch();
    batch.set(sessionRef, <String, dynamic>{
      'zoneId': zone.id,
      'zoneName': zone.name,
      'status': 'active',
      'startedAt': FieldValue.serverTimestamp(),
      'startedBy': startedBy,
      'closedAt': null,
      'closedBy': null,
    });
    String? previousId;
    for (final point in points) {
      final d = point.data();
      batch.set(
        sessionRef.collection('points').doc(point.id),
        <String, dynamic>{
          'name': d['name'],
          'sector': d['sector'] ?? 'Onești',
          'positionM': d['positionM'],
          'sortOrder': d['sortOrder'],
          'staff': d['staff'] ?? <String>[],
          'excluded': false,
          'note': null,
          'removed': false,
          'sourcePointId': point.id,
          'prevPointId': previousId,
        },
      );
      previousId = point.id;
    }
    batch.update(zoneRef, <String, dynamic>{'activeSessionId': sessionRef.id});
    await batch.commit();
    return sessionRef.id;
  }

  /// Inchide sesiunea (doar admin).
  Future<void> closeSession({
    required String sessionId,
    required String zoneId,
    required String closedBy,
  }) async {
    final batch = _db.batch();
    batch.update(_sessions.doc(sessionId), <String, dynamic>{
      'status': 'closed',
      'closedAt': FieldValue.serverTimestamp(),
      'closedBy': closedBy,
    });
    batch.update(_db.collection('zones').doc(zoneId), <String, dynamic>{
      'activeSessionId': null,
    });
    await batch.commit();
  }

  /// Seteaza personalul de la un punct, in sesiune si in zona (pentru sesiunile viitoare).
  Future<void> updateStaff({
    required String sessionId,
    required String zoneId,
    required String pointId,
    required List<String> staff,
  }) async {
    final batch = _db.batch();
    batch.update(
      _sessions.doc(sessionId).collection('points').doc(pointId),
      <String, dynamic>{'staff': staff},
    );
    batch.update(
      _db.collection('zones').doc(zoneId).collection('points').doc(pointId),
      <String, dynamic>{'staff': staff},
    );
    await batch.commit();
  }

  // ---------------------------------------------------------------------------
  // Actiuni de administrare. Fiecare actiune este scrisa impreuna cu o intrare
  // in jurnalul administrativ (`audit`), intr-o singura operatiune atomica.
  // ---------------------------------------------------------------------------

  void _audit(
    WriteBatch batch,
    String sessionId, {
    required String action,
    required String by,
    String? pointId,
    String? pointName,
    Object? before,
    Object? after,
  }) {
    batch.set(
      _sessions.doc(sessionId).collection('audit').doc(),
      <String, dynamic>{
        'at': FieldValue.serverTimestamp(),
        'by': by,
        'role': 'admin',
        'action': action,
        'pointId': pointId,
        'pointName': pointName,
        'before': before,
        'after': after,
      },
    );
  }

  Future<void> _commit(WriteBatch batch) =>
      batch.commit().timeout(_commitTimeout);

  /// Modifica ora unei inregistrari existente. Ora originala ramane salvata.
  Future<void> editRecordTime({
    required String sessionId,
    required String pointId,
    required String pointName,
    required DateTime oldTime,
    required DateTime newTime,
    required String by,
  }) {
    final batch = _db.batch();
    batch.update(
      _sessions.doc(sessionId).collection('records').doc(pointId),
      <String, dynamic>{
        'passedAt': Timestamp.fromDate(newTime),
        'editedBy': by,
        'editedAt': FieldValue.serverTimestamp(),
      },
    );
    _audit(
      batch,
      sessionId,
      action: 'edit_time',
      by: by,
      pointId: pointId,
      pointName: pointName,
      before: Timestamp.fromDate(oldTime),
      after: Timestamp.fromDate(newTime),
    );
    return _commit(batch);
  }

  /// Sterge ora unui punct (punctul revine la „in asteptare"). Valoarea veche ramane in jurnal.
  Future<void> deleteRecord({
    required String sessionId,
    required String pointId,
    required String pointName,
    required DateTime oldTime,
    required String by,
  }) {
    final batch = _db.batch();
    batch.delete(_sessions.doc(sessionId).collection('records').doc(pointId));
    _audit(
      batch,
      sessionId,
      action: 'delete_time',
      by: by,
      pointId: pointId,
      pointName: pointName,
      before: Timestamp.fromDate(oldTime),
    );
    return _commit(batch);
  }

  /// Seteaza excluderea din calcul si observatia unui punct.
  Future<void> updateExclusion({
    required String sessionId,
    required String pointId,
    required String pointName,
    required bool excluded,
    required String? note,
    required bool wasExcluded,
    required String? oldNote,
    required String by,
  }) {
    final batch = _db.batch();
    batch.update(
      _sessions.doc(sessionId).collection('points').doc(pointId),
      <String, dynamic>{'excluded': excluded, 'note': note},
    );
    _audit(
      batch,
      sessionId,
      action: 'exclusion',
      by: by,
      pointId: pointId,
      pointName: pointName,
      before: <String, dynamic>{'excluded': wasExcluded, 'note': oldNote},
      after: <String, dynamic>{'excluded': excluded, 'note': note},
    );
    return _commit(batch);
  }

  /// Modifica pozitia unui punct (distanta fata de vecini), doar in aceasta sesiune.
  Future<void> updatePosition({
    required String sessionId,
    required String pointId,
    required String pointName,
    required int oldPositionM,
    required int newPositionM,
    required String by,
  }) {
    final batch = _db.batch();
    batch.update(
      _sessions.doc(sessionId).collection('points').doc(pointId),
      <String, dynamic>{'positionM': newPositionM},
    );
    _audit(
      batch,
      sessionId,
      action: 'edit_position',
      by: by,
      pointId: pointId,
      pointName: pointName,
      before: oldPositionM,
      after: newPositionM,
    );
    return _commit(batch);
  }
}
