import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../providers/auth_providers.dart';
import '../ui/screens/role/role_screen.dart';
import '../ui/screens/zones/zones_screen.dart';
import '../ui/theme/app_theme.dart';

class TransgazApp extends StatelessWidget {
  const TransgazApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Urmărire PIG',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark(),
      home: const AuthGate(),
    );
  }
}

/// Alege ecranul de pornire: alegerea rolului sau lista zonelor.
class AuthGate extends ConsumerWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider);
    if (user == null) return const RoleScreen();
    return const ZonesScreen();
  }
}
