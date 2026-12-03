import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/repositories/report_repository.dart';
import '../domain/models/report_meta.dart';
import '../services/report/report_file_service.dart';

final reportRepositoryProvider = Provider<ReportRepository>(
  (ref) => ReportRepository(FirebaseFirestore.instance),
);

final reportFileServiceProvider = Provider<ReportFileService>(
  (ref) => const ReportFileService(),
);

/// Arhiva de rapoarte, in timp real.
final reportsProvider = StreamProvider.autoDispose<List<ReportMeta>>(
  (ref) => ref.watch(reportRepositoryProvider).watchReports(),
);
