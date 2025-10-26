import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Secure token storage for JWT
/// - On mobile/desktop: uses flutter_secure_storage (Keychain/EncryptedSharedPreferences)
/// - On web: falls back to SharedPreferences as flutter_secure_storage stores in IndexedDB
class TokenStorage {
  static const _kTokenKey = 'auth_token';
  static const _kStorage = FlutterSecureStorage();

  static Future<void> saveToken(String token) async {
    try {
      if (!kIsWeb) {
        await _kStorage.write(key: _kTokenKey, value: token);
        return;
      }
    } catch (_) {
      // Fall through to SharedPreferences
    }
    final sp = await SharedPreferences.getInstance();
    await sp.setString(_kTokenKey, token);
  }

  static Future<String?> getToken() async {
    try {
      if (!kIsWeb) {
        final v = await _kStorage.read(key: _kTokenKey);
        if (v != null && v.isNotEmpty) return v;
      }
    } catch (_) {}
    final sp = await SharedPreferences.getInstance();
    return sp.getString(_kTokenKey);
  }

  static Future<void> clear() async {
    try {
      if (!kIsWeb) {
        await _kStorage.delete(key: _kTokenKey);
      }
    } catch (_) {}
    final sp = await SharedPreferences.getInstance();
    await sp.remove(_kTokenKey);
  }
}
