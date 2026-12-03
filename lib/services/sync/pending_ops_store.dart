import '../../domain/models/pending_op.dart';

/// Spatiul local in care se pastreaza inregistrarile netrimise.
abstract class PendingOpsStore {
  Future<List<PendingOp>> readAll();
  Future<void> add(PendingOp op);
  Future<void> update(PendingOp op);
  Future<void> remove(String opId);
}

/// Varianta in memorie (pentru teste).
class InMemoryPendingOpsStore implements PendingOpsStore {
  final List<PendingOp> _ops = <PendingOp>[];

  @override
  Future<List<PendingOp>> readAll() async => List<PendingOp>.of(_ops);

  @override
  Future<void> add(PendingOp op) async {
    if (_ops.any((o) => o.opId == op.opId)) return;
    _ops.add(op);
  }

  @override
  Future<void> update(PendingOp op) async {
    final i = _ops.indexWhere((o) => o.opId == op.opId);
    if (i >= 0) _ops[i] = op;
  }

  @override
  Future<void> remove(String opId) async {
    _ops.removeWhere((o) => o.opId == opId);
  }
}
