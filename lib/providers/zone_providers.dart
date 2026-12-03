import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/repositories/zone_repository.dart';
import '../domain/models/zone.dart';

final zoneRepositoryProvider = Provider<ZoneRepository>(
  (ref) => ZoneRepository(FirebaseFirestore.instance),
);

/// Zonele in timp real. Se reabonneaza automat cand ecranul se redeschide.
final zonesProvider = StreamProvider.autoDispose<List<Zone>>(
  (ref) => ref.watch(zoneRepositoryProvider).watchZones(),
);
