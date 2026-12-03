import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/models/zone.dart';
import '../../services/seed/seed_data.dart';

/// Acces la zonele si punctele predefinite din Firestore.
class ZoneRepository {
  ZoneRepository(this._db);

  final FirebaseFirestore _db;

  /// Zonele, in timp real, in ordinea definita.
  Stream<List<Zone>> watchZones() {
    return _db
        .collection('zones')
        .orderBy('sortOrder')
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => Zone.fromMap(doc.id, doc.data()))
              .toList(growable: false),
        );
  }

  /// Incarca zonele si punctele predefinite care nu exista inca.
  /// Nu modifica niciodata o zona existenta. Cere internet (citeste de pe server).
  /// Intoarce numarul de zone create. Doar adminul are voie sa scrie.
  Future<int> seedMissing(SeedData seed) async {
    var created = 0;

    for (final zone in seed.zones) {
      final zoneRef = _db.collection('zones').doc(zone.id);
      final existing = await zoneRef.get(
        const GetOptions(source: Source.server),
      );
      if (existing.exists) continue;

      final batch = _db.batch();
      batch.set(zoneRef, <String, dynamic>{
        'name': zone.name,
        'description': zone.description,
        'sortOrder': zone.sortOrder,
        'activeSessionId': null,
      });
      for (final point in zone.points) {
        batch.set(zoneRef.collection('points').doc(point.id), <String, dynamic>{
          'name': point.name,
          'sector': 'Onești',
          'positionM': point.positionM,
          'sortOrder': point.order,
          'staff': <String>[],
          'deleted': false,
        });
      }
      await batch.commit();
      created++;
    }

    final configRef = _db.collection('config').doc('app');
    final config = await configRef.get(const GetOptions(source: Source.server));
    if (!config.exists) {
      await configRef.set(<String, dynamic>{
        'minVersion': '1.0.0',
        'currentVersion': '1.0.0',
        'updateMessage': '',
      });
    }

    return created;
  }

  /// Test de permisiuni: incearca o scriere intr-un document de proba din zone.
  /// Adminul trebuie sa poata (true), ceilalti nu (false).
  Future<bool> canWriteZones() async {
    final ref = _db.collection('zones').doc('_probe');
    try {
      await ref
          .set(<String, dynamic>{'probe': true})
          .timeout(const Duration(seconds: 15));
      await ref.delete().timeout(const Duration(seconds: 15));
      return true;
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') return false;
      rethrow;
    }
  }
}
