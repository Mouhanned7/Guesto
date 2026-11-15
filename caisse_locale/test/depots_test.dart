import 'package:drift/drift.dart' show Value;
import 'package:guesto_caisse/data/base.dart';
import 'package:guesto_caisse/data/depot_base.dart';
import 'package:guesto_caisse/data/encaissement_depot.dart';
import 'package:guesto_core/guesto_core.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

Matcher refus(String message) => throwsA(
  isA<RegleCaisseException>().having((e) => e.message, 'message', message),
);

void main() {
  late Banc b;
  setUp(() async => b = await Banc.creer());
  tearDown(() => b.fermer());

  group('PIN et personnel', () {
    test('identifie par PIN, rend le nom et le rôle', () async {
      final a = await b.personnel.identifierParPin('1111');
      expect(a?.nom, 'Sami');
      expect(a?.role, 'serveur');
      expect((await b.personnel.identifierParPin('1234'))?.role, 'owner');
    });

    test('PIN inconnu ou mal formé : null, sans explication', () async {
      expect(await b.personnel.identifierParPin('9999'), isNull);
      expect(await b.personnel.identifierParPin('12'), isNull);
      expect(await b.personnel.identifierParPin('abcd'), isNull);
    });

    test(
      'limite d\'essais : verrouillage après 5 échecs, levé au bout de 60 s',
      () async {
        for (var i = 0; i < 5; i++) {
          expect(await b.personnel.identifierParPin('0000'), isNull);
        }
        // Même le BON code est refusé pendant le verrou.
        await expectLater(
          b.personnel.identifierParPin('1111'),
          throwsA(
            isA<RegleCaisseException>().having(
              (e) => e.message,
              'message',
              startsWith("Trop d'essais"),
            ),
          ),
        );
        b.avancerDe(const Duration(seconds: 61));
        expect((await b.personnel.identifierParPin('1111'))?.nom, 'Sami');
      },
    );

    test('un succès remet le compteur d\'échecs à zéro', () async {
      for (var i = 0; i < 4; i++) {
        await b.personnel.identifierParPin('0000');
      }
      expect(await b.personnel.identifierParPin('1111'), isNotNull);
      for (var i = 0; i < 4; i++) {
        await b.personnel.identifierParPin('0000');
      }
      expect(
        await b.personnel.identifierParPin('1111'),
        isNotNull,
        reason: 'pas verrouillé',
      );
    });

    test(
      'SCN-PIN-01/02/03 : format, doublon, redéfinition de son propre PIN',
      () async {
        await expectLater(
          b.personnel.definirPin('srv-sami', '12'),
          refus('Le code doit contenir exactement quatre chiffres.'),
        );
        await expectLater(
          b.personnel.definirPin('srv-sami', '2222'),
          refus("Ce code est déjà utilisé par un autre membre de l'équipe."),
        );
        await b.personnel.definirPin('srv-sami', '1111'); // le sien : accepté
        await b.personnel.definirPin('srv-sami', '4821');
        expect((await b.personnel.identifierParPin('4821'))?.nom, 'Sami');
        expect(await b.personnel.identifierParPin('1111'), isNull);
      },
    );
  });

  group('session de caisse', () {
    test('ouverture avec fond, journalisée', () async {
      final s = await b.session.ouvrir(fondInitial: 50000);
      expect(s.fondInitial, 50000);
      expect(s.fermeeLe, isNull);
      final ops = await b.db.select(b.db.caisseOperations).get();
      expect(ops.single.type, 'ouverture');
      expect(ops.single.sessionId, s.id);
    });

    test('une seule session ouverte', () async {
      await b.session.ouvrir(fondInitial: 0);
      await expectLater(
        b.session.ouvrir(fondInitial: 0),
        refus('Une session de caisse est déjà ouverte.'),
      );
    });

    test('fond négatif refusé', () async {
      await expectLater(
        b.session.ouvrir(fondInitial: -1),
        refus('Le fond de caisse ne peut pas être négatif.'),
      );
    });
  });

  group('ouvrir une vente et ajouter des articles', () {
    test('SCN-VTE-01 : née confirmed, numéros continus, journalisée', () async {
      final a = await b.commandes.ouvrirVente(tableId: 'table-1', couverts: 0);
      final c = await b.commandes.lire(a);
      expect(c.statut, 'confirmed');
      expect(c.couverts, 1, reason: 'plancher à 1');
      expect(c.numero, 1);
      expect(c.confirmeLe, b.maintenant);
      final a2 = await b.commandes.ouvrirVente(tableId: 'table-2');
      expect((await b.commandes.lire(a2)).numero, 2);
      expect(
        (await b.db.select(b.db.caisseOperations).get()).map((o) => o.type),
        ['vente', 'vente'],
      );
    });

    test('SCN-VTE-02 : table inconnue', () async {
      await expectLater(
        b.commandes.ouvrirVente(tableId: 'nulle-part'),
        refus('Table introuvable.'),
      );
    });

    test(
      'SCN-VTE-03 corrigé : un canal invalide lève au lieu d\'être avalé',
      () async {
        await expectLater(
          b.commandes.ouvrirVente(tableId: 'table-1', canal: 'pizza'),
          refus('Canal inconnu : pizza'),
        );
        expect(await b.compter('orders'), 0, reason: 'rien n\'a été écrit');
      },
    );

    test('ajout : prix, TVA du produit, total recalculé', () async {
      final id = await b.commandes.ouvrirVente(tableId: 'table-1');
      await b.commandes.ajouterArticle(
        commandeId: id,
        produitId: 'p-pizza',
        quantite: 2,
      );
      await b.commandes.ajouterArticle(commandeId: id, produitId: 'p-cafe');
      final lignes = await b.commandes.lignes(id);
      expect(
        lignes.map((l) => (l.nom, l.quantite, l.prixUnitaire, l.tauxTva)),
        [('Pizza margherita', 2, 14000, 1900), ('Café', 1, 2500, 700)],
      );
      expect((await b.commandes.lire(id)).total, 30500);
    });

    test(
      'SCN-ART-01/06 : fusion des lignes identiques, quantité plancher à 1',
      () async {
        final id = await b.commandes.ouvrirVente(tableId: 'table-1');
        await b.commandes.ajouterArticle(commandeId: id, produitId: 'p-cafe');
        await b.commandes.ajouterArticle(
          commandeId: id,
          produitId: 'p-cafe',
          quantite: 2,
          note: '   ',
        );
        await b.commandes.ajouterArticle(
          commandeId: id,
          produitId: 'p-cafe',
          quantite: 0,
        );
        final l = await b.commandes.lignes(id);
        expect(l, hasLength(1));
        expect(l.single.quantite, 4);
      },
    );

    test('une note différente ne fusionne pas', () async {
      final id = await b.commandes.ouvrirVente(tableId: 'table-1');
      await b.commandes.ajouterArticle(commandeId: id, produitId: 'p-cafe');
      await b.commandes.ajouterArticle(
        commandeId: id,
        produitId: 'p-cafe',
        note: 'sans sucre',
      );
      expect(await b.commandes.lignes(id), hasLength(2));
    });

    test('SCN-ART-02 : happy hour 17:30 à Tunis, -20 % ; la ligne d\'avant ne fusionne pas', () async {
      final id = await b.commandes.ouvrirVente(tableId: 'table-1');
      await b.commandes.ajouterArticle(
        commandeId: id,
        produitId: 'p-jus',
      ); // 11:00 Tunis : 5000
      b.maintenant = DateTime.utc(2026, 11, 15, 16, 30); // 17:30 Tunis
      await b.commandes.ajouterArticle(
        commandeId: id,
        produitId: 'p-jus',
      ); // 4000
      expect((await b.commandes.lignes(id)).map((l) => l.prixUnitaire), [
        5000,
        4000,
      ]);
      expect((await b.commandes.lire(id)).total, 9000);
    });

    test('l\'offre (thé 3000 → 2500) et l\'happy hour : le plus bas, jamais cumulés', () async {
      b.maintenant = DateTime.utc(2026, 11, 15, 16, 30);
      final id = await b.commandes.ouvrirVente(tableId: 'table-1');
      await b.commandes.ajouterArticle(commandeId: id, produitId: 'p-the');
      // offre 2500 ; happy hour 3000 × 0,8 = 2400 : l'happy hour gagne.
      expect((await b.commandes.lignes(id)).single.prixUnitaire, 2400);
    });

    test('SCN-ART-04 : produit inconnu', () async {
      final id = await b.commandes.ouvrirVente(tableId: 'table-1');
      await expectLater(
        b.commandes.ajouterArticle(commandeId: id, produitId: 'x'),
        refus('Produit introuvable dans votre carte.'),
      );
    });

    test('note close : plus rien ne s\'ajoute', () async {
      final id = await b.commandes.ouvrirVente(tableId: 'table-1');
      await b.commandes.ajouterArticle(commandeId: id, produitId: 'p-cafe');
      await b.commandes.avancer(id, StatutCommande.served);
      await b.encaissement.encaisser(commandeId: id, moyen: MoyenPaiement.cash);
      await expectLater(
        b.commandes.ajouterArticle(commandeId: id, produitId: 'p-cafe'),
        refus("Cette note est close : on n'y ajoute plus rien."),
      );
    });
  });

  group('gestes sur les lignes', () {
    late String id;
    setUp(() async {
      id = await b.commandes.ouvrirVente(tableId: 'table-1');
      await b.commandes.ajouterArticle(
        commandeId: id,
        produitId: 'p-pizza',
        quantite: 2,
      ); // 28000
      await b.commandes.ajouterArticle(
        commandeId: id,
        produitId: 'p-cafe',
      ); // 2500
    });

    Future<LigneCommandeLocale> ligne(String nom) async =>
        (await b.commandes.lignes(id)).firstWhere((l) => l.nom == nom);

    test('SCN-ART-07/08/09 : changer la quantité', () async {
      final l = await ligne('Pizza margherita');
      await expectLater(
        b.commandes.changerQuantite(l.id, 0),
        refus(
          'Pour retirer un plat, utilisez « Annuler la ligne » — un motif est obligatoire.',
        ),
      );
      final avant = await b.compter('caisse_operations');
      await b.commandes.changerQuantite(l.id, 2);
      expect(
        await b.compter('caisse_operations'),
        avant,
        reason: 'inchangé : rien à journaliser',
      );
      await b.commandes.changerQuantite(l.id, 3);
      expect((await b.commandes.lire(id)).total, 44500);
      final dernier = (await b.db.select(b.db.caisseOperations).get()).last;
      expect(dernier.type, 'quantite');
      expect(dernier.motif, 'Pizza margherita : 2 → 3');
    });

    test('SCN-REM-08/09 : annuler une ligne exige un motif, la ligne reste en base', () async {
      final l = await ligne('Pizza margherita');
      await expectLater(
        b.commandes.annulerLigne(l.id, '  '),
        refus("Le motif d'annulation est obligatoire."),
      );
      await b.commandes.annulerLigne(l.id, 'plat renvoyé');
      final apres = await ligne('Pizza margherita');
      expect(apres.rejetee, isTrue);
      expect(apres.motifAnnulation, 'plat renvoyé');
      expect((await b.commandes.lire(id)).total, 2500);
      expect(await b.compter('order_items'), 2);
    });

    test('SCN-REM-07 : offrir puis annuler l\'offert', () async {
      final l = await ligne('Café');
      await b.commandes.offrirLigne(l.id);
      expect((await b.commandes.lire(id)).total, 28000);
      await b.commandes.offrirLigne(l.id, offert: false);
      expect((await b.commandes.lire(id)).total, 30500);
    });

    test('SCN-REM-01/03/04 : remise de ligne', () async {
      final l = await ligne('Pizza margherita');
      expect(
        await b.commandes.remiseLigne(l.id, pourcentCentiemes: 1000),
        2800,
      );
      expect((await b.commandes.lire(id)).total, 27700);
      expect(
        await b.commandes.remiseLigne(l.id, montant: 99999),
        28000,
        reason: 'plafonnée au brut',
      );
      await expectLater(
        b.commandes.remiseLigne(l.id, pourcentCentiemes: 10001),
        refus('Le pourcentage doit être compris entre 0 et 100.'),
      );
    });

    test(
      'SCN-REM-10 : remise de note après remises de ligne et offerts',
      () async {
        final pizza = await ligne('Pizza margherita');
        await b.commandes.remiseLigne(pizza.id, montant: 3000); // 25000
        await b.commandes.offrirLigne((await ligne('Café')).id);
        expect(
          await b.commandes.remiseCommande(id, pourcentCentiemes: 1000),
          2500,
        );
        expect((await b.commandes.lire(id)).total, 22500);
      },
    );

    test('SCN-CAN-02 : livraison, frais par défaut du restaurant', () async {
      await (b.db.update(b.db.restaurants))
          .write(const RestaurantsCompanion(fraisLivraisonDefaut: Value(3000)));
      await b.catalogue.charger();
      await expectLater(
        b.commandes.definirCanal(id, 'livraison'),
        refus('Une livraison demande une adresse.'),
      );
      await b.commandes.definirCanal(id, 'livraison', adresse: 'Rue X');
      expect((await b.commandes.lire(id)).total, 33500);
      await b.commandes.definirCanal(id, 'a_emporter');
      final c = await b.commandes.lire(id);
      expect((c.total, c.fraisLivraison), (30500, 0));
      expect(c.adresseLivraison, isNull);
    });

    test(
      'atomicité : un geste refusé n\'écrit RIEN (ni journal, ni outbox)',
      () async {
        final journal = await b.compter('caisse_operations');
        final outbox = await b.compter('sync_outbox');
        final l = await ligne('Café');
        await expectLater(
          b.commandes.remiseLigne(l.id, pourcentCentiemes: -5),
          throwsA(isA<RegleCaisseException>()),
        );
        expect(await b.compter('caisse_operations'), journal);
        expect(await b.compter('sync_outbox'), outbox);
      },
    );

    test('chaque geste journalise son auteur ; sans PIN : « Compte du restaurant »', () async {
      final gerant = (await b.personnel.identifierParPin('1234'))!;
      final l = await ligne('Café');
      await b.commandes.offrirLigne(l.id, acteur: gerant);
      await b.commandes.offrirLigne(l.id, offert: false);
      final ops = (await b.db.select(b.db.caisseOperations).get())
          .where((o) => o.type == 'offert')
          .toList();
      expect(ops.map((o) => o.nomAffiche), ['Gérant', Acteur.compteRestaurant]);
      expect(ops.first.serveurId, 'srv-gerant');
    });

    test(
      'chaque écriture alimente l\'outbox dans la même transaction',
      () async {
        final tables = (await b.db.select(b.db.syncOutbox).get())
            .map((e) => e.entite)
            .toSet();
        expect(
          tables,
          containsAll(['orders', 'order_items', 'caisse_operations']),
        );
      },
    );
  });

  group('cycle et encaissement', () {
    late String id;
    setUp(() async {
      id = await b.commandes.ouvrirVente(tableId: 'table-1');
      await b.commandes.ajouterArticle(
        commandeId: id,
        produitId: 'p-pizza',
        quantite: 1,
      ); // 14000
      await b.commandes.ajouterArticle(
        commandeId: id,
        produitId: 'p-tiramisu',
        quantite: 1,
      ); // 8000 → 22000
    });

    test('avancer enchaîne les étapes et horodate chacune', () async {
      b.avancerDe(const Duration(minutes: 5));
      await b.commandes.avancer(id, StatutCommande.served);
      final c = await b.commandes.lire(id);
      expect(c.statut, 'served');
      expect(c.preparationLe, b.maintenant);
      expect(c.serviLe, b.maintenant);
      expect(c.payeLe, isNull);
    });

    test('pas de saut ni de retour en arrière', () async {
      await expectLater(
        b.commandes.avancer(id, StatutCommande.selection),
        throwsA(isA<RegleCaisseException>()),
      );
    });

    test(
      'SCN-PAY-01 : solde en espèces d\'une commande servie → paid',
      () async {
        await b.commandes.avancer(id, StatutCommande.served);
        final d = await b.encaissement.encaisser(
          commandeId: id,
          moyen: MoyenPaiement.cash,
        );
        expect(d.montant, 22000);
        expect(d.nouveauStatut, StatutCommande.paid);
        final c = await b.commandes.lire(id);
        expect((c.statut, c.statutPaiement), ('paid', 'paid'));
        expect(c.payeLe, b.maintenant);
        expect(await b.encaissement.restant(id), 0);
      },
    );

    test('SCN-PAY-02/03/04 : partiel, dépassement, déjà réglée', () async {
      await b.commandes.avancer(id, StatutCommande.served);
      final d = await b.encaissement.encaisser(
        commandeId: id,
        moyen: MoyenPaiement.card,
        montant: 12000,
      );
      expect(d.restantApres, 10000);
      expect((await b.commandes.lire(id)).statutPaiement, 'partial');
      await expectLater(
        b.encaissement.encaisser(
          commandeId: id,
          moyen: MoyenPaiement.cash,
          montant: 11000,
        ),
        refus(
          'Le montant dépasse ce qui reste dû (10.000 DT). Un surplus se saisit en pourboire.',
        ),
      );
      await b.encaissement.encaisser(commandeId: id, moyen: MoyenPaiement.cash);
      await expectLater(
        b.encaissement.encaisser(commandeId: id, moyen: MoyenPaiement.cash),
        refus('Cette note est déjà réglée.'),
      );
    });

    test('SCN-PAY-06 : le pourboire est à part du restant', () async {
      await b.commandes.avancer(id, StatutCommande.served);
      await b.encaissement.encaisser(
        commandeId: id,
        moyen: MoyenPaiement.cash,
        pourboire: 2000,
      );
      final p = (await b.db.select(b.db.payments).get()).single;
      expect((p.montant, p.pourboire), (22000, 2000));
    });

    test('SCN-PAY-08 + décision n° 11 : payée d\'avance, passe paid en arrivant à « Prête »', () async {
      await b.encaissement.encaisser(commandeId: id, moyen: MoyenPaiement.cash);
      var c = await b.commandes.lire(id);
      expect((c.statut, c.statutPaiement), ('confirmed', 'paid'));
      await b.commandes.avancer(id, StatutCommande.served);
      c = await b.commandes.lire(id);
      expect(c.statut, 'paid');
      expect(c.payeLe, isNotNull);
    });

    test('SCN-PAY-09/10/11 : annuler un règlement (note PAS encore payée, par un responsable)', () async {
      final gerant = (await b.personnel.identifierParPin('1234'))!;
      await b.commandes.avancer(id, StatutCommande.served);
      await b.encaissement.encaisser(
        commandeId: id,
        moyen: MoyenPaiement.cash,
        montant: 10000,
      );
      await b.encaissement.encaisser(
        commandeId: id,
        moyen: MoyenPaiement.card,
        montant: 5000,
      );
      final premier = (await b.db.select(b.db.payments).get()).first;
      await expectLater(
        b.encaissement.annulerReglement(premier.id, '', acteur: gerant),
        refus('Le motif est obligatoire pour annuler un règlement.'),
      );
      expect(
        await b.encaissement.annulerReglement(
          premier.id,
          'erreur de saisie',
          acteur: gerant,
        ),
        17000,
      );
      final c = await b.commandes.lire(id);
      expect((c.statut, c.statutPaiement), ('served', 'partial'));
      await expectLater(
        b.encaissement.annulerReglement(premier.id, 'encore', acteur: gerant),
        refus('Règlement introuvable, ou déjà annulé.'),
      );
      expect(
        (await b.db.select(b.db.payments).get()).where(
          (p) => p.etat == 'refunded',
        ),
        hasLength(1),
      );
    });

    test(
      'DÉCISION n° 4 : une note PAYÉE ne se défait pas, on la rembourse',
      () async {
        final gerant = (await b.personnel.identifierParPin('1234'))!;
        await b.commandes.avancer(id, StatutCommande.served);
        await b.encaissement.encaisser(
          commandeId: id,
          moyen: MoyenPaiement.cash,
        );
        final p = (await b.db.select(b.db.payments).get()).single;
        await expectLater(
          b.encaissement.annulerReglement(p.id, 'erreur', acteur: gerant),
          refus('Cette note est payée : faites un remboursement.'),
        );
      },
    );

    test('un règlement annulé ne compte plus dans le restant', () async {
      await b.commandes.avancer(id, StatutCommande.served);
      await b.encaissement.encaisser(
        commandeId: id,
        moyen: MoyenPaiement.cash,
        montant: 5000,
      );
      final p = (await b.db.select(b.db.payments).get()).single;
      await b.encaissement.annulerReglement(p.id, 'erreur');
      expect(await b.encaissement.restant(id), 22000);
      expect((await b.commandes.lire(id)).statutPaiement, 'unpaid');
    });

    test(
      'la ventilation TVA suit les lignes (14000 à 19 %, 8000 à 19 %)',
      () async {
        final v = await b.commandes.ventilation(id);
        expect(v, hasLength(1));
        expect((v.single.tauxCentiemes, v.single.ttc), (1900, 22000));
      },
    );
  });
}
