import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/models/pending_op.dart';
import '../../services/sync/record_remote.dart';

/// Trimite inregistrarile in Firestore, fiecare intr-o tranzactie:
/// - daca punctul nu are inca ora, o salveaza;
/// - daca exista deja aceeasi operatiune, nu face nimic (retrimitere sigura);
/// - daca punctul are deja ora de la alta operatiune, NU o suprascrie, ci
///   pastreaza inregistrarea noua in `conflicts`.
class FirestoreRecordRemote implements RecordRemote {
  FirestoreRecordRemote(this._db);

  final FirebaseFirestore _db;

  @override
  Future<RemoteResult> submit(PendingOp op) async {
    final session = _db.collection('sessions').doc(op.sessionId);
    final recordRef = session.collection('records').doc(op.pointId);
    final conflictRef = session.collection('conflicts').doc(op.opId);

    try {
      return await _db
          .runTransaction<RemoteResult>((tx) async {
            final record = await tx.get(recordRef);
            if (record.exists) {
              final existingOp = record.data()?['opId'];
              if (existingOp == op.opId) return RemoteResult.alreadyApplied;

              final conflict = await tx.get(conflictRef);
              if (!conflict.exists) {
                tx.set(conflictRef, <String, dynamic>{
                  'pointId': op.pointId,
                  'passedAt': Timestamp.fromMillisecondsSinceEpoch(
                    op.passedAtMs,
                  ),
                  'enteredBy': op.enteredBy,
                  'enteredRole': op.enteredRole,
                  'deviceId': op.deviceId,
                  'opId': op.opId,
                  'keptOpId': existingOp,
                  'receivedAt': FieldValue.serverTimestamp(),
                  'resolution': 'kept_existing',
                });
              }
              return RemoteResult.conflict;
            }

            final passedAt = Timestamp.fromMillisecondsSinceEpoch(
              op.passedAtMs,
            );
            tx.set(recordRef, <String, dynamic>{
              'passedAt': passedAt,
              'originalPassedAt': passedAt,
              'receivedAt': FieldValue.serverTimestamp(),
              'clientSentAt': Timestamp.now(),
              'enteredBy': op.enteredBy,
              'enteredRole': op.enteredRole,
              'deviceId': op.deviceId,
              'opId': op.opId,
              'manual': op.manual,
            });
            return RemoteResult.applied;
          })
          .timeout(const Duration(seconds: 20));
    } on TimeoutException {
      throw const RemoteTransientException('Timp depășit');
    } on FirebaseException catch (e) {
      switch (e.code) {
        case 'permission-denied':
          throw RemoteRejectedException(
            'Respinsă de server (sesiune închisă, punct anterior neînregistrat sau fără drepturi).',
          );
        case 'invalid-argument':
        case 'failed-precondition':
          throw RemoteRejectedException('Respinsă de server (${e.code}).');
        default:
          throw RemoteTransientException(e.code);
      }
    }
  }
}
