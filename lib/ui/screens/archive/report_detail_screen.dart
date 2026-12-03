import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/utils/formatters.dart';
import '../../../domain/models/report_meta.dart';
import '../../../providers/report_providers.dart';
import '../../theme/app_colors.dart';
import '../../widgets/adaptive.dart';
import '../../widgets/share_origin.dart';

/// Detaliile unui raport din arhiva si actiunile de partajare.
class ReportDetailScreen extends ConsumerStatefulWidget {
  const ReportDetailScreen({super.key, required this.report});

  final ReportMeta report;

  @override
  ConsumerState<ReportDetailScreen> createState() => _ReportDetailScreenState();
}

class _ReportDetailScreenState extends ConsumerState<ReportDetailScreen> {
  bool _busy = false;

  void _snack(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _shareExcel(BuildContext buttonContext) async {
    final origin = shareOrigin(buttonContext);
    setState(() => _busy = true);
    try {
      final r = widget.report;
      final bytes = await ref
          .read(reportRepositoryProvider)
          .downloadBytes(r.id);
      final files = ref.read(reportFileServiceProvider);
      final saved = await files.saveToDownloads(r.fileName, bytes);
      if (saved != null && mounted) _snack('Fișier salvat: $saved');
      await files.shareExcel(
        fileName: r.fileName,
        bytes: bytes,
        text: r.summary,
        origin: origin,
      );
    } catch (e) {
      if (mounted) _snack('Nu s-a putut partaja fișierul: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _shareText(BuildContext buttonContext) async {
    final origin = shareOrigin(buttonContext);
    try {
      await ref
          .read(reportFileServiceProvider)
          .shareText(
            widget.report.summary,
            subject: 'PIG – ${widget.report.zoneName}',
            origin: origin,
          );
    } catch (e) {
      if (mounted) _snack('Nu s-a putut partaja textul: $e');
    }
  }

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: widget.report.summary));
    if (mounted) _snack('Rezumatul a fost copiat.');
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.report;
    final kb = (r.sizeBytes / 1024).ceil();

    return Scaffold(
      appBar: AppBar(title: const Text('Detalii raport')),
      body: ContentWidth(
        maxWidth: 720,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${r.zoneName} · versiunea ${r.version}',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 10),
                  _Info('Fișier', r.fileName),
                  if (r.sessionDate != null)
                    _Info('Sesiune din', formatDate(r.sessionDate!)),
                  _Info('Puncte', '${r.completedPoints} din ${r.totalPoints}'),
                  if (r.generatedAt != null)
                    _Info(
                      'Generat',
                      '${formatDateTime(r.generatedAt!)} · ${r.generatedBy}',
                    ),
                  _Info('Dimensiune', '$kb KB'),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Builder(
              builder: (buttonContext) => FilledButton.icon(
                onPressed: _busy ? null : () => _shareExcel(buttonContext),
                icon: _busy
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2.5),
                      )
                    : const Icon(Icons.ios_share),
                label: const Text('Partajează fișierul Excel'),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Builder(
                    builder: (buttonContext) => OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(52),
                      ),
                      onPressed: () => _shareText(buttonContext),
                      icon: const Icon(Icons.chat_outlined),
                      label: const Text('Trimite rezumat'),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                    ),
                    onPressed: _copy,
                    icon: const Icon(Icons.copy),
                    label: const Text('Copiază'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Text(
              'REZUMAT',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                letterSpacing: 1,
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: SelectableText(
                r.summary.isEmpty ? '—' : r.summary,
                style: const TextStyle(fontSize: 13, height: 1.4),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Info extends StatelessWidget {
  const _Info(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: const TextStyle(fontSize: 13, color: AppColors.textMuted),
            ),
          ),
          Expanded(child: Text(value, style: const TextStyle(fontSize: 13))),
        ],
      ),
    );
  }
}
