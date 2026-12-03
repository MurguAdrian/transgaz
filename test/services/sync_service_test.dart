import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:transgaz/domain/models/pending_op.dart';
import 'package:transgaz/services/sync/pending_ops_store.dart';
import 'package:transgaz/services/sync/record_remote.dart';
import 'package:transgaz/services/sync/sync_service.dart';

/// Server simulat: pastreaza o singura inregistrare pe punct, ca regulile reale.
class FakeRemote implements RecordRemote {
  bool online = true;
  bool rejectAll = false;
  final Map<String, PendingOp> records = <String, PendingOp>{};
  final List<PendingOp> conflicts = <PendingOp>[];
  final List<String> submitted = <String>[];

  @override
  Future<RemoteResult> submit(PendingOp op) async {
    if (!online) throw const RemoteTransientException('fara internet');
    if (rejectAll) throw const RemoteRejectedException('sesiune inchisa');
    submitted.add(op.opId);
    final key = '${op.sessionId}/${op.pointId}';
    final existing = records[key];
    if (existing == null) {
      records[key] = op;
      return RemoteResult.applied;
    }
    if (existing.opId == op.opId) return RemoteResult.alreadyApplied;
    if (!conflicts.any((c) => c.opId == op.opId)) conflicts.add(op);
    return RemoteResult.conflict;
  }
}

PendingOp makeOp(
  String id,
  String pointId, {
  int createdAtMs = 0,
  String by = 'Ion',
}) {
  return PendingOp(
    opId: id,
    sessionId: 's1',
    pointId: pointId,
    passedAtMs: 1000000 + createdAtMs,
    enteredBy: by,
    enteredRole: 'engineer',
    manual: false,
    deviceId: 'd1',
    createdAtMs: createdAtMs,
  );
}

Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 20));

void main() {
  group('Coada de sincronizare', () {
    test('10. inregistrarea facuta fara internet se trimite dupa revenirea conexiunii', () async {
      final store = InMemoryPendingOpsStore();
      final remote = FakeRemote()..online = false;
      final sync = SyncService(store: store, remote: remote);
      await sync.init();

      await sync.enqueue(makeOp('a', 'p1', createdAtMs: 1));
      await sync.enqueue(makeOp('b', 'p2', createdAtMs: 2));
      await settle();

      expect(sync.waitingCount, equals(2));
      expect((await store.readAll()).length, equals(2));
      expect(remote.records.length, equals(0));

      remote.online = true;
      await sync.syncNow();

      expect(sync.waitingCount, equals(0));
      expect((await store.readAll()).length, equals(0));
      expect(remote.records.length, equals(2));
      expect(remote.submitted.join(','), equals('a,b'));
      expect(sync.lastSyncAt, isNotNull);
      sync.dispose();
    });

    test('11. aceeasi cerere trimisa de doua ori nu produce dubluri', () async {
      final store = InMemoryPendingOpsStore();
      final remote = FakeRemote();
      final sync = SyncService(store: store, remote: remote);
      await sync.init();

      final op = makeOp('a', 'p1', createdAtMs: 1);
      final first = await sync.enqueue(op);
      final second = await sync.enqueue(op);
      await settle();

      expect(first, isTrue);
      expect(second, isFalse);
      expect(remote.records.length, equals(1));
      expect(remote.submitted.length, equals(1));

      // Retrimitere pe server a aceleiasi operatiuni (de exemplu dupa o eroare de retea
      // aparuta dupa salvare): serverul o recunoaste si nu o aplica din nou.
      final result = await remote.submit(op);
      expect(result, equals(RemoteResult.alreadyApplied));
      expect(remote.records.length, equals(1));
      sync.dispose();
    });

    test('12. conflict intre doua dispozitive: ora existenta ramane, cealalta se pastreaza separat', () async {
      final remote = FakeRemote();
      final syncA = SyncService(
        store: InMemoryPendingOpsStore(),
        remote: remote,
      );
      final syncB = SyncService(
        store: InMemoryPendingOpsStore(),
        remote: remote,
      );
      await syncA.init();
      await syncB.init();

      final events = <SyncEvent>[];
      final sub = syncB.events.listen(events.add);

      await syncA.enqueue(makeOp('a', 'p1', createdAtMs: 1, by: 'Ana'));
      await settle();
      await syncB.enqueue(makeOp('b', 'p1', createdAtMs: 2, by: 'Bogdan'));
      await settle();

      expect(remote.records['s1/p1']!.enteredBy, equals('Ana'));
      expect(remote.conflicts.length, equals(1));
      expect(remote.conflicts.first.enteredBy, equals('Bogdan'));
      expect(syncB.waitingCount, equals(0));
      expect(events.length, equals(1));
      expect(events.first.kind, equals(SyncEventKind.conflict));

      await sub.cancel();
      syncA.dispose();
      syncB.dispose();
    });

    test(
      'inregistrarea ramane in coada la eroare temporara si nu se pierde',
      () async {
        final store = InMemoryPendingOpsStore();
        final remote = FakeRemote()..online = false;
        final sync = SyncService(store: store, remote: remote);
        await sync.init();

        await sync.enqueue(makeOp('a', 'p1', createdAtMs: 1));
        await settle();
        await sync.syncNow();
        await sync.syncNow();

        final stored = await store.readAll();
        expect(stored.length, equals(1));
        expect(stored.first.attempts >= 2, isTrue);
        expect(stored.first.failed, isFalse);
        sync.dispose();
      },
    );

    test(
      'nu trimite nimic cat timp utilizatorul nu are voie sa inregistreze',
      () async {
        final store = InMemoryPendingOpsStore();
        final remote = FakeRemote();
        var allowed = false;
        final sync = SyncService(
          store: store,
          remote: remote,
          canSync: () => allowed,
        );
        await sync.init();

        await sync.enqueue(makeOp('a', 'p1', createdAtMs: 1));
        await settle();
        expect(remote.records.length, equals(0));
        expect(sync.waitingCount, equals(1));
        expect(sync.failedCount, equals(0));

        allowed = true;
        await sync.syncNow();
        expect(remote.records.length, equals(1));
        sync.dispose();
      },
    );

    test(
      'inregistrarile ramase de la o rulare anterioara se trimit la pornire',
      () async {
        final store = InMemoryPendingOpsStore();
        await store.add(makeOp('a', 'p1', createdAtMs: 1));
        final remote = FakeRemote();
        final sync = SyncService(store: store, remote: remote);
        await sync.init();
        expect(sync.waitingCount, equals(1));

        await sync.syncNow();
        expect(remote.records.length, equals(1));
        expect(sync.waitingCount, equals(0));
        sync.dispose();
      },
    );

    test('respingerea definitiva pastreaza inregistrarea marcata si se poate relua', () async {
      final store = InMemoryPendingOpsStore();
      final remote = FakeRemote()..rejectAll = true;
      final sync = SyncService(store: store, remote: remote);
      await sync.init();

      await sync.enqueue(makeOp('a', 'p1', createdAtMs: 1));
      await settle();

      expect(sync.failedCount, equals(1));
      expect(sync.waitingCount, equals(0));
      expect((await store.readAll()).length, equals(1));

      remote.rejectAll = false;
      await sync.syncNow();
      expect(remote.records.length, equals(0));

      await sync.retryFailed();
      expect(remote.records.length, equals(1));
      expect(sync.failedCount, equals(0));
      expect((await store.readAll()).length, equals(0));
      sync.dispose();
    });
  });
}
