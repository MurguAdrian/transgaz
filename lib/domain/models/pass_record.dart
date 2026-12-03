/// Ora trecerii PIG-ului printr-un punct, asa cum este salvata pe server.
class PassRecord {
  const PassRecord({
    required this.pointId,
    required this.passedAt,
    required this.enteredBy,
    required this.enteredRole,
    required this.manual,
    required this.opId,
    this.receivedAt,
    this.editedBy,
    this.editedAt,
  });

  final String pointId;

  /// Momentul real al trecerii (ceasul dispozitivului care a inregistrat).
  final DateTime passedAt;
  final String enteredBy;
  final String enteredRole;
  final bool manual;
  final String opId;

  /// Momentul primirii pe server (null cat timp serverul nu a confirmat).
  final DateTime? receivedAt;

  /// Setate cand adminul a modificat ora.
  final String? editedBy;
  final DateTime? editedAt;

  bool get edited => editedBy != null;
}
