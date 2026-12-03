import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../providers/sync_providers.dart';
import '../theme/app_colors.dart';

/// Indicator LIVE / OFFLINE si numarul de inregistrari in asteptare.
class SyncBadge extends ConsumerWidget {
  const SyncBadge({super.key, this.live = true});

  /// Sesiunea este activa (altfel nu se afiseaza LIVE).
  final bool live;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final online = ref.watch(onlineProvider).value ?? true;
    final pending = ref.watch(pendingOpsProvider).value ?? const [];
    final waiting = pending.where((o) => !o.failed).length;
    final failed = pending.where((o) => o.failed).length;

    final chips = <Widget>[
      if (!online)
        const _Chip(
          icon: Icons.cloud_off,
          text: 'OFFLINE',
          color: AppColors.warn,
        )
      else if (live)
        const _Chip(
          icon: Icons.circle,
          text: 'LIVE',
          color: AppColors.good,
          small: true,
        ),
      if (waiting > 0)
        _Chip(
          icon: Icons.schedule,
          text: '$waiting în așteptare',
          color: AppColors.warn,
        ),
      if (failed > 0)
        _Chip(
          icon: Icons.error_outline,
          text: '$failed respinse',
          color: AppColors.bad,
        ),
    ];

    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final c in chips) ...[c, const SizedBox(width: 6)],
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.icon,
    required this.text,
    required this.color,
    this.small = false,
  });

  final IconData icon;
  final String text;
  final Color color;
  final bool small;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: small ? 9 : 14, color: color),
          const SizedBox(width: 5),
          Text(
            text,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
