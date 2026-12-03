/// Rolurile aplicatiei.
enum UserRole { visitor, engineer, admin }

extension UserRoleX on UserRole {
  String get label {
    switch (this) {
      case UserRole.visitor:
        return 'Vizitator';
      case UserRole.engineer:
        return 'Inginer';
      case UserRole.admin:
        return 'Admin';
    }
  }

  /// Poate inregistra ore de trecere.
  bool get canRecord => this != UserRole.visitor;

  bool get isAdmin => this == UserRole.admin;
}
