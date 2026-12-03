/// O inregistrare salvata local, in asteptarea trimiterii pe server.
class PendingOp {
  const PendingOp({
    required this.opId,
    required this.sessionId,
    required this.pointId,
    required this.passedAtMs,
    required this.enteredBy,
    required this.enteredRole,
    required this.manual,
    required this.deviceId,
    required this.createdAtMs,
    this.attempts = 0,
    this.failed = false,
    this.lastError,
  });

  /// Identificator unic generat local (garanteaza ca operatiunea nu se aplica de doua ori).
  final String opId;
  final String sessionId;
  final String pointId;

  /// Momentul real al trecerii, in milisecunde de la epoca (UTC).
  final int passedAtMs;
  final String enteredBy;

  /// 'engineer' sau 'admin'
  final String enteredRole;
  final bool manual;
  final String deviceId;
  final int createdAtMs;
  final int attempts;

  /// Respinsa de server (de exemplu sesiune inchisa). Nu se mai retrimite singura.
  final bool failed;
  final String? lastError;

  DateTime get passedAt =>
      DateTime.fromMillisecondsSinceEpoch(passedAtMs, isUtc: true);

  PendingOp copyWith({
    int? attempts,
    bool? failed,
    String? lastError,
    bool clearError = false,
  }) {
    return PendingOp(
      opId: opId,
      sessionId: sessionId,
      pointId: pointId,
      passedAtMs: passedAtMs,
      enteredBy: enteredBy,
      enteredRole: enteredRole,
      manual: manual,
      deviceId: deviceId,
      createdAtMs: createdAtMs,
      attempts: attempts ?? this.attempts,
      failed: failed ?? this.failed,
      lastError: clearError ? null : (lastError ?? this.lastError),
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'opId': opId,
    'sessionId': sessionId,
    'pointId': pointId,
    'passedAtMs': passedAtMs,
    'enteredBy': enteredBy,
    'enteredRole': enteredRole,
    'manual': manual,
    'deviceId': deviceId,
    'createdAtMs': createdAtMs,
    'attempts': attempts,
    'failed': failed,
    'lastError': lastError,
  };

  factory PendingOp.fromJson(Map<String, dynamic> json) {
    return PendingOp(
      opId: json['opId'] as String,
      sessionId: json['sessionId'] as String,
      pointId: json['pointId'] as String,
      passedAtMs: (json['passedAtMs'] as num).toInt(),
      enteredBy: json['enteredBy'] as String,
      enteredRole: json['enteredRole'] as String,
      manual: (json['manual'] as bool?) ?? false,
      deviceId: json['deviceId'] as String,
      createdAtMs: (json['createdAtMs'] as num).toInt(),
      attempts: (json['attempts'] as num?)?.toInt() ?? 0,
      failed: (json['failed'] as bool?) ?? false,
      lastError: json['lastError'] as String?,
    );
  }
}
