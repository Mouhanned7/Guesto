// ignore_for_file: avoid_print
// Caisse de DÉMONSTRATION sans écran, pour tester les apps mobiles en réseau
// local sans lancer l'application de bureau (ni Windows, ni Xcode).
//
//   cd caisse_locale
//   flutter test tool/caisse_demo_test.dart
//
// Elle écoute sur le port 8787 (découverte UDP 8788) avec les données de démo,
// prépare une commande déjà envoyée en cuisine (2 pizzas + 1 café), et affiche
// un code d'appairage toutes les minutes (un code sert une fois, 10 minutes).
// Depuis l'émulateur Android, l'adresse de la caisse est `10.0.2.2:8787`.
// Elle s'arrête seule au bout de 30 minutes.
//
// Ce fichier n'est PAS dans `test/` : `flutter test` ne le lance pas.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:guesto_caisse/data/services.dart';
import 'package:guesto_caisse/lan/serveur_lan.dart';

import '../test/support.dart';

void main() {
  test(
    'caisse de démonstration sur le réseau local',
    () async {
      final b = await Banc.creer();
      final s = Services(b.db);
      await s.catalogue.charger();
      final serveur = ServeurLan(s);
      await serveur.demarrer();

      // Une commande déjà partie en cuisine, pour que l'écran de poste ait du
      // travail dès l'appairage.
      final gerant = await s.personnel.identifierParPin('1234');
      final id = await s.commandes.ouvrirVente(tableId: 'table-1', acteur: gerant);
      await s.commandes.ajouterArticle(
        commandeId: id,
        produitId: 'p-pizza',
        quantite: 2,
        acteur: gerant,
      );
      await s.commandes.ajouterArticle(
        commandeId: id,
        produitId: 'p-cafe',
        acteur: gerant,
      );
      await s.tickets.envoyerEnCuisine(id, acteur: gerant);

      void code() => print(
        'CODE_APPAIRAGE ${s.appareils.ouvrirAppairage()} '
        '(port ${serveur.portEcoute})',
      );
      code();
      final minuteur = Timer.periodic(const Duration(minutes: 1), (_) => code());
      await Future<void>.delayed(const Duration(minutes: 30));
      minuteur.cancel();
      await serveur.arreter();
      await b.fermer();
    },
    timeout: const Timeout(Duration(minutes: 31)),
  );
}
