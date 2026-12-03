import '../../domain/enums/user_role.dart';

/// Conturile Firebase Authentication create pentru roluri.
/// Regulile Firestore recunosc rolul dupa aceste adrese de email.
class AuthConstants {
  AuthConstants._();

  static const String engineerEmail = 'inginer@pig.local';
  static const String adminEmail = 'admin@pig.local';

  /// Adresa contului pentru un rol (vizitatorul nu are cont cu parola).
  static String? emailFor(UserRole role) {
    switch (role) {
      case UserRole.engineer:
        return engineerEmail;
      case UserRole.admin:
        return adminEmail;
      case UserRole.visitor:
        return null;
    }
  }

  /// Rolul care corespunde unei adrese de email din Firebase.
  static UserRole roleForEmail(String? email) {
    if (email == adminEmail) return UserRole.admin;
    if (email == engineerEmail) return UserRole.engineer;
    return UserRole.visitor;
  }
}
