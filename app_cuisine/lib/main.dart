import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import 'ecran_appairage.dart';
import 'ecran_commandes.dart';
import 'poste.dart';
import 'theme.dart';

/// Guesto Cuisine — l'écran de poste.
///
/// Trois écrans en tout : appairage, commandes, et rien d'autre. C'est
/// volontaire. Un écran posé au passe n'a pas de navigation, pas de réglages,
/// pas de compte — il affiche ce qu'il y a à préparer, et un bouton pour dire
/// que c'est fait.
///
/// L'authentification, c'est le CODE D'APPAIRAGE du poste. Toute la sécurité
/// tient dans `station_orders(code)`, côté base.

/// Configuration Supabase — projet commun. Ces deux valeurs sont PUBLIQUES
/// (l'anon key est protégée par les policies RLS). Jamais de clé secrète ici.
class SupabaseConfig {
  SupabaseConfig._();

  static const url = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://jrbirsjowuktpvaympgr.supabase.co',
  );
  static const anonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: 'sb_publishable_nV2j7YAz9TW1qhSrmDFqVg_PNR2FZFH',
  );
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ),
  );

  // L'ÉCRAN NE S'ÉTEINT JAMAIS. C'est la première cause d'abandon d'un écran
  // de cuisine : un téléphone qui se met en veille est un poste aveugle, et
  // personne n'a les mains libres pour le rallumer.
  await WakelockPlus.enable();

  await Supabase.initialize(
    url: SupabaseConfig.url,
    // Clé de nouvelle génération (`sb_publishable_…`) : `publishableKey`, et
    // non `anonKey`, qui attend une clé JWT `eyJ…` désormais désactivée.
    publishableKey: SupabaseConfig.anonKey,
  );

  await Poste.instance.charger();

  runApp(const AppCuisine());
}

class AppCuisine extends StatelessWidget {
  const AppCuisine({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Guesto Cuisine',
      debugShowCheckedModeBanner: false,
      theme: Cuisine.theme,
      // Appairé une fois = appairé pour toujours : on ne redemande jamais le
      // code au démarrage.
      home: Poste.instance.appaire
          ? const EcranCommandes()
          : const EcranAppairage(),
    );
  }
}
