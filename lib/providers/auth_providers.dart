import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/local/user_prefs.dart';
import '../domain/enums/user_role.dart';
import '../domain/models/app_user.dart';
import '../services/auth/auth_service.dart';

final authServiceProvider = Provider<AuthService>(
  (ref) => AuthService(FirebaseAuth.instance),
);

final userPrefsProvider = Provider<UserPrefs>((ref) => UserPrefs());

/// Utilizatorul curent. Null = rolul nu a fost ales inca (ecranul de alegere).
final authControllerProvider = NotifierProvider<AuthController, AppUser?>(
  AuthController.new,
);

class AuthController extends Notifier<AppUser?> {
  @override
  AppUser? build() => null;

  AuthService get _auth => ref.read(authServiceProvider);
  UserPrefs get _prefs => ref.read(userPrefsProvider);

  Future<void> enterAsVisitor() async {
    await _auth.signInAnonymouslyIfNeeded();
    state = const AppUser(role: UserRole.visitor);
  }

  /// Daca dispozitivul are deja sesiune pentru rol si numele este salvat,
  /// intra direct, fara parola.
  Future<bool> tryResume(UserRole role) async {
    if (!_auth.hasSessionFor(role)) return false;
    final name = await _prefs.nameFor(role);
    if (name == null || name.trim().isEmpty) return false;
    state = AppUser(role: role, name: name.trim());
    return true;
  }

  bool needsPassword(UserRole role) => !_auth.hasSessionFor(role);

  Future<String?> savedName(UserRole role) => _prefs.nameFor(role);

  Future<void> enterWithRole({
    required UserRole role,
    required String name,
    String? password,
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError('Numele este obligatoriu.');
    }
    if (!_auth.hasSessionFor(role)) {
      if (password == null || password.isEmpty) {
        throw ArgumentError('Parola este obligatorie.');
      }
      await _auth.signInWithRole(role, password);
    }
    await _prefs.saveName(role, trimmed);
    state = AppUser(role: role, name: trimmed);
  }

  Future<void> signOut() async {
    await _auth.signOut();
    state = null;
  }
}
