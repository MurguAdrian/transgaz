import 'package:firebase_auth/firebase_auth.dart';

import '../../core/constants/auth_constants.dart';
import '../../domain/enums/user_role.dart';

/// Autentificarea prin Firebase Authentication.
/// Vizitatorul intra anonim; inginerul si adminul au conturi cu parola.
class AuthService {
  AuthService(this._auth);

  final FirebaseAuth _auth;

  /// Rolul sesiunii Firebase curente (vizitator daca este anonima sau lipseste).
  UserRole get firebaseRole {
    final user = _auth.currentUser;
    if (user == null || user.isAnonymous) return UserRole.visitor;
    return AuthConstants.roleForEmail(user.email);
  }

  /// Exista deja o sesiune Firebase pentru rolul cerut.
  bool hasSessionFor(UserRole role) {
    final user = _auth.currentUser;
    if (user == null) return false;
    if (role == UserRole.visitor) return user.isAnonymous;
    return !user.isAnonymous && AuthConstants.roleForEmail(user.email) == role;
  }

  Future<void> signInAnonymouslyIfNeeded() async {
    final user = _auth.currentUser;
    if (user != null && user.isAnonymous) return;
    if (user != null) await _auth.signOut();
    await _auth.signInAnonymously();
  }

  Future<void> signInWithRole(UserRole role, String password) async {
    final email = AuthConstants.emailFor(role);
    if (email == null) {
      throw ArgumentError('Rolul $role nu are cont cu parola.');
    }
    await _auth.signInWithEmailAndPassword(email: email, password: password);
  }

  Future<void> signOut() => _auth.signOut();

  /// Mesaj in romana pentru o eroare de autentificare.
  static String describeError(Object error) {
    if (error is FirebaseAuthException) {
      switch (error.code) {
        case 'wrong-password':
        case 'invalid-credential':
        case 'invalid-login-credentials':
        case 'user-not-found':
          return 'Parolă incorectă.';
        case 'too-many-requests':
          return 'Prea multe încercări. Așteaptă câteva minute.';
        case 'network-request-failed':
          return 'Fără conexiune la internet. Prima autentificare cere internet.';
        case 'user-disabled':
          return 'Contul este dezactivat.';
      }
      return 'Eroare de autentificare (${error.code}).';
    }
    if (error is ArgumentError) {
      return '${error.message}';
    }
    return 'Eroare: $error';
  }
}
