import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/repositories/session_repository.dart';
import '../domain/models/pass_record.dart';
import '../domain/models/session_info.dart';
import '../domain/models/session_point.dart';
import '../domain/models/session_view.dart';
import 'sync_providers.dart';

final sessionRepositoryProvider = Provider<SessionRepository>(
  (ref) => SessionRepository(FirebaseFirestore.instance),
);

/// Sesiunile unei zone, in timp real.
final zoneSessionsProvider = StreamProvider.autoDispose
    .family<List<SessionInfo>, String>(
      (ref, zoneId) =>
          ref.watch(sessionRepositoryProvider).watchZoneSessions(zoneId),
    );

final _sessionInfoProvider = StreamProvider.autoDispose
    .family<SessionInfo?, String>(
      (ref, id) => ref.watch(sessionRepositoryProvider).watchSession(id),
    );

final _sessionPointsProvider = StreamProvider.autoDispose
    .family<List<SessionPoint>, String>(
      (ref, id) => ref.watch(sessionRepositoryProvider).watchPoints(id),
    );

final _sessionRecordsProvider = StreamProvider.autoDispose
    .family<Map<String, PassRecord>, String>(
      (ref, id) => ref.watch(sessionRepositoryProvider).watchRecords(id),
    );

/// Starea completa a unei sesiuni: date de pe server + inregistrari locale
/// in asteptare, cu toate calculele facute.
final sessionViewProvider = Provider.autoDispose
    .family<AsyncValue<SessionView?>, String>((ref, id) {
      final info = ref.watch(_sessionInfoProvider(id));
      final points = ref.watch(_sessionPointsProvider(id));
      final records = ref.watch(_sessionRecordsProvider(id));
      final pending = ref.watch(pendingOpsProvider);

      for (final a in <AsyncValue<Object?>>[info, points, records]) {
        if (a.hasError) {
          return AsyncError<SessionView?>(
            a.error!,
            a.stackTrace ?? StackTrace.current,
          );
        }
      }
      if (!info.hasValue || !points.hasValue || !records.hasValue) {
        return const AsyncLoading<SessionView?>();
      }

      final infoValue = info.value;
      if (infoValue == null) return const AsyncData<SessionView?>(null);

      return AsyncData<SessionView?>(
        SessionView.build(
          info: infoValue,
          points: points.value ?? const <SessionPoint>[],
          records: records.value ?? const <String, PassRecord>{},
          pending: pending.value ?? const [],
        ),
      );
    });
