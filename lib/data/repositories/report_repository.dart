import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/models/report_data.dart';
import '../../domain/models/report_meta.dart';
import '../../services/report/report_builder.dart';

/// Arhiva de rapoarte din Firestore. Rapoartele nu se modifica si nu se sterg:
/// un nou export al aceleiasi sesiuni devine o versiune noua.
class ReportRepository {
  ReportRepository(this._db);

  final FirebaseFirestore _db;

  static const String xlsxMime =
      'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';

  CollectionReference<Map<String, dynamic>> get _reports =>
      _db.collection('reports');

  DateTime? _date(Object? value) => value is Timestamp ? value.toDate() : null;

  ReportMeta _meta(String id, Map<String, dynamic> d) {
    return ReportMeta(
      id: id,
      sessionId: (d['sessionId'] as String?) ?? '',
      zoneId: (d['zoneId'] as String?) ?? '',
      zoneName: (d['zoneName'] as String?) ?? '',
      version: (d['version'] as num?)?.toInt() ?? 1,
      fileName: (d['fileName'] as String?) ?? 'raport.xlsx',
      sizeBytes: (d['sizeBytes'] as num?)?.toInt() ?? 0,
      generatedBy: (d['generatedBy'] as String?) ?? '',
      summary: (d['summary'] as String?) ?? '',
      completedPoints: (d['completedPoints'] as num?)?.toInt() ?? 0,
      totalPoints: (d['totalPoints'] as num?)?.toInt() ?? 0,
      generatedAt: _date(d['generatedAt']),
      sessionDate: _date(d['sessionDate']),
    );
  }

  /// Rapoartele, cele mai noi primele.
  Stream<List<ReportMeta>> watchReports({int limit = 200}) {
    return _reports
        .orderBy('generatedAt', descending: true)
        .limit(limit)
        .snapshots()
        .map(
          (s) => s.docs
              .map((doc) => _meta(doc.id, doc.data()))
              .toList(growable: false),
        );
  }

  /// Salveaza un raport nou in arhiva. Cere internet.
  Future<ReportMeta> saveReport({
    required ReportData data,
    required Uint8List bytes,
    required String summary,
    required String by,
  }) async {
    const server = GetOptions(source: Source.server);
    final existing = await _reports
        .where('sessionId', isEqualTo: data.sessionId)
        .get(server)
        .timeout(const Duration(seconds: 15));
    final version = existing.docs.length + 1;
    final fileName = ReportBuilder.fileName(
      zoneId: data.zoneId,
      date: data.reportDate,
      version: version,
    );

    final ref = _reports.doc();
    final batch = _db.batch();
    batch.set(ref, <String, dynamic>{
      'sessionId': data.sessionId,
      'zoneId': data.zoneId,
      'zoneName': data.zoneName,
      'version': version,
      'fileName': fileName,
      'contentType': xlsxMime,
      'sizeBytes': bytes.length,
      'generatedAt': FieldValue.serverTimestamp(),
      'generatedBy': by,
      'sessionDate': data.reportDate == null
          ? null
          : Timestamp.fromDate(data.reportDate!),
      'sessionActive': data.sessionActive,
      'completedPoints': data.completedPoints,
      'totalPoints': data.totalPoints,
      'summary': summary,
    });
    batch.set(ref.collection('files').doc('xlsx'), <String, dynamic>{
      'bytes': Blob(bytes),
      'contentType': xlsxMime,
    });
    await batch.commit().timeout(const Duration(seconds: 25));

    return ReportMeta(
      id: ref.id,
      sessionId: data.sessionId,
      zoneId: data.zoneId,
      zoneName: data.zoneName,
      version: version,
      fileName: fileName,
      sizeBytes: bytes.length,
      generatedBy: by,
      summary: summary,
      completedPoints: data.completedPoints,
      totalPoints: data.totalPoints,
      generatedAt: DateTime.now(),
      sessionDate: data.reportDate,
    );
  }

  /// Descarca continutul fisierului Excel al unui raport.
  Future<Uint8List> downloadBytes(String reportId) async {
    final doc = await _reports
        .doc(reportId)
        .collection('files')
        .doc('xlsx')
        .get()
        .timeout(const Duration(seconds: 20));
    final blob = doc.data()?['bytes'];
    if (blob is! Blob) {
      throw StateError('Fișierul raportului nu a fost găsit.');
    }
    return blob.bytes;
  }
}
