import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../domain/enums/user_role.dart';
import '../../../domain/models/zone.dart';
import '../../../providers/auth_providers.dart';
import '../../../providers/zone_providers.dart';
import '../../../services/seed/seed_data.dart';
import '../archive/reports_screen.dart';
import '../sessions/zone_sessions_screen.dart';

enum _MenuAction { archive, permissionTest, switchRole }

class ZonesScreen extends ConsumerWidget {
  const ZonesScreen({super.key});

  Future<void> _seed(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final text = await rootBundle.loadString(SeedData.assetPath);
      final seed = SeedData.parse(text);
      final created = await ref.read(zoneRepositoryProvider).seedMissing(seed);
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            created == 0
                ? 'Zonele există deja.'
                : 'Au fost încărcate $created zone (${seed.totalPoints} puncte în total).',
          ),
        ),
      );
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('Eroare la încărcare: $e')),
      );
    }
  }

  Future<void> _permissionTest(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    final role = ref.read(authControllerProvider)?.role;
    try {
      final allowed = await ref.read(zoneRepositoryProvider).canWriteZones();
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            'Rol: ${role?.label ?? '-'} · scriere în zone: '
            '${allowed ? 'PERMISĂ' : 'REFUZATĂ'}',
          ),
        ),
      );
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('Testul nu a putut rula: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider);
    final zones = ref.watch(zonesProvider);
    final isAdmin = user?.role.isAdmin ?? false;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Zone'),
        actions: [
          Center(
            child: Padding(
              padding: const EdgeInsets.only(right: 4),
              child: Text(
                user == null
                    ? ''
                    : (user.name == null
                          ? user.role.label
                          : '${user.role.label} · ${user.name}'),
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          PopupMenuButton<_MenuAction>(
            onSelected: (action) {
              switch (action) {
                case _MenuAction.archive:
                  Navigator.of(context).push<void>(
                    MaterialPageRoute<void>(
                      builder: (_) => const ReportsScreen(),
                    ),
                  );
                case _MenuAction.permissionTest:
                  _permissionTest(context, ref);
                case _MenuAction.switchRole:
                  ref.read(authControllerProvider.notifier).signOut();
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem<_MenuAction>(
                value: _MenuAction.archive,
                child: Text('Arhivă rapoarte'),
              ),
              PopupMenuItem<_MenuAction>(
                value: _MenuAction.permissionTest,
                child: Text('Test permisiuni'),
              ),
              PopupMenuItem<_MenuAction>(
                value: _MenuAction.switchRole,
                child: Text('Schimbă rolul'),
              ),
            ],
          ),
        ],
      ),
      body: zones.when(
        data: (list) {
          if (list.isEmpty) {
            return _EmptyState(
              isAdmin: isAdmin,
              onSeed: () => _seed(context, ref),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: list.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) => _ZoneCard(zone: list[index]),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              'Eroare la citirea zonelor: $error',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),
    );
  }
}

class _ZoneCard extends StatelessWidget {
  const _ZoneCard({required this.zone});

  final Zone zone;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 12,
        ),
        title: Text(
          zone.name,
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
        ),
        subtitle: Text(zone.description),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (zone.activeSessionId != null) ...[
              const Icon(Icons.circle, size: 10, color: Color(0xFF34C759)),
              const SizedBox(width: 4),
              const Text(
                'LIVE',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF34C759),
                ),
              ),
              const SizedBox(width: 8),
            ],
            const Icon(Icons.chevron_right),
          ],
        ),
        onTap: () {
          Navigator.of(context).push<void>(
            MaterialPageRoute<void>(
              builder: (_) => ZoneSessionsScreen(zone: zone),
            ),
          );
        },
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.isAdmin, required this.onSeed});

  final bool isAdmin;
  final VoidCallback onSeed;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Nu există încă zone.',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 12),
              if (isAdmin) ...[
                const Text(
                  'Încarcă zonele și cele 52 de puncte predefinite. Operațiunea nu modifică zonele existente.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: onSeed,
                  child: const Text('Încarcă punctele predefinite'),
                ),
              ] else
                const Text(
                  'Adminul trebuie să încarce punctele predefinite. Verifică și conexiunea la internet.',
                  textAlign: TextAlign.center,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
