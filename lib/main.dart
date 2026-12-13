
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

import 'firebase_options.dart';
import 'screens/auth/splash_screen.dart';
import 'screens/auth/login.dart';
import 'screens/auth/signup.dart';
import 'screens/auth/email_verification_screen.dart';
import 'screens/dashboard/dashboard.dart';
import 'services/app_preferences_service.dart';
import 'services/notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  FirebaseMessaging.onBackgroundMessage(
    firebaseMessagingBackgroundHandler,
  );

  if (kIsWeb) {
    await FirebaseAuth.instance.setPersistence(
      Persistence.LOCAL,
    );
  }

  await AppPreferencesService.instance.init();

  // Initialize notification service.
  try {
    await NotificationService.instance.initialize();

    // Request permission to display notifications.
    final permissionGranted =
        await NotificationService.instance.requestPermission();

    debugPrint(
      'Notification permission granted: $permissionGranted',
    );

    // Retrieve FCM token on supported native platforms.
    if (!kIsWeb) {
      final token =
          await NotificationService.instance.getFcmToken();

      if (token != null) {
        debugPrint('CyberPulse FCM token: $token');
      }
    }
  } catch (e) {
    debugPrint('Notification initialization error: $e');
  }

  runApp(const CyberPulseApp());
}

class CyberPulseApp extends StatelessWidget {
  const CyberPulseApp({super.key});

  @override
  Widget build(BuildContext context) {
    final preferences = AppPreferencesService.instance;

    return AnimatedBuilder(
      animation: preferences,
      builder: (_, __) {
        return MaterialApp(
          title: 'CyberPulse',
          debugShowCheckedModeBanner: false,

          // Keep Dark Mode / Light Mode switching.
          themeMode: preferences.darkMode
              ? ThemeMode.dark
              : ThemeMode.light,

          theme: ThemeData(
            brightness: Brightness.light,
            useMaterial3: true,
            scaffoldBackgroundColor: const Color(0xFFF5F7FA),
            colorScheme: const ColorScheme.light(
              primary: Color(0xFF00695C),
              secondary: Color(0xFF00897B),
              surface: Colors.white,
              onSurface: Color(0xFF17202A),
            ),
            cardColor: Colors.white,
            appBarTheme: const AppBarTheme(
              backgroundColor: Color(0xFFF5F7FA),
              foregroundColor: Color(0xFF17202A),
              elevation: 0,
            ),
            textTheme: GoogleFonts.spaceGroteskTextTheme(),
          ),

          darkTheme: ThemeData(
            brightness: Brightness.dark,
            useMaterial3: true,
            scaffoldBackgroundColor: const Color(0xFF070B14),
            colorScheme: const ColorScheme.dark(
              primary: Color(0xFF00FFD1),
              secondary: Color(0xFF00BFA5),
              surface: Color(0xFF101827),
              onSurface: Colors.white,
            ),
            cardColor: const Color(0xFF101827),
            appBarTheme: const AppBarTheme(
              backgroundColor: Color(0xFF070B14),
              foregroundColor: Colors.white,
              elevation: 0,
            ),
            textTheme: GoogleFonts.spaceGroteskTextTheme(
              ThemeData.dark().textTheme,
            ),
          ),

          home: const SplashScreen(),

          routes: {
            '/login': (_) => const LoginScreen(),
            '/signup': (_) => const SignupScreen(),
            '/email-verification': (_) =>
                const EmailVerificationScreen(),
            '/dashboard': (_) => const DashboardScreen(),
          },
        );
      },
    );
  }
}
