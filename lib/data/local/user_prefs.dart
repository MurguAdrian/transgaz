import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../../domain/enums/user_role.dart';

/// Preferinte locale ale dispozitivului (numele introdus pentru fiecare rol,
/// identificatorul dispozitivului).
class UserPrefs {
  String _key(UserRole role) => 'name_${role.name}';

  Future<String?> nameFor(UserRole role) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_key(role));
  }

  Future<void> saveName(UserRole role, String name) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key(role), name);
  }

  /// Identificator stabil al acestui dispozitiv (generat o singura data).
  Future<String> deviceId() async {
    final prefs = await SharedPreferences.getInstance();
    var id = prefs.getString('device_id');
    if (id == null || id.isEmpty) {
      id = const Uuid().v4();
      await prefs.setString('device_id', id);
    }
    return id;
  }
}
