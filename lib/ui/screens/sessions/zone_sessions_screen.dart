import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/utils/formatters.dart';
import '../../../domain/enums/user_role.dart';
import '../../../domain/models/session_info.dart';
import '../../../domain/models/zone.dart';
import '../../../providers/auth_providers.dart';
import '../../../providers/session_providers.dart';
import '../../theme/app_colors.dart';
import '../../widgets/adaptive.dart';
import '../../widgets/confirm_dialog.dart';
import '../tracking/session_screen.dart';

class ZoneSessionsScreen extends ConsumerStatefulWidget {
  const ZoneSessionsScreen({super.key, required this.zone});

  final Zone zone;

  @override
  ConsumerState<ZoneSessionsScreen> createState() => _ZoneSessionsScreenState();
}

class _ZoneSessionsScreenState extends ConsumerState<ZoneSessionsScreen> {
  bool _busy = false;

  void _open(SessionInfo session) {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) =>
            SessionScreen(sessionId: session.id, zoneName: widget.zone.name),
      ),
    );
  }

  Future<void> _start() async {
    final ok = await showConfirmDialog(
      context,
      title: 'Pornești o sesiune nouă?',
      message:
          'Se creează o sesiune pentru ${widget.zone.name}, cu punctele și personalul curente ale zonei. Operațiunea cere internet.',
      confirmLabel: 'Pornește',
    );
    if (!ok || !mounted) return;

    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final name = ref.read(authControllerProvider)?.name ?? 'Admin';
      final id = await ref
          .read(sessionRepositoryProvider)
          .startSession(zone: widget.zone, startedBy: name);
      if (!mounted) return;
      Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (_) =>
              SessionScreen(sessionId: id, zoneName: widget.zone.name),
        ),
      );
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('Nu s-a putut porni sesiunea: $e')),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final sessions = ref.watch(zoneSessionsProvider(widget.zone.id));
    final isAdmin = ref.watch(authControllerProvider)?.role.isAdmin ?? false;
    final hasActive = sessions.value?.any((s) => s.isActive) ?? false;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.zone.name,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            Text(
              widget.zone.description,
              style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
            ),
          ],
        ),
      ),
      floatingActionButton: isAdmin && !hasActive
          ? FloatingActionButton.extended(
              onPressed: _busy ? null : _start,
              backgroundColor: AppColors.accent,
              foregroundColor: Colors.black,
              icon: const Icon(Icons.play_arrow_rounded),
              label: const Text('Pornește sesiune'),
            )
          : null,
      body: sessions.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              'Eroare la citirea sesiunilor: $e',
              textAlign: TextAlign.center,
            ),
          ),
        ),
        data: (list) {
          if (list.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  isAdmin
                      ? 'Nu există sesiuni. Apasă „Pornește sesiune".'
                      : 'Nu există sesiuni pentru această zonă.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 16),
                ),
              ),
            );
          }
          return ContentWidth(
            maxWidth: 720,
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
              itemCount: list.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, i) =>
                  _SessionCard(session: list[i], onTap: () => _open(list[i])),
            ),
          );
        },
      ),
    );
  }
}

class _SessionCard extends StatelessWidget {
  const _SessionCard({required this.session, required this.onTap});

  final SessionInfo session;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final active = session.isActive;
    final started = session.startedAt == null
        ? ''
        : formatDateTime(session.startedAt!);
    final lines = <String>[
      if (started.isNotEmpty) 'Pornită $started · ${session.startedBy}',
      if (session.closedAt != null)
        'Încheiată ${formatDateTime(session.closedAt!)}',
    ];

    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: active ? AppColors.accent : AppColors.border,
              width: active ? 2 : 1,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          active ? 'Sesiune activă' : 'Sesiune încheiată',
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (active) ...[
                          const SizedBox(width: 10),
                          const Icon(
                            Icons.circle,
                            size: 10,
                            color: AppColors.good,
                          ),
                          const SizedBox(width: 4),
                          const Text(
                            'LIVE',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: AppColors.good,
                            ),
                          ),
                        ],
                      ],
                    ),
                    for (final line in lines) ...[
                      const SizedBox(height: 4),
                      Text(
                        line,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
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
