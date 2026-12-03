import 'package:material_ui/material_ui.dart';

import '../../core/utils/formatters.dart';
import '../../domain/models/session_view.dart';
import '../theme/app_colors.dart';
import 'elapsed_text.dart';

/// Panoul cu indicatorii principali ai sesiunii.
class SummaryPanel extends StatelessWidget {
  const SummaryPanel({super.key, required this.view});

  final SessionView view;

  @override
  Widget build(BuildContext context) {
    final s = view.summary;
    final active = view.info.isActive;
    final lastNumber = view.lastRecordedIndex < 0
        ? null
        : view.lastRecordedIndex + 1;
    final percent = (s.progress * 100).round();

    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: _Stat(
                  label: 'Ultima viteză',
                  value: formatSpeed(s.lastSpeedMps),
                  unit: 'm/s',
                  color: AppColors.accent,
                ),
              ),
              Expanded(
                child: _Stat(
                  label: 'Viteza medie',
                  value: formatSpeed(s.averageSpeedMps),
                  unit: 'm/s',
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _Stat(
                  label: 'Distanță parcursă',
                  value: formatMeters(s.coveredDistanceM),
                  small: true,
                ),
              ),
              Expanded(
                child: _Stat(
                  label: 'Timp scurs',
                  small: true,
                  custom: ElapsedText(
                    from: s.launchAt,
                    until: active ? null : s.lastArrivalAt,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: AppColors.text,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: s.progress,
              minHeight: 9,
              color: AppColors.good,
              backgroundColor: AppColors.border,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                lastNumber == null
                    ? 'Niciun punct înregistrat'
                    : 'Ultimul punct: nr. $lastNumber',
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textMuted,
                ),
              ),
              Text(
                '$percent%',
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Mediile si totalurile de la finalul listei.
class AveragesPanel extends StatelessWidget {
  const AveragesPanel({super.key, required this.view});

  final SessionView view;

  @override
  Widget build(BuildContext context) {
    final s = view.summary;
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Medii (la zi)',
            style: TextStyle(fontSize: 13, color: AppColors.textMuted),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _Stat(
                  label: 'Distanță',
                  value: formatMeters(s.totalDistanceM),
                  small: true,
                ),
              ),
              Expanded(
                child: _Stat(
                  label: 'Timp deplasare',
                  value: formatDuration(s.totalSeconds),
                  small: true,
                ),
              ),
              Expanded(
                child: _Stat(
                  label: 'Viteză medie',
                  value: '${formatSpeed(s.averageSpeedMps)} m/s',
                  small: true,
                ),
              ),
            ],
          ),
          if (s.blockedSeconds > 0) ...[
            const SizedBox(height: 10),
            Text(
              'Timp de blocare: ${formatDuration(s.blockedSeconds)}',
              style: const TextStyle(fontSize: 14, color: AppColors.warn),
            ),
          ],
        ],
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: child,
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({
    required this.label,
    this.value,
    this.unit,
    this.color = AppColors.text,
    this.small = false,
    this.custom,
  });

  final String label;
  final String? value;
  final String? unit;
  final Color color;
  final bool small;
  final Widget? custom;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 13, color: AppColors.textMuted),
        ),
        const SizedBox(height: 2),
        if (custom != null)
          custom!
        else
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Flexible(
                child: Text(
                  value ?? '—',
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: small ? 20 : 34,
                    fontWeight: FontWeight.w800,
                    color: color,
                  ),
                ),
              ),
              if (unit != null) ...[
                const SizedBox(width: 4),
                Text(
                  unit!,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ],
          ),
      ],
    );
  }
}
