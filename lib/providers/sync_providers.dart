import 'dart:async';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../data/local/file_pending_ops_store.dart';
import '../data/remote/firestore_record_remote.dart';
import '../domain/enums/user_role.dart';
import '../domain/models/pending_op.dart';
import '../services/sync/sync_service.dart';
import 'auth_providers.dart';

bool _isOnline(List<ConnectivityResult> results) =>
    results.any((r) => r != ConnectivityResult.none);

/// Coada de trimitere, pornita o singura data pentru toata aplicatia.
final syncServiceProvider = FutureProvider<SyncService>((ref) async {
  final service = SyncService(
    store: FilePendingOpsStore(() async {
      final dir = await getApplicationSupportDirectory();
      return File('${dir.path}${Platform.pathSeparator}pending_ops.json');
    }),
    remote: FirestoreRecordRemote(FirebaseFirestore.instance),
    canSync: () => ref.read(authControllerProvider)?.role.canRecord ?? false,
  );
  await service.init();

  final subscription = Connectivity().onConnectivityChanged.listen((_) {
    service.syncNow();
  });
  final timer = Timer.periodic(
    const Duration(seconds: 30),
    (_) => service.syncNow(),
  );

  ref.onDispose(() {
    subscription.cancel();
    timer.cancel();
    service.dispose();
  });

  unawaited(service.syncNow());
  return service;
});

/// Inregistrarile salvate local, inca netrimise.
final pendingOpsProvider = StreamProvider<List<PendingOp>>((ref) async* {
  final service = await ref.watch(syncServiceProvider.future);
  yield* service.watchPending();
});

/// Evenimente de sincronizare (conflicte, respingeri), pentru notificari.
final syncEventsProvider = StreamProvider<SyncEvent>((ref) async* {
  final service = await ref.watch(syncServiceProvider.future);
  yield* service.events;
});

/// Exista conexiune de retea.
final onlineProvider = StreamProvider<bool>((ref) async* {
  final connectivity = Connectivity();
  yield _isOnline(await connectivity.checkConnectivity());
  yield* connectivity.onConnectivityChanged.map(_isOnline);
});
