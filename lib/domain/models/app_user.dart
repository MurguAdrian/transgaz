import '../enums/user_role.dart';

/// Utilizatorul curent al aplicatiei (rolul ales si numele introdus).
class AppUser {
  const AppUser({required this.role, this.name});

  final UserRole role;

  /// Numele persoanei (inginer sau admin). Vizitatorul nu are nume.
  final String? name;
}
