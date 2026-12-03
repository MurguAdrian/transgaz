import 'package:material_ui/material_ui.dart';

import '../../core/utils/formatters.dart';
import '../../domain/models/point_result.dart';
import '../../domain/models/session_view.dart';
import '../theme/app_colors.dart';
import 'big_action_button.dart';

/// Cardul unui punct de observare.
///
/// Inginerii pot apasa „TRECE ACUM" doar pe punctul al carui rand a venit
/// ([canPass]). Adminul poate in plus sa deschida meniul de editare ([onAdminTap]).
class PointCard extends StatelessWidget {
  const PointCard({
    super.key,
    required this.view,
    required this.isNext,
    required this.canPass,
    required this.isAdmin,
    required this.locked,
    required this.gapM,
    required this.launchAt,
    this.fromNumber,
    this.onPass,
    this.onAdminTap,
  });

  final PointView view;

  /// Este urmatorul punct care trebuie inregistrat.
  final bool isNext;

  /// Utilizatorul poate apasa „TRECE ACUM" pe acest punct (doar la rand).
  final bool canPass;
  final bool isAdmin;

  /// Butonul este blocat scurt dupa o inregistrare (protectie la dubla apasare).
  final bool locked;

  /// Distanta fata de punctul anterior din lista (sau fata de ultimul inregistrat, pentru urmatorul).
  final int? gapM;

  /// Numarul punctului fata de care se masoara distanta (afisat doar la urmatorul punct).
  final int? fromNumber;
  final DateTime? launchAt;
  final VoidCallback? onPass;
  final VoidCallback? onAdminTap;

  @override
  Widget build(BuildContext context) {
    final r = view.result;
    final point = view.point;
    final recorded = r.passedAt != null;
    final borderColor = isNext
        ? AppColors.accent
        : (view.failed ? AppColors.bad : AppColors.border);

    final positionText = StringBuffer(
      'Poziție ${formatMeters(point.positionM)}',
    );
    final shownGap = r.distanceM ?? gapM;
    if (shownGap != null) {
      positionText.write(' · ${formatSignedMeters(shownGap)}');
      if (isNext && fromNumber != null)
        positionText.write(' față de punctul $fromNumber');
    }

    final note = point.note?.trim();
    final hasNote = note != null && note.isNotEmpty;
    final statusLine = _statusLine();

    final content = Padding(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  '${view.index} · ${point.name}',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: recorded || isNext
                        ? AppColors.text
                        : AppColors.textMuted,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _StatusIcon(view: view),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            positionText.toString(),
            style: const TextStyle(fontSize: 13, color: AppColors.textMuted),
          ),
          const SizedBox(height: 8),
          _StaffRow(staff: point.staff, editable: isAdmin),
          if (point.excluded) ...[
            const SizedBox(height: 8),
            const _ExcludedTag(),
          ],
          if (hasNote) ...[const SizedBox(height: 8), _NoteRow(text: note)],
          if (recorded) ...[
            const SizedBox(height: 10),
            _TimeRow(result: r, launchAt: launchAt, excluded: point.excluded),
            if (statusLine != null) ...[
              const SizedBox(height: 4),
              Text(
                statusLine,
                style: TextStyle(
                  fontSize: 12,
                  color: view.failed ? AppColors.bad : AppColors.textFaint,
                ),
              ),
            ],
          ] else if (canPass) ...[
            const SizedBox(height: 12),
            BigActionButton(
              label: 'TRECE ACUM',
              onPressed: locked ? null : onPass,
            ),
          ] else
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                isNext ? 'urmează' : 'în așteptare',
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textFaint,
                ),
              ),
            ),
        ],
      ),
    );

    return Container(
      decoration: BoxDecoration(
        color: recorded ? AppColors.surface : AppColors.background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor, width: isNext ? 2 : 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (recorded) Container(width: 4, color: AppColors.good),
            Expanded(
              child: isAdmin && onAdminTap != null
                  ? InkWell(onTap: onAdminTap, child: content)
                  : content,
            ),
          ],
        ),
      ),
    );
  }

  /// Linie de stare: doar cand exista ceva de aratat (netrimis, respins, editat).
  String? _statusLine() {
    final parts = <String>[];
    if (view.pending) parts.add('în așteptare de trimitere');
    if (view.failed) parts.add('respinsă de server');
    if (view.edited) parts.add('ora editată de admin');
    return parts.isEmpty ? null : parts.join(' · ');
  }
}

class _StatusIcon extends StatelessWidget {
  const _StatusIcon({required this.view});

  final PointView view;

  @override
  Widget build(BuildContext context) {
    if (view.failed) {
      return const Icon(Icons.error_outline, color: AppColors.bad, size: 22);
    }
    if (view.pending) {
      return const Icon(Icons.schedule, color: AppColors.warn, size: 22);
    }
    if (view.result.passedAt != null) {
      return const Icon(Icons.check, color: AppColors.good, size: 22);
    }
    return const SizedBox.shrink();
  }
}

class _StaffRow extends StatelessWidget {
  const _StaffRow({required this.staff, required this.editable});

  final List<String> staff;
  final bool editable;

  @override
  Widget build(BuildContext context) {
    final has = staff.isNotEmpty;
    final text = has
        ? staff.join(', ')
        : (editable ? 'Repartizează personal' : 'Fără personal repartizat');
    return Row(
      children: [
        Icon(
          has ? Icons.person : Icons.person_outline,
          size: 18,
          color: has ? AppColors.accent : AppColors.textFaint,
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontSize: 14,
              fontWeight: has ? FontWeight.w600 : FontWeight.w400,
              color: has ? AppColors.text : AppColors.textFaint,
            ),
          ),
        ),
        if (editable)
          const Icon(Icons.more_horiz, size: 18, color: AppColors.textFaint),
      ],
    );
  }
}

class _NoteRow extends StatelessWidget {
  const _NoteRow({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(top: 1),
          child: Icon(
            Icons.sticky_note_2_outlined,
            size: 16,
            color: AppColors.textMuted,
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 13,
              fontStyle: FontStyle.italic,
              color: AppColors.textMuted,
            ),
          ),
        ),
      ],
    );
  }
}

class _ExcludedTag extends StatelessWidget {
  const _ExcludedTag();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.warn.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(8),
      ),
      child: const Text(
        'EXCLUS DIN CALCUL',
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: AppColors.warn,
        ),
      ),
    );
  }
}

class _TimeRow extends StatelessWidget {
  const _TimeRow({
    required this.result,
    required this.launchAt,
    required this.excluded,
  });

  final PointResult result;
  final DateTime? launchAt;
  final bool excluded;

  @override
  Widget build(BuildContext context) {
    final at = result.passedAt!;
    final sameDay = launchAt == null || isSameLocalDay(at, launchAt!);
    final timeText = sameDay
        ? formatClock(at)
        : '${formatDate(at).substring(0, 5)} ${formatClock(at)}';

    final hasSegment =
        result.seconds != null && result.status != SegmentStatus.none;
    final speedColor = (result.status == SegmentStatus.ok && !excluded)
        ? AppColors.good
        : AppColors.textFaint;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          timeText,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: AppColors.text,
          ),
        ),
        if (hasSegment)
          Text(
            formatDuration(result.seconds!),
            style: const TextStyle(fontSize: 14, color: AppColors.textMuted),
          ),
        if (hasSegment)
          Text(
            result.speedMps == null
                ? '—'
                : '${formatSpeed(result.speedMps)} m/s',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: speedColor,
            ),
          )
        else
          const Text(
            'punct de pornire',
            style: TextStyle(fontSize: 13, color: AppColors.textFaint),
          ),
      ],
    );
  }
}
