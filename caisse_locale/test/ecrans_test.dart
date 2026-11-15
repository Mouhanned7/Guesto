import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guesto_caisse/app.dart';
import 'package:guesto_caisse/data/services.dart';

import 'support.dart';

/// Parcours complets, écran par écran, sur une caisse en mémoire.
void main() {
  late Banc b;
  late Services services;

  setUp(() async {
    b = await Banc.creer();
    services = Services(b.db, horloge: () => b.maintenant);
    await services.catalogue.charger();
  });
  tearDown(() => b.fermer());

  Future<void> monter(WidgetTester t) async {
    t.view.physicalSize = const Size(1366, 768);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(CaisseApp(services: services));
    await t.pumpAndSettle();
  }

  /// Monte l'application, joue le test, puis DÉMONTE l'arbre : les flux de la
  /// base doivent être fermés avant la vérification des minuteurs en attente.
  void cas(String nom, Future<void> Function(WidgetTester) corps) {
    testWidgets(nom, (t) async {
      await monter(t);
      await corps(t);
      await t.pumpWidget(const SizedBox());
      await t.pumpAndSettle();
    });
  }

  Future<void> taper(WidgetTester t, String pin) async {
    for (final c in pin.split('')) {
      await t.tap(find.byKey(Key('touche-$c')));
      await t.pump();
    }
    // bcrypt tourne hors du moteur de test : on laisse le temps réel avancer.
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await t.pumpAndSettle();
  }

  cas('PIN faux : message d\'erreur, saisie remise à zéro', (t) async {
    await taper(t, '0000');
    expect(find.byKey(const Key('erreur-pin')), findsOneWidget);
    expect(find.text('Code incorrect'), findsOneWidget);
    expect(find.byKey(const Key('acteur')), findsNothing);
  });

  cas('PIN juste : la salle s\'ouvre avec le nom de la personne', (t) async {
    await taper(t, '1111');
    expect(find.text('Sami'), findsOneWidget);
    expect(find.byKey(const Key('table-table-1')), findsOneWidget);
    expect(find.text('Comptoir'), findsOneWidget);
  });

  cas('parcours : table → produits → total → encaissement espèces avec rendu', (
    t,
  ) async {
    await taper(t, '2222');

    // La caisse n'est pas ouverte : on propose le fond de caisse.
    expect(find.text('Ouvrir la caisse'), findsOneWidget);
    await t.tap(find.text('Ouvrir'));
    await t.pumpAndSettle();
    expect(await services.session.sessionOuverte(), isNotNull);

    await t.tap(find.byKey(const Key('table-table-1')));
    await t.pumpAndSettle();
    expect(find.text('Ticket vide'), findsOneWidget);

    // Un appui = une unité.
    await t.tap(find.byKey(const Key('produit-p-pizza')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('produit-p-pizza')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('produit-p-cafe')));
    await t.pumpAndSettle();
    expect(find.text('30.500 DT'), findsWidgets);
    expect(find.byKey(const Key('total')), findsOneWidget);
    expect(
      (t.widget(find.byKey(const Key('total'))) as Text).data,
      '30.500 DT',
    );

    // Catégorie : seulement les desserts.
    await t.tap(find.byKey(const Key('categorie-cat-desserts')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('produit-p-tiramisu')), findsOneWidget);
    expect(find.byKey(const Key('produit-p-pizza')), findsNothing);

    // Encaisser : la commande n'est pas servie, on la fait passer à « Prête ».
    await t.tap(
      find.byKey(const Key('etape-suivante')),
    ); // « Mettre en préparation »
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('etape-suivante'))); // « Marquer prête »
    await t.pumpAndSettle();
    expect(find.text('Prête'), findsOneWidget);

    await t.tap(find.byKey(const Key('encaisser')));
    await t.pumpAndSettle();
    expect(
      (t.widget(find.byKey(const Key('restant'))) as Text).data,
      '30.500 DT',
    );
    await t.tap(find.byKey(const Key('recu-50')));
    await t.pumpAndSettle();
    expect(
      (t.widget(find.byKey(const Key('rendu-apercu'))) as Text).data,
      'Rendu : 19.500 DT',
    );
    await t.tap(find.byKey(const Key('valider-encaissement')));
    await t.pumpAndSettle();
    expect(
      (t.widget(find.byKey(const Key('rendu'))) as Text).data,
      '19.500 DT',
    );
    await t.tap(find.text('OK'));
    await t.pumpAndSettle();

    // Retour à la salle ; la note est payée.
    expect(find.byKey(const Key('table-table-1')), findsOneWidget);
    final c = (await b.db.select(b.db.orders).get()).single;
    expect((c.statut, c.statutPaiement, c.total), ('paid', 'paid', 30500));
    final p = (await b.db.select(b.db.payments).get()).single;
    expect(
      (p.moyen, p.montant, p.pourboire, p.nomEncaisseur),
      ('cash', 30500, 0, 'Inès'),
    );
  });

  cas('garder la monnaie : le surplus devient pourboire, pas de rendu', (
    t,
  ) async {
    await taper(t, '2222');
    await t.tap(find.text('Ouvrir'));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('table-table-2')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('produit-p-cafe'))); // 2.500
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('etape-suivante')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('etape-suivante')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('encaisser')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('recu-5')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('garder-monnaie')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('valider-encaissement')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('rendu')), findsNothing);
    final p = (await b.db.select(b.db.payments).get()).single;
    expect((p.montant, p.pourboire), (2500, 2500));
  });

  cas('un refus de règle s\'affiche en français, sans planter', (t) async {
    await taper(t, '2222');
    await t.tap(find.text('Ouvrir'));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('table-table-3')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('produit-p-cafe')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('encaisser')));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('montant')), '999');
    await t.tap(find.byKey(const Key('valider-encaissement')));
    await t.pumpAndSettle();
    expect(
      find.textContaining('Le montant dépasse ce qui reste dû (2.500 DT)'),
      findsOneWidget,
    );
  });

  cas('verrouiller ramène à l\'écran de PIN depuis une vente', (t) async {
    await taper(t, '1111');
    await t.tap(
      find.text('Plus tard').evaluate().isEmpty
          ? find.text('Annuler')
          : find.text('Plus tard'),
    );
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('table-table-4')));
    await t.pumpAndSettle();
    services.acteur.value = null;
    await t.pumpAndSettle();
    expect(find.text('Entrez votre code'), findsOneWidget);
  });

  Future<void> ouvrirCaisse(WidgetTester t) async {
    await t.tap(find.text('Ouvrir'));
    await t.pumpAndSettle();
  }

  cas(
    'envoyer en cuisine : le bouton compte les plats restants puis passe à « Envoyé »',
    (t) async {
      await taper(t, '1111');
      await ouvrirCaisse(t);
      await t.tap(find.byKey(const Key('table-table-1')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('produit-p-pizza')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('produit-p-cafe')));
      await t.pumpAndSettle();
      expect(find.text('Envoyer en cuisine (2)'), findsOneWidget);

      await t.tap(find.byKey(const Key('envoyer-cuisine')));
      await t.pumpAndSettle();
      expect(find.text('Envoyé : 2 plat(s) sur 2 bon(s)'), findsOneWidget);
      expect(find.text('Envoyé'), findsOneWidget);
      final bons = (await b.db.select(b.db.printJobs).get()).where(
        (j) => j.genre == 'bon',
      );
      expect(bons.map((j) => j.cible).toSet(), {'st-cuisine', 'st-bar'});
    },
  );

  cas('addition : l\'aperçu porte la mention « non fiscal »', (t) async {
    await taper(t, '1111');
    await ouvrirCaisse(t);
    await t.tap(find.byKey(const Key('table-table-2')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('produit-p-cafe')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('addition')));
    await t.pumpAndSettle();
    final texte = (t.widget(
      find.byKey(const Key('apercu-texte')),
    ) as SelectableText).data!;
    expect(texte, contains('TICKET NON FISCAL'));
    expect(texte, contains('1 x Café'));
    expect(texte, contains('2.500 DT'));
    await t.tap(find.text('Fermer'));
    await t.pumpAndSettle();
  });

  cas('clôture aveugle : le responsable compte, puis voit l\'écart et le Z', (
    t,
  ) async {
    await taper(t, '1234');
    await ouvrirCaisse(t); // fond de caisse : 0

    await t.tap(find.byKey(const Key('menu-caisse')));
    await t.pumpAndSettle();
    await t.tap(find.text('Clôturer la caisse (Z)'));
    await t.pumpAndSettle();

    // Avant le comptage, l'écran ne montre PAS ce que le tiroir devrait contenir.
    expect(find.textContaining('attendu'), findsNothing);
    expect(find.text('Total compté : 0.000 DT'), findsOneWidget);
    await t.tap(find.byKey(const Key('billet-plus-5000')));
    await t.tap(find.byKey(const Key('billet-plus-5000')));
    await t.pumpAndSettle();
    expect(find.text('Total compté : 10.000 DT'), findsOneWidget);

    await t.tap(find.byKey(const Key('cloturer')));
    await t.pumpAndSettle();
    final z = (t.widget(
      find.byKey(const Key('apercu-texte')),
    ) as SelectableText).data!;
    expect(z, contains('RAPPORT Z N°1'));
    expect(z, contains('Espèces comptées'));
    expect(z, contains('ÉCART'));
    expect(z, contains('10.000'));
    expect(
      await services.session.sessionOuverte(),
      isNull,
      reason: 'la caisse est fermée',
    );
    await t.tap(find.text('Fermer'));
    await t.pumpAndSettle();
  });

  cas('un serveur ne peut pas clôturer : le refus s\'affiche', (t) async {
    await taper(t, '1111');
    await ouvrirCaisse(t);
    await t.tap(find.byKey(const Key('menu-caisse')));
    await t.pumpAndSettle();
    await t.tap(find.text('Clôturer la caisse (Z)'));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('cloturer')));
    await t.pumpAndSettle();
    expect(
      find.text('Clôture réservée au responsable du restaurant.'),
      findsOneWidget,
    );
    expect(await services.session.sessionOuverte(), isNotNull);
    await t.tap(find.text('Annuler'));
    await t.pumpAndSettle();
  });

  cas('mouvement d\'espèces : motif obligatoire, puis enregistré', (t) async {
    await taper(t, '2222');
    await ouvrirCaisse(t);
    await t.tap(find.byKey(const Key('menu-caisse')));
    await t.pumpAndSettle();
    await t.tap(find.text("Mouvement d'espèces"));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('mouvement-montant')), '2');
    await t.tap(find.byKey(const Key('mouvement-valider')));
    await t.pumpAndSettle();
    expect(find.text('Le motif est obligatoire.'), findsOneWidget);
    await t.enterText(find.byKey(const Key('mouvement-motif')), 'pain');
    await t.tap(find.byKey(const Key('mouvement-valider')));
    await t.pumpAndSettle();
    final m = (await b.db.select(b.db.caisseMouvements).get()).single;
    expect((m.sens, m.montant, m.motif), ('sortie', 2000, 'pain'));
  });

  cas('file d\'impression : un bon en panne se voit, et se rejoue', (t) async {
    await taper(t, '1111');
    await ouvrirCaisse(t);
    b.imprimante('memoire:cuisine').enPanne = true;
    await b.tickets.imprimerTest('st-cuisine');
    await b.impression.traiter();
    await t.tap(find.byKey(const Key('menu-caisse')));
    await t.pumpAndSettle();
    await t.tap(find.text("File d'impression"));
    await t.pumpAndSettle();
    expect(find.textContaining('en attente · 1 essai(s)'), findsOneWidget);
    expect(find.textContaining('hors service'), findsOneWidget);
    b.imprimante('memoire:cuisine').enPanne = false;
    await t.tap(find.byKey(const Key('reessayer-tout')));
    await t.pumpAndSettle();
    expect(find.textContaining('imprimé'), findsOneWidget);
  });

  cas(
    'synchro : pas de pastille tant que la caisse n\'est pas liée ; hors ligne, elle le dit',
    (t) async {
      await taper(t, '1111');
      await ouvrirCaisse(t);
      expect(find.byKey(const Key('etat-sync')), findsNothing);

      // Liée, mais aucune connexion au cloud : la caisse continue, la pastille avertit.
      await t.runAsync(() async {
        await services.moteur.lier('r-cloud');
        await services.moteur.synchroniser(config: true);
      });
      await t.pumpAndSettle();
      expect(find.textContaining('Hors ligne'), findsOneWidget);
      expect(
        find.byKey(const Key('table-table-1')),
        findsOneWidget,
        reason: 'la salle reste utilisable',
      );
    },
  );

  cas(
    'liaison au cloud : la boîte demande adresse, clé, e-mail et mot de passe',
    (t) async {
      await taper(t, '1111');
      await ouvrirCaisse(t);
      await t.tap(find.byKey(const Key('menu-caisse')));
      await t.pumpAndSettle();
      await t.tap(find.text('Liaison au cloud'));
      await t.pumpAndSettle();
      for (final k in [
        'liaison-url',
        'liaison-cle',
        'liaison-email',
        'liaison-mdp',
      ]) {
        expect(find.byKey(Key(k)), findsOneWidget, reason: k);
      }
      await t.tap(find.text('Fermer'));
      await t.pumpAndSettle();
    },
  );
}
