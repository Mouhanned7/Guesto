import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'theme/app_theme.dart';
import 'navigation/main_shell.dart';
import 'screens/splash/splash_screen.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/signup_screen.dart';
import 'screens/verification/id_capture_screen.dart';
import 'screens/verification/verification_pending_screen.dart';
import 'screens/invitations/invitations_screen.dart';
import 'screens/notifications/notifications_screen.dart';
import 'screens/orders/server_menu_screen.dart';
import 'screens/orders/history_screen.dart';
import 'screens/points/points_screen.dart';
import 'screens/messages/messages_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    statusBarBrightness: Brightness.dark,
  ));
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
        '/home': (_) => const MainShell(initialIndex: 0),
        '/orders': (_) => const MainShell(initialIndex: 1),
        '/tables': (_) => const MainShell(initialIndex: 2),
        '/profile': (_) => const MainShell(initialIndex: 3),
        // Back-buttoned detail / secondary screens.
        '/invitations': (_) => const InvitationsScreen(),
        '/notifications': (_) => const NotificationsScreen(),
        '/server-menu': (_) => const ServerMenuScreen(),
        '/history': (_) => const HistoryScreen(),
        '/points': (_) => const PointsScreen(),
        '/messages': (_) => const MessagesScreen(),
      },
    );
  }
}
