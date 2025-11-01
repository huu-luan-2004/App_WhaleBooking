import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb, defaultTargetPlatform, TargetPlatform;

import 'firebase_options.dart';
import 'package:hotel_booking_app/screens/DangNhap_DangKy/splash_screen.dart';
import 'package:hotel_booking_app/screens/DangNhap_DangKy/login_screen.dart';
import 'package:hotel_booking_app/screens/DangNhap_DangKy/register_screen.dart';
import 'package:hotel_booking_app/screens/Admin/admin_home.dart';
import 'package:hotel_booking_app/screens/ChuCoSo/owner_home.dart';
import 'package:hotel_booking_app/screens/KhachHang/customer_home.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize Firebase with minimal required info per platform
  try {
    if (kIsWeb) {
      // Web requires explicit options
      await Firebase.initializeApp(options: DefaultFirebaseOptions.web);
      // Ensure auth persistence across reloads on web
      try {
        await FirebaseAuth.instance.setPersistence(Persistence.LOCAL);
      } catch (e) {
        debugPrint('Auth persistence set error: $e');
      }
    } else if (defaultTargetPlatform == TargetPlatform.android) {
      // Android can use google-services.json via the Gradle plugin
      await Firebase.initializeApp();
    } else {
      // Other platforms can use options if configured
      await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
    }
  } catch (e) {
    // If Firebase isn't fully configured yet, allow app to continue (e.g., Dev Login)
    debugPrint('Firebase initialization error: $e');
  }
  
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    const brandGold = Color(0xFFD4AF37);
    const brandNavy = Color(0xFF0F1A27);
    const brandNavyDark = Color(0xFF0B141E);

    final colorScheme = const ColorScheme.dark(
      primary: brandGold,
      secondary: brandGold,
      surface: brandNavyDark,
      background: brandNavy,
      onPrimary: brandNavy,
      onSecondary: brandNavy,
      onSurface: Colors.white,
      onBackground: Colors.white,
      error: Colors.redAccent,
      onError: Colors.white,
    );

    return MaterialApp(
      title: 'Hotel Booking App',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: colorScheme,
        scaffoldBackgroundColor: brandNavy,
        appBarTheme: const AppBarTheme(
          backgroundColor: brandNavy,
          foregroundColor: Colors.white,
          centerTitle: false,
          elevation: 0,
          iconTheme: IconThemeData(color: Colors.white),
          titleTextStyle: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w600),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: brandGold,
            foregroundColor: brandNavy,
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 24),
            shape: const StadiumBorder(),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          hintStyle: const TextStyle(color: Colors.white70),
          labelStyle: const TextStyle(color: Colors.white70),
          filled: true,
          fillColor: Colors.white.withOpacity(0.06),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
        ),
        bottomNavigationBarTheme: const BottomNavigationBarThemeData(
          backgroundColor: brandNavyDark,
          selectedItemColor: brandGold,
          unselectedItemColor: Colors.white70,
          type: BottomNavigationBarType.fixed,
          showUnselectedLabels: true,
        ),
        cardTheme: CardThemeData(
          elevation: 2,
          color: brandNavyDark,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      home: const SplashScreen(),
      routes: {
        '/login': (_) => const LoginScreen(),
        '/register': (_) => const RegisterScreen(),
        '/admin': (_) => const AdminHomeScreen(),
        '/owner': (_) => const OwnerHomeScreen(),
        '/customer': (_) => const CustomerHomeScreen(),
      },
    );
  }
}
 