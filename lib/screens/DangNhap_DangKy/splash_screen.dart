import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:hotel_booking_app/services/session_manager.dart';
import 'package:hotel_booking_app/services/auth_service.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  final _auth = AuthService();

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    // 1) Nếu đã có JWT + role trong bộ nhớ => vào thẳng app
  final token = await SessionManager.getToken();
    final role = await SessionManager.getRole();
  // Nếu SecureStorage có token nhưng SharedPreferences chưa có (lần trước API down), vẫn coi như có phiên
  // (Giữ logic đơn giản: ưu tiên token ở SharedPreferences để đồng bộ role; nâng cao: đọc từ TokenStorage nếu cần)
    if (token != null && role != null) {
      if (!mounted) return;
      Navigator.of(context).pushReplacementNamed(_auth.routeByRole(role));
      return;
    }

    // 2) Nếu chưa có JWT nhưng Firebase vẫn còn phiên => đăng nhập API để làm mới JWT
    // Chờ Firebase rehydrate user trên web/một số nền tảng
    final fbUser = await _restoreFirebaseUser();
    if (fbUser != null) {
      try {
        await fbUser.reload();
        final idToken = await fbUser.getIdToken();
        // Gọi endpoint /auth/login bằng idToken để làm mới JWT
        final refreshed = await _silentApiLogin(idToken.toString());
        if (refreshed.$1) {
          if (!mounted) return;
          Navigator.of(context).pushReplacementNamed(_auth.routeByRole(refreshed.$2));
          return;
        }
        // Fallback: nếu API tạm thời không reachable nhưng còn role cache, vẫn cho vào app
        final cachedRole = await SessionManager.getRole();
        if (cachedRole != null) {
          if (!mounted) return;
          Navigator.of(context).pushReplacementNamed(_auth.routeByRole(cachedRole));
          return;
        }
      } catch (_) {
        // ignore and go to login
      }
    }

    // 3) Không có phiên => về màn đăng nhập
    if (!mounted) return;
    Navigator.of(context).pushReplacementNamed('/login');
  }

  // Gọi trực tiếp API /auth/login bằng idToken để làm mới JWT
  Future<(bool ok, String? role)> _silentApiLogin(String idToken) async {
    try {
      final res = await AuthService().loginWithIdToken(idToken);
      return (res.$1, res.$2);
    } catch (_) {
      return (false, null);
    }
  }

  // Đợi Firebase khôi phục phiên (đặc biệt trên Web)
  Future<User?> _restoreFirebaseUser({Duration timeout = const Duration(seconds: 4)}) async {
    try {
      // Lấy event đầu tiên từ authStateChanges để đảm bảo Firebase đã load phiên
      final user = await FirebaseAuth.instance.authStateChanges().first.timeout(timeout);
      return user ?? FirebaseAuth.instance.currentUser;
    } catch (_) {
      return FirebaseAuth.instance.currentUser;
    }
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(child: CircularProgressIndicator()),
    );
  }
}
