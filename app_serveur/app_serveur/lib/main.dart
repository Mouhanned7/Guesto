import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'data/supabase_config.dart';
import 'theme/app_theme.dart';
import 'navigation/main_shell.dart';
import 'screens/splash/splash_screen.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/signup_screen.dart';
import 'screens/verification/id_capture_screen.dart';
import 'screens/verification/verification_pending_screen.dart';
import 'screens/invitations/invitations_screen.dart';
import 'screens/orders/server_menu_screen.dart';
import 'screens/orders/history_screen.dart';
import 'screens/profile/profile_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    statusBarBrightness: Brightness.dark,
  ));
  await Supabase.initialize(
    url: SupabaseConfig.url,
    publishableKey: SupabaseConfig.anonKey,
  );
  runApp(const GuestoServeurApp());
}

class GuestoServeurApp extends StatelessWidget {
  const GuestoServeurApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Guesto Serveur',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      initialRoute: '/',
      routes: {
        '/': (_) => const SplashScreen(),
        '/login': (_) => const LoginScreen(),
        '/signup': (_) => const SignupScreen(),
        '/verify': (_) => const IdCaptureScreen(),
        '/verify-pending': (_) => const VerificationPendingScreen(),
        // Primary tabs — resolve to the shell so the bottom nav is always present.
        // Maquette : Tables / Messages / Points / Alertes / Stats.
        '/home': (_) => const MainShell(initialIndex: 0),
        '/tables': (_) => const MainShell(initialIndex: 0),
        '/messages': (_) => const MainShell(initialIndex: 1),
        '/points': (_) => const MainShell(initialIndex: 2),
        '/notifications': (_) => const MainShell(initialIndex: 3),
        '/stats': (_) => const MainShell(initialIndex: 4),
        // Back-buttoned detail / secondary screens.
        '/invitations': (_) => const InvitationsScreen(),
        '/server-menu': (_) => const ServerMenuScreen(),
        '/history': (_) => const HistoryScreen(),
        '/orders': (_) => const HistoryScreen(),
        '/profile': (_) => const ProfileScreen(),
      },
    );
  }
}
