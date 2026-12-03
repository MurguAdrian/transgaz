import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:transgaz/data/local/file_pending_ops_store.dart';
import 'package:transgaz/domain/models/pending_op.dart';

PendingOp op(String id, int created) => PendingOp(
  opId: id,
  sessionId: 's1',
  pointId: 'p$created',
  passedAtMs: 5000 + created,
  enteredBy: 'Ion',
  enteredRole: 'engineer',
  manual: created.isEven,
  deviceId: 'd1',
  createdAtMs: created,
);

void main() {
  group('Stocare locala in fisier', () {
    test('salveaza, citeste dupa repornire, actualizeaza si sterge', () async {
      final dir = await Directory.systemTemp.createTemp('pig_store_');
      final file = File('${dir.path}/pending_ops.json');

      final store = FilePendingOpsStore(() async => file);
      await store.add(op('a', 1));
      await store.add(op('b', 2));
      await store.add(op('a', 1)); // dublura ignorata

      final reopened = FilePendingOpsStore(() async => file);
      final read = await reopened.readAll();
      expect(read.length, equals(2));
      expect(read.first.opId, equals('a'));
      expect(read[1].manual, isTrue);
      expect(read.first.passedAtMs, equals(5001));

      await reopened.update(
        read.first.copyWith(attempts: 3, failed: true, lastError: 'x'),
      );
      final updated = (await store.readAll()).first;
      expect(updated.attempts, equals(3));
      expect(updated.failed, isTrue);
      expect(updated.lastError, equals('x'));

      await store.remove('a');
      final left = await store.readAll();
      expect(left.length, equals(1));
      expect(left.first.opId, equals('b'));

      await dir.delete(recursive: true);
    });

    test('scrieri simultane nu pierd inregistrari', () async {
      final dir = await Directory.systemTemp.createTemp('pig_store_');
      final file = File('${dir.path}/pending_ops.json');
      final store = FilePendingOpsStore(() async => file);

      await Future.wait(<Future<void>>[
        for (var i = 1; i <= 20; i++) store.add(op('op$i', i)),
      ]);

      final read = await store.readAll();
      expect(read.length, equals(20));
      await dir.delete(recursive: true);
    });

    test(
      'fisier deteriorat: se porneste gol, iar fisierul vechi se pastreaza',
      () async {
        final dir = await Directory.systemTemp.createTemp('pig_store_');
        final file = File('${dir.path}/pending_ops.json');
        await file.writeAsString('{ nu este json');

        final store = FilePendingOpsStore(() async => file);
        expect((await store.readAll()).length, equals(0));

        final kept = dir
            .listSync()
            .whereType<File>()
            .where((f) => f.path.contains('corupt'))
            .toList();
        expect(kept.length, equals(1));

        await store.add(op('a', 1));
        expect((await store.readAll()).length, equals(1));
        await dir.delete(recursive: true);
      },
    );

    test('fisier lipsa: lista goala', () async {
      final dir = await Directory.systemTemp.createTemp('pig_store_');
      final store = FilePendingOpsStore(
        () async => File('${dir.path}/nu_exista.json'),
      );
      expect((await store.readAll()).length, equals(0));
      await dir.delete(recursive: true);
    });
  });
}
