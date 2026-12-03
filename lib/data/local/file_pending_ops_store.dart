import 'dart:convert';
import 'dart:io';

import '../../domain/models/pending_op.dart';
import '../../services/sync/pending_ops_store.dart';

/// Pastreaza coada de inregistrari netrimise intr-un fisier JSON.
/// Scrierea este atomica (fisier temporar + redenumire), deci o inchidere
/// brusca a aplicatiei nu strica fisierul. Un fisier deteriorat este pastrat
/// sub alt nume, nu sters.
class FilePendingOpsStore implements PendingOpsStore {
  FilePendingOpsStore(this._fileProvider);

  final Future<File> Function() _fileProvider;
  Future<void> _lock = Future<void>.value();

  /// Executa operatiunile una dupa alta (fara suprapuneri).
  Future<T> _synchronized<T>(Future<T> Function() action) {
    final previous = _lock;
    final result = previous.then<T>((_) => action());
    _lock = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }

  Future<List<PendingOp>> _load(File file) async {
    if (!await file.exists()) return <PendingOp>[];
    try {
      final text = await file.readAsString();
      if (text.trim().isEmpty) return <PendingOp>[];
      final decoded = jsonDecode(text);
      if (decoded is! List) throw const FormatException('Format invalid');
      return decoded
          .map((e) => PendingOp.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      final stamp = DateTime.now().millisecondsSinceEpoch;
      try {
        await file.rename('${file.path}.corupt-$stamp');
      } catch (_) {}
      return <PendingOp>[];
    }
  }

  Future<void> _save(File file, List<PendingOp> ops) async {
    await file.parent.create(recursive: true);
    final temp = File('${file.path}.tmp');
    await temp.writeAsString(
      jsonEncode(ops.map((o) => o.toJson()).toList()),
      flush: true,
    );
    try {
      await temp.rename(file.path);
    } on FileSystemException {
      if (await file.exists()) await file.delete();
      await temp.rename(file.path);
    }
  }

  @override
  Future<List<PendingOp>> readAll() => _synchronized(() async {
    final file = await _fileProvider();
    return _load(file);
  });

  @override
  Future<void> add(PendingOp op) => _synchronized(() async {
    final file = await _fileProvider();
    final ops = await _load(file);
    if (ops.any((o) => o.opId == op.opId)) return;
    ops.add(op);
    await _save(file, ops);
  });

  @override
  Future<void> update(PendingOp op) => _synchronized(() async {
    final file = await _fileProvider();
    final ops = await _load(file);
    final i = ops.indexWhere((o) => o.opId == op.opId);
    if (i < 0) return;
    ops[i] = op;
    await _save(file, ops);
  });

  @override
  Future<void> remove(String opId) => _synchronized(() async {
    final file = await _fileProvider();
    final ops = await _load(file);
    ops.removeWhere((o) => o.opId == opId);
    await _save(file, ops);
  });
}
