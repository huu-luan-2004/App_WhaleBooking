import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'package:provider/provider.dart';

import 'firebase_options.dart';
import 'package:hotel_booking_app/providers/theme_provider.dart';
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
  
  runApp(
    ChangeNotifierProvider(
      create: (context) => ThemeProvider()..initTheme(),
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<ThemeProvider>(
      builder: (context, themeProvider, child) {
        return MaterialApp(
          title: 'Hotel Booking App',
          theme: themeProvider.themeData,
          darkTheme: themeProvider.themeData,
          themeMode: themeProvider.isDarkMode ? ThemeMode.dark : ThemeMode.light,
          home: const SplashScreen(),
          routes: {
            '/login': (_) => const LoginScreen(),
            '/register': (_) => const RegisterScreen(),
            '/admin': (_) => const AdminHomeScreen(),
            '/owner': (_) => const OwnerHomeScreen(),
            '/customer': (_) => const CustomerHomeScreen(),
          },
        );
      },
    );
  }
}
 