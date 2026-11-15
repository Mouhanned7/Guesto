import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'app.dart';
import 'data/base.dart';
import 'data/demo.dart';
import 'data/sauvegarde_depot.dart';
import 'data/services.dart';
import 'ui/ecran_gestion.dart' show dossierSauvegardes;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // WAL + synchronous NORMAL : beaucoup de petites écritures, sans bloquer
  // l'interface (plan §9.2). La base tourne dans un isolate séparé.
  final db = CaisseDb(
    driftDatabase(
      name: 'guesto_caisse',
      native: DriftNativeOptions(
        shareAcrossIsolates: true,
        setup: (raw) {
          raw.execute('PRAGMA journal_mode = WAL;');
          raw.execute('PRAGMA synchronous = NORMAL;');
        },
      ),
    ),
  );

  // Données de démonstration : base vide ET mode debug uniquement.
  if (kDebugMode) await chargerDemoSiVide(db);

  final services = Services(db);
  await services.catalogue.charger();
  services.file.demarrer(); // file d'impression : réessais en arrière-plan
  await services.moteur.rafraichirEtat();
  await services.liaison.restaurerSession(); // silencieux si hors ligne
  services.boucle
      .demarrer(); // synchronisation avec le cloud, si la caisse est liée
  // Réseau local : téléphones des serveurs et écrans cuisine. Un port déjà pris
  // ne doit pas empêcher la caisse de vendre.
  try {
    await services.lan.demarrer();
  } catch (_) {}
  // Sauvegarde automatique toutes les heures.
  BoucleSauvegarde(services.sauvegarde, dossierSauvegardes).demarrer();
  runApp(CaisseApp(services: services));
}
