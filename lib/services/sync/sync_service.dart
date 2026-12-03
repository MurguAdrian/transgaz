import 'dart:async';

import '../../domain/models/pending_op.dart';
import 'pending_ops_store.dart';
import 'record_remote.dart';

enum SyncEventKind { applied, conflict, rejected }

/// Un eveniment de sincronizare, folosit pentru a anunta utilizatorul.
class SyncEvent {
  const SyncEvent({required this.kind, required this.op, this.message});

  final SyncEventKind kind;
  final PendingOp op;
  final String? message;
}

/// Coada de trimitere a inregistrarilor.
///
/// Reguli:
/// - fiecare inregistrare se salveaza local INAINTE de orice trimitere;
/// - o inregistrare nu se pierde niciodata din cauza lipsei de internet;
/// - aceeasi operatiune (acelasi opId) nu se aplica de doua ori;
/// - o ora deja salvata pe server nu este suprascrisa.
class SyncService {
  SyncService({
    required PendingOpsStore store,
    required RecordRemote remote,
    DateTime Function()? clock,
    bool Function()? canSync,
  }) : _store = store,
       _remote = remote,
       _clock = clock ?? DateTime.now,
       _canSync = canSync;

  final PendingOpsStore _store;
  final RecordRemote _remote;
  final DateTime Function() _clock;

  /// Trimiterea porneste doar cand utilizatorul curent are voie sa inregistreze.
  final bool Function()? _canSync;

  final List<PendingOp> _ops = <PendingOp>[];
  final StreamController<List<PendingOp>> _opsController =
      StreamController<List<PendingOp>>.broadcast();
  final StreamController<SyncEvent> _events =
      StreamController<SyncEvent>.broadcast();

  bool _running = false;
  bool _runAgain = false;
  bool _disposed = false;
  DateTime? _lastSyncAt;

  /// Moment al ultimei trimiteri reusite.
  DateTime? get lastSyncAt => _lastSyncAt;

  List<PendingOp> get pending => List<PendingOp>.unmodifiable(_ops);

  /// Operatiuni care asteapta trimiterea (fara cele respinse).
  int get waitingCount => _ops.where((o) => !o.failed).length;

  /// Operatiuni respinse de server.
  int get failedCount => _ops.where((o) => o.failed).length;

  Stream<SyncEvent> get events => _events.stream;

  /// Lista curenta, apoi fiecare modificare.
  Stream<List<PendingOp>> watchPending() async* {
    yield pending;
    yield* _opsController.stream;
  }

  /// Incarca din spatiul local operatiunile ramase de la o rulare anterioara.
  Future<void> init() async {
    final stored = await _store.readAll();
    _ops
      ..clear()
      ..addAll(stored);
    _ops.sort((a, b) => a.createdAtMs.compareTo(b.createdAtMs));
    _emit();
  }

  /// Salveaza local o inregistrare si incearca sa o trimita.
  /// Intoarce false daca operatiunea exista deja (acelasi opId).
  Future<bool> enqueue(PendingOp op) async {
    if (_ops.any((o) => o.opId == op.opId)) return false;
    await _store.add(op);
    _ops.add(op);
    _emit();
    unawaited(syncNow());
    return true;
  }

  /// Trimite, in ordine, operatiunile in asteptare.
  Future<void> syncNow() async {
    if (_disposed) return;
    if (_canSync != null && !_canSync()) return;
    if (_running) {
      _runAgain = true;
      return;
    }
    _running = true;
    try {
      do {
        _runAgain = false;
        await _drain();
      } while (_runAgain && !_disposed);
    } finally {
      _running = false;
    }
  }

  /// Reia trimiterea operatiunilor respinse (actiune a utilizatorului).
  Future<void> retryFailed() async {
    for (final op in List<PendingOp>.of(_ops)) {
      if (!op.failed) continue;
      final reset = op.copyWith(failed: false, clearError: true);
      await _store.update(reset);
      _replace(reset);
    }
    _emit();
    await syncNow();
  }

  Future<void> _drain() async {
    final queue = _ops.where((o) => !o.failed).toList()
      ..sort((a, b) => a.createdAtMs.compareTo(b.createdAtMs));

    for (final op in queue) {
      if (_disposed) return;
      try {
        final result = await _remote.submit(op);
        await _store.remove(op.opId);
        _ops.removeWhere((o) => o.opId == op.opId);
        _lastSyncAt = _clock();
        _emit();
        _events.add(
          SyncEvent(
            kind: result == RemoteResult.conflict
                ? SyncEventKind.conflict
                : SyncEventKind.applied,
            op: op,
          ),
        );
      } on RemoteRejectedException catch (e) {
        final failed = op.copyWith(
          attempts: op.attempts + 1,
          failed: true,
          lastError: e.message,
        );
        await _store.update(failed);
        _replace(failed);
        _emit();
        _events.add(
          SyncEvent(
            kind: SyncEventKind.rejected,
            op: failed,
            message: e.message,
          ),
        );
      } on RemoteTransientException {
        await _noteAttempt(op);
        return;
      } catch (e) {
        // Orice eroare neasteptata este tratata ca temporara: inregistrarea ramane in coada.
        await _noteAttempt(op, error: e.toString());
        return;
      }
    }
  }

  Future<void> _noteAttempt(PendingOp op, {String? error}) async {
    final updated = op.copyWith(attempts: op.attempts + 1, lastError: error);
    await _store.update(updated);
    _replace(updated);
    _emit();
  }

  void _replace(PendingOp op) {
    final i = _ops.indexWhere((o) => o.opId == op.opId);
    if (i >= 0) _ops[i] = op;
  }

  void _emit() {
    if (_disposed || _opsController.isClosed) return;
    _opsController.add(pending);
  }

  void dispose() {
    _disposed = true;
    _opsController.close();
    _events.close();
  }
}
