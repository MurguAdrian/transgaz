import '../../domain/models/pending_op.dart';

/// Rezultatul trimiterii unei inregistrari pe server.
enum RemoteResult {
  /// Inregistrarea a fost salvata.
  applied,

  /// Aceeasi operatiune fusese deja salvata (retrimitere sigura).
  alreadyApplied,

  /// Punctul avea deja o ora de la alta operatiune: inregistrarea noua a fost
  /// pastrata separat, ca conflict, iar ora existenta nu a fost modificata.
  conflict,
}

/// Eroare temporara (fara internet, server indisponibil): se reincearca mai tarziu.
class RemoteTransientException implements Exception {
  const RemoteTransientException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Respingere definitiva (de exemplu sesiune inchisa sau lipsa de drepturi).
class RemoteRejectedException implements Exception {
  const RemoteRejectedException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Trimiterea inregistrarilor catre server.
abstract class RecordRemote {
  Future<RemoteResult> submit(PendingOp op);
}
