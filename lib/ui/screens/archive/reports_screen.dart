import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/utils/formatters.dart';
import '../../../domain/models/report_meta.dart';
import '../../../providers/report_providers.dart';
import '../../../providers/zone_providers.dart';
import '../../theme/app_colors.dart';
import '../../widgets/adaptive.dart';
import 'report_detail_screen.dart';

enum _Period { all, today, week, month }

/// Arhiva de rapoarte, cu filtre dupa zona si perioada.
class ReportsScreen extends ConsumerStatefulWidget {
  const ReportsScreen({super.key});

  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends ConsumerState<ReportsScreen> {
  String? _zoneId;
  _Period _period = _Period.all;

  bool _matches(ReportMeta r) {
    if (_zoneId != null && r.zoneId != _zoneId) return false;
    if (_period == _Period.all) return true;
    final when = r.generatedAt ?? DateTime.now();
    final now = DateTime.now();
    switch (_period) {
      case _Period.today:
        return isSameLocalDay(when, now);
      case _Period.week:
        return now.difference(when).inDays < 7;
      case _Period.month:
        return now.difference(when).inDays < 30;
      case _Period.all:
        return true;
    }
  }

  String _periodLabel(_Period p) {
    switch (p) {
      case _Period.all:
        return 'Toate';
      case _Period.today:
        return 'Azi';
      case _Period.week:
        return '7 zile';
      case _Period.month:
        return '30 zile';
    }
  }

  @override
  Widget build(BuildContext context) {
    final reports = ref.watch(reportsProvider);
    final zones = ref.watch(zonesProvider).value ?? const [];

    return Scaffold(
      appBar: AppBar(title: const Text('Arhivă rapoarte')),
      body: ContentWidth(
        maxWidth: 760,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  ChoiceChip(
                    label: const Text('Toate zonele'),
                    selected: _zoneId == null,
                    onSelected: (_) => setState(() => _zoneId = null),
                  ),
                  for (final z in zones)
                    ChoiceChip(
                      label: Text(z.name),
                      selected: _zoneId == z.id,
                      onSelected: (_) => setState(() => _zoneId = z.id),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final p in _Period.values)
                    ChoiceChip(
                      label: Text(_periodLabel(p)),
                      selected: _period == p,
                      onSelected: (_) => setState(() => _period = p),
                    ),
                ],
              ),
            ),
            Expanded(
              child: reports.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      'Eroare la citirea arhivei: $e',
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
                data: (all) {
                  final list = all.where(_matches).toList();
                  if (list.isEmpty) {
                    return const Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Text(
                          'Nu există rapoarte pentru filtrele alese.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 16),
                        ),
                      ),
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    itemCount: list.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, i) => _ReportCard(
                      report: list[i],
                      onTap: () => Navigator.of(context).push<void>(
                        MaterialPageRoute<void>(
                          builder: (_) => ReportDetailScreen(report: list[i]),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReportCard extends StatelessWidget {
  const _ReportCard({required this.report, required this.onTap});

  final ReportMeta report;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final sessionDate = report.sessionDate == null
        ? null
        : formatDate(report.sessionDate!);
    final generated = report.generatedAt == null
        ? ''
        : formatDateTime(report.generatedAt!);
    final kb = (report.sizeBytes / 1024).ceil();

    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.table_chart_outlined,
                color: AppColors.good,
                size: 30,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${report.zoneName} · versiunea ${report.version}',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      [
                        if (sessionDate != null) 'Sesiune din $sessionDate',
                        '${report.completedPoints} din ${report.totalPoints} puncte',
                      ].join(' · '),
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textMuted,
                      ),
                    ),
                    Text(
                      'Generat $generated · ${report.generatedBy} · $kb KB',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textFaint,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: AppColors.textMuted),
            ],
          ),
        ),
      ),
    );
  }
}
