/// Datele unui raport salvat in arhiva (fara continutul fisierului).
class ReportMeta {
  const ReportMeta({
    required this.id,
    required this.sessionId,
    required this.zoneId,
    required this.zoneName,
    required this.version,
    required this.fileName,
    required this.sizeBytes,
    required this.generatedBy,
    required this.summary,
    required this.completedPoints,
    required this.totalPoints,
    this.generatedAt,
    this.sessionDate,
  });

  final String id;
  final String sessionId;
  final String zoneId;
  final String zoneName;

  /// Fiecare export al aceleiasi sesiuni este o versiune noua; cele vechi nu se modifica.
  final int version;
  final String fileName;
  final int sizeBytes;
  final String generatedBy;

  /// Rezumatul text pentru WhatsApp sau e-mail.
  final String summary;
  final int completedPoints;
  final int totalPoints;
  final DateTime? generatedAt;
  final DateTime? sessionDate;
}
