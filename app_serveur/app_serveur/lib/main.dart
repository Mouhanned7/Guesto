import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
// `Session` de gotrue entre en conflit avec notre Session applicative.
import 'package:supabase_flutter/supabase_flutter.dart' hide Session;

import 'data/supabase_config.dart';
import 'data/push_service.dart';
import 'data/session.dart';
import 'theme/app_theme.dart';
import 'navigation/main_shell.dart';
import 'screens/splash/splash_screen.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/signup_screen.dart';
import 'screens/verification/id_capture_screen.dart';
import 'screens/verification/verification_pending_screen.dart';
import 'screens/invitations/invitations_screen.dart';
import 'screens/messages/support_screen.dart';
import 'screens/orders/server_menu_screen.dart';
import 'screens/orders/history_screen.dart';
import 'screens/profile/profile_screen.dart';
import 'screens/profile/limited_profile_screen.dart';
import 'lan/ecran_lan.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark,
    ),
  );
  //this is jjust for the test
  await Supabase.initialize(
    url: SupabaseConfig.url,
    publishableKey: SupabaseConfig.anonKey,
  );
  // Push (OneSignal) : sans App ID configuré, c'est un no-op.
  await PushService.init();
  // Session déjà ouverte (relance de l'app) → on rattache l'appareil.
  if (Session.isLoggedIn) await PushService.linkCurrentUser();
  runApp(const GuestoServeurApp());
}

class GuestoServeurApp extends StatelessWidget {
  const GuestoServeurApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Guesto Serveur',
      // Permet d'ouvrir une commande depuis un clic sur une notification push
      // (navigation déclenchée hors de l'arbre de widgets).
      navigatorKey: PushService.navigatorKey,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      initialRoute: '/',
      routes: {
        '/': (_) => const SplashScreen(),
        // Mode « salle hors ligne » : le téléphone parle à la caisse en réseau
        // local, sans Internet ni compte Supabase.
        '/lan': (_) => const EcranLan(),
        '/login': (_) => const LoginScreen(),
        '/signup': (_) => const SignupScreen(),
        '/verify': (_) => const IdCaptureScreen(),
        '/verify-pending': (_) => const VerificationPendingScreen(),
        // Profil en lecture seule pendant la vérification d'identité.
        '/limited-profile': (_) => const LimitedProfileScreen(),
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
        // Fil support serveur ↔ équipe Guesto (superadmin).
        '/support': (_) => const SupportScreen(),
        '/server-menu': (_) => const ServerMenuScreen(),
        '/history': (_) => const HistoryScreen(),
        '/orders': (_) => const HistoryScreen(),
        '/profile': (_) => const ProfileScreen(),
      },
    );
  }
}
