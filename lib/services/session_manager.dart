import 'package:shared_preferences/shared_preferences.dart';

class SessionManager {
  static const _kToken = 'auth_token';
  static const _kRole = 'user_role';
  static const _kUserId = 'user_id';

  static Future<void> saveSession({required String token, required String role, int? userId}) async {
    final sp = await SharedPreferences.getInstance();
    await sp.setString(_kToken, token);
    await sp.setString(_kRole, role);
    if (userId != null) await sp.setInt(_kUserId, userId);
  }

  static Future<String?> getToken() async {
    final sp = await SharedPreferences.getInstance();
    return sp.getString(_kToken);
  }

  static Future<String?> getRole() async {
    final sp = await SharedPreferences.getInstance();
    return sp.getString(_kRole);
  }

  static Future<int?> getUserId() async {
    final sp = await SharedPreferences.getInstance();
    return sp.getInt(_kUserId);
  }

  static Future<void> clear() async {
    final sp = await SharedPreferences.getInstance();
    await sp.remove(_kToken);
    await sp.remove(_kRole);
    await sp.remove(_kUserId);
  }
}
