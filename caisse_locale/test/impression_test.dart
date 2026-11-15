import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:guesto_caisse/data/base.dart';
import 'package:guesto_caisse/data/depot_base.dart';
import 'package:guesto_caisse/data/encaissement_depot.dart';
import 'package:guesto_caisse/data/impression_depot.dart';
import 'package:guesto_caisse/impression/document.dart';
import 'package:guesto_caisse/impression/escpos.dart';
import 'package:guesto_core/guesto_core.dart';

import 'support.dart';

Matcher refus(String message) => throwsA(
  isA<RegleCaisseException>().having((e) => e.message, 'message', message),
);

bool contient(Uint8List octets, List<int> motif) {
  for (var i = 0; i + motif.length <= octets.length; i++) {
    var ok = true;
    for (var j = 0; j < motif.length; j++) {
      if (octets[i + j] != motif[j]) {
        ok = false;
        break;
      }
    }
    if (ok) return true;
  }
  return false;
}

void main() {
  group('encodeur ESC/POS', () {
    test('initialise, choisit CP858, et coupe à la fin', () {
      final o = EscPos.encoder(DocumentImp()..texte('Bonjour'));
      expect(o.sublist(0, 5), [0x1B, 0x40, 0x1B, 0x74, 19]);
      expect(o.sublist(o.length - 4), [0x1D, 0x56, 0x42, 0x00]);
      expect(contient(o, 'Bonjour'.codeUnits), isTrue);
    });

    test('accents français en CP858, caractère inconnu → ?', () {
      expect(EscPos.encoderTexte('éèêàçùûôîÉÀÇ'), [
        0x82,
        0x8A,
        0x88,
        0x85,
        0x87,
        0x97,
        0x96,
        0x93,
        0x8C,
        0x90,
        0xB7,
        0x80,
      ]);
      expect(EscPos.encoderTexte('œ — ’ ×'), 'oe - \' x'.codeUnits);
      expect(EscPos.encoderTexte('日本'), [0x3F, 0x3F]);
    });

    test('tiroir seul : impulsion ESC p, sans coupe ni papier', () {
      final o = EscPos.encoder(DocumentImp()..tiroir());
      expect(contient(o, EscPos.impulsionTiroir), isTrue);
      expect(EscPos.impulsionTiroir, [0x1B, 0x70, 0x00, 0x19, 0xFA]);
      expect(contient(o, [0x1D, 0x56]), isFalse);
    });

    test('gras et grand sont posés puis remis à zéro', () {
      final o = EscPos.encoder(
        DocumentImp()..centre('X', gras: true, grand: true),
      );
      expect(contient(o, [0x1B, 0x45, 1]), isTrue);
      expect(contient(o, [0x1D, 0x21, 0x11]), isTrue);
      expect(contient(o, [0x1B, 0x61, 1]), isTrue, reason: 'centré');
      expect(contient(o, [0x1D, 0x21, 0x00]), isTrue);
    });

    test(
      'colonnes : le prix reste aligné à droite, le libellé est tronqué',
      () {
        expect(mettreEnColonnes('Café', '2.500', 20), 'Café           2.500');
        final l = mettreEnColonnes(
          'Grillade mixte royale du chef',
          '28.000',
          20,
        );
        expect(l.length, 20);
        expect(l.endsWith('28.000'), isTrue);
      },
    );

    test('découpage aux espaces', () {
      expect(decouper('un deux trois quatre', 9), [
        'un deux',
        'trois',
        'quatre',
      ]);
      expect(decouper('abcdefghij', 4), ['abcd', 'efgh', 'ij']);
    });

    test('papier 58 mm : 32 colonnes', () {
      final t = (DocumentImp()..separateur()).enTexte(largeur: 32);
      expect(t.trim().length, 32);
    });
  });

  group('file d\'impression persistante', () {
    late Banc b;
    setUp(() async => b = await Banc.creer());
    tearDown(() => b.fermer());

    Future<String> poser(String cible, String texte) =>
        b.impression.enfilerDocument(
          genre: 'test',
          cible: cible,
          titre: texte,
          document: DocumentImp()..texte(texte),
        );

    Future<TravailImpression> travail(String id) => (b.db.select(
      b.db.printJobs,
    )..where((j) => j.id.equals(id))).getSingle();

    test(
      'un travail part vers l\'imprimante de sa cible et passe « imprime »',
      () async {
        final id = await poser('st-cuisine', 'bon 1');
        expect(await b.impression.traiter(), 1);
        final j = await travail(id);
        expect((j.etat, j.tentatives, j.derniereErreur), ('imprime', 1, null));
        expect(j.imprimeLe, b.maintenant);
        expect(b.imprimante('memoire:cuisine').envois, hasLength(1));
        expect(b.imprimante('memoire:bar').envois, isEmpty);
      },
    );

    test(
      'imprimante en panne : réessais à 3, 10, 30 puis 60 s (répété)',
      () async {
        b.imprimante('memoire:cuisine').enPanne = true;
        final id = await poser('st-cuisine', 'bon');
        final attendus = [3, 10, 30, 60, 60, 60];
        for (var n = 1; n <= attendus.length; n++) {
          expect(await b.impression.traiter(), 0);
          final j = await travail(id);
          expect(j.etat, 'en_attente');
          expect(j.tentatives, n);
          expect(j.derniereErreur, contains('hors service'));
          expect(
            j.prochaineTentative,
            b.maintenant.add(Duration(seconds: attendus[n - 1])),
          );
          b.avancerDe(Duration(seconds: attendus[n - 1]));
        }
      },
    );

    test(
      'avant l\'échéance on ne réessaie pas ; imprimante revenue → ça sort',
      () async {
        final cuisine = b.imprimante('memoire:cuisine')..enPanne = true;
        final id = await poser('st-cuisine', 'bon');
        await b.impression.traiter();
        cuisine.enPanne = false;
        b.avancerDe(const Duration(seconds: 2));
        expect(await b.impression.traiter(), 0, reason: 'trop tôt (3 s)');
        b.avancerDe(const Duration(seconds: 2));
        expect(await b.impression.traiter(), 1);
        expect((await travail(id)).etat, 'imprime');
      },
    );

    test('l\'ordre est gardé PAR imprimante ; une autre imprimante ne l\'attend pas', () async {
      b.imprimante('memoire:cuisine').enPanne = true;
      final c1 = await poser('st-cuisine', 'cuisine 1');
      final c2 = await poser('st-cuisine', 'cuisine 2');
      final bar = await poser('st-bar', 'bar 1');
      expect(await b.impression.traiter(), 1);
      expect((await travail(bar)).etat, 'imprime');
      expect((await travail(c1)).tentatives, 1);
      expect(
        (await travail(c2)).tentatives,
        0,
        reason: 'attend le premier bon de cette imprimante',
      );
    });

    test('la file SURVIT à un redémarrage : un autre dépôt sur la même base reprend', () async {
      b.imprimante('memoire:cuisine').enPanne = true;
      final id = await poser('st-cuisine', 'bon');
      await b.impression.traiter();
      b.imprimante('memoire:cuisine').enPanne = false;
      final apresRedemarrage = ImpressionDepot(
        b.db,
        b.reglages,
        horloge: () => b.maintenant,
        fabrique: (c) => b.imprimante(c),
      );
      b.avancerDe(const Duration(seconds: 5));
      expect(await apresRedemarrage.traiter(), 1);
      expect((await travail(id)).etat, 'imprime');
    });

    test(
      'aucune imprimante configurée : le travail reste, avec son erreur',
      () async {
        await (b.db.update(b.db.stations)
              ..where((s) => s.id.equals('st-cuisine')))
            .write(const StationsCompanion(imprimante: Value('')));
        final id = await poser('st-cuisine', 'bon');
        await b.impression.traiter();
        final j = await travail(id);
        expect(j.etat, 'en_attente');
        expect(j.derniereErreur, 'Aucune imprimante configurée');
      },
    );

    test('abandonner et réimprimer (duplicata)', () async {
      b.imprimante('memoire:cuisine').enPanne = true;
      final id = await poser('st-cuisine', 'bon');
      await b.impression.abandonner(id);
      expect(await b.impression.traiter(), 0);
      expect((await travail(id)).etat, 'abandonne');

      b.imprimante('memoire:cuisine').enPanne = false;
      final copie = await b.impression.reimprimer(id);
      await b.impression.traiter();
      final j = await travail(copie);
      expect((j.etat, j.titre), ('imprime', 'bon (duplicata)'));
    });

    test('reessayerMaintenant ignore les délais', () async {
      final cuisine = b.imprimante('memoire:cuisine')..enPanne = true;
      final id = await poser('st-cuisine', 'bon');
      await b.impression.traiter();
      cuisine.enPanne = false;
      await b.impression.reessayerMaintenant();
      expect((await travail(id)).etat, 'imprime');
    });
  });

  group('tiroir-caisse', () {
    late Banc b;
    late Acteur gerant;
    setUp(() async {
      b = await Banc.creer();
      gerant = (await b.personnel.identifierParPin('1234'))!;
    });
    tearDown(() => b.fermer());

    Future<List<TravailImpression>> tiroirs() async =>
        (await b.db.select(b.db.printJobs).get())
            .where((j) => j.genre == 'tiroir')
            .toList();

    Future<String> vente({required MoyenPaiement moyen}) async {
      final id = await b.commandes.ouvrirVente(tableId: 'table-1');
      await b.commandes.ajouterArticle(commandeId: id, produitId: 'p-cafe');
      await b.commandes.avancer(id, StatutCommande.served);
      await b.encaissement.encaisser(commandeId: id, moyen: moyen);
      return id;
    }

    test('ouverture manuelle : travail en file ET geste journalisé avec son auteur', () async {
      await b.impression.ouvrirTiroir(acteur: gerant, motif: 'monnaie');
      expect(await tiroirs(), hasLength(1));
      final op = (await b.db.select(b.db.caisseOperations).get()).single;
      expect(
        (op.type, op.nomAffiche, op.motif),
        ('tiroir', 'Gérant', 'monnaie'),
      );
      await b.impression.traiter();
      expect(
        contient(
          b.imprimante('memoire:caisse').envois.single,
          EscPos.impulsionTiroir,
        ),
        isTrue,
      );
    });

    test('un règlement en ESPÈCES ouvre le tiroir, pas une carte', () async {
      await vente(moyen: MoyenPaiement.card);
      expect(await tiroirs(), isEmpty);
      await vente(moyen: MoyenPaiement.cash);
      // vente() réutilise table-1 libérée : un seul tiroir au total.
      expect(await tiroirs(), hasLength(1));
    });

    test('réglage « tiroir automatique : non »', () async {
      await b.reglages.ecrire('tiroir_auto', 'non');
      await vente(moyen: MoyenPaiement.cash);
      expect(await tiroirs(), isEmpty);
    });

    test('un encaissement refusé n\'ouvre PAS le tiroir', () async {
      final id = await b.commandes.ouvrirVente(tableId: 'table-2');
      await b.commandes.ajouterArticle(commandeId: id, produitId: 'p-cafe');
      await expectLater(
        b.encaissement.encaisser(
          commandeId: id,
          moyen: MoyenPaiement.cash,
          montant: 99999,
        ),
        throwsA(isA<RegleCaisseException>()),
      );
      expect(await tiroirs(), isEmpty);
    });
  });

  group('envoi en cuisine et au bar', () {
    late Banc b;
    late Acteur sami;
    late String id;
    setUp(() async {
      b = await Banc.creer();
      sami = (await b.personnel.identifierParPin('1111'))!;
      id = await b.commandes.ouvrirVente(tableId: 'table-1', acteur: sami);
      await b.commandes.ajouterArticle(
        commandeId: id,
        produitId: 'p-pizza',
        quantite: 2,
      );
      await b.commandes.ajouterArticle(commandeId: id, produitId: 'p-tiramisu');
      await b.commandes.ajouterArticle(
        commandeId: id,
        produitId: 'p-cafe',
        note: 'sans sucre',
      );
    });
    tearDown(() => b.fermer());

    Future<List<TravailImpression>> bons() async =>
        (await b.db.select(b.db.printJobs).get())
            .where((j) => j.genre == 'bon')
            .toList();

    test('chaque poste reçoit SEULEMENT ses lignes', () async {
      final e = await b.tickets.envoyerEnCuisine(id, acteur: sami);
      expect((e.bons, e.plats, e.nonRoutes), (2, 4, 0));
      final parCible = {for (final j in await bons()) j.cible: j.apercu};
      expect(
        parCible['st-cuisine'],
        allOf(
          contains('CUISINE'),
          contains('2 x Pizza margherita'),
          contains('1 x Tiramisu'),
        ),
      );
      expect(parCible['st-cuisine'], isNot(contains('Café')));
      expect(
        parCible['st-bar'],
        allOf(contains('BAR'), contains('1 x Café'), contains('>> sans sucre')),
      );
      expect(parCible['st-bar'], isNot(contains('Pizza')));
      expect(parCible['st-cuisine'], contains('Table T1'));
      expect(parCible['st-cuisine'], contains('Serveur : Sami'));
    });

    test('les bons partent vers les bonnes imprimantes', () async {
      await b.tickets.envoyerEnCuisine(id);
      await b.impression.traiter();
      expect(b.imprimante('memoire:cuisine').envois, hasLength(1));
      expect(b.imprimante('memoire:bar').envois, hasLength(1));
      expect(b.imprimante('memoire:caisse').envois, isEmpty);
    });

    test('rien à renvoyer une deuxième fois', () async {
      await b.tickets.envoyerEnCuisine(id);
      await expectLater(
        b.tickets.envoyerEnCuisine(id),
        refus('Rien à envoyer en cuisine.'),
      );
      expect(await bons(), hasLength(2));
    });

    test(
      'un plat ajouté APRÈS l\'envoi ne réimprime que la différence',
      () async {
        await b.tickets.envoyerEnCuisine(id);
        await b.commandes.ajouterArticle(
          commandeId: id,
          produitId: 'p-pizza',
        ); // 2 → 3
        final e = await b.tickets.envoyerEnCuisine(id);
        expect((e.bons, e.plats), (1, 1));
        final dernier = (await bons()).last;
        expect(dernier.cible, 'st-cuisine');
        expect(dernier.apercu, contains('1 x Pizza margherita'));
        expect(dernier.apercu, isNot(contains('3 x')));
        expect(dernier.apercu, isNot(contains('Tiramisu')));
      },
    );

    test('une ligne annulée n\'est pas envoyée', () async {
      final pizza = (await b.commandes.lignes(id))
          .firstWhere((l) => l.nom == 'Pizza margherita');
      await b.commandes.annulerLigne(pizza.id, 'erreur de saisie');
      final e = await b.tickets.envoyerEnCuisine(id);
      expect(e.plats, 2);
      expect(
        (await bons()).map((j) => j.apercu).join(),
        isNot(contains('Pizza')),
      );
    });

    test('bons et lignes marquées dans la MÊME transaction : sans poste, rien ne bouge', () async {
      await b.db.delete(b.db.stations).go();
      await expectLater(
        b.tickets.envoyerEnCuisine(id),
        refus("Aucun poste d'impression n'est configuré."),
      );
      expect(
        (await b.commandes.lignes(id)).every((l) => l.quantiteEnvoyee == 0),
        isTrue,
      );
      expect(await bons(), isEmpty);
    });

    test(
      'un poste qui ne couvre pas tout : les autres lignes sont signalées',
      () async {
        await (b.db.delete(
          b.db.stations,
        )..where((s) => s.id.equals('st-cuisine'))).go();
        final e = await b.tickets.envoyerEnCuisine(id);
        expect((e.bons, e.plats, e.nonRoutes), (1, 1, 2));
        final lignes = await b.commandes.lignes(id);
        expect(lignes.firstWhere((l) => l.nom == 'Café').quantiteEnvoyee, 1);
        expect(
          lignes.firstWhere((l) => l.nom == 'Pizza margherita').quantiteEnvoyee,
          0,
        );
      },
    );

    test('un poste sans catégorie couvre tout le menu', () async {
      await b.db.delete(b.db.stations).go();
      await b.db
          .into(b.db.stations)
          .insert(
            StationsCompanion.insert(
              id: 'st-tout',
              nom: 'Passe',
              imprimante: const Value('memoire:passe'),
            ),
          );
      final e = await b.tickets.envoyerEnCuisine(id);
      expect((e.bons, e.plats), (1, 4));
    });

    test('un poste « écran » reçoit ses plats sans rien imprimer', () async {
      await b.db.delete(b.db.stations).go();
      await b.db
          .into(b.db.stations)
          .insert(
            StationsCompanion.insert(
              id: 'st-ecran',
              nom: 'Écran',
              genre: const Value('display'),
              imprimante: const Value('memoire:x'),
            ),
          );
      final e = await b.tickets.envoyerEnCuisine(id);
      expect(e.bons, 1);
      expect(await b.db.select(b.db.printJobs).get(), isEmpty);
    });

    test('un poste sans imprimante ne reçoit rien : refus', () async {
      await b.db.delete(b.db.stations).go();
      await b.db
          .into(b.db.stations)
          .insert(StationsCompanion.insert(id: 'st-vide', nom: 'Vide'));
      await expectLater(
        b.tickets.envoyerEnCuisine(id),
        refus("Aucun poste d'impression n'est configuré."),
      );
    });

    test('le geste est journalisé', () async {
      await b.tickets.envoyerEnCuisine(id, acteur: sami);
      final op = (await b.db.select(b.db.caisseOperations).get())
          .where((o) => o.type == 'envoi_cuisine')
          .single;
      expect((op.nomAffiche, op.motif), ('Sami', '4 plat(s) · 2 bon(s)'));
    });

    test('suivreAEnvoyer compte les plats restants', () async {
      expect(await b.tickets.suivreAEnvoyer(id).first, 4);
      await b.tickets.envoyerEnCuisine(id);
      expect(await b.tickets.suivreAEnvoyer(id).first, 0);
    });
  });

  group('addition proforma et rapports', () {
    late Banc b;
    setUp(() async => b = await Banc.creer());
    tearDown(() => b.fermer());

    test(
      'addition : ticket NON FISCAL, lignes, remise, total, TVA, déjà réglé',
      () async {
        final id = await b.commandes.ouvrirVente(tableId: 'table-1');
        await b.commandes.ajouterArticle(
          commandeId: id,
          produitId: 'p-pizza',
        ); // 14000 à 19 %
        await b.commandes.ajouterArticle(
          commandeId: id,
          produitId: 'p-cafe',
        ); // 2500 à 7 %
        await b.commandes.remiseCommande(id, montant: 500);
        await b.commandes.avancer(id, StatutCommande.served);
        await b.encaissement.encaisser(
          commandeId: id,
          moyen: MoyenPaiement.card,
          montant: 6000,
        );
        final t = await b.tickets.imprimerAddition(id);
        expect(t, contains('TICKET NON FISCAL'));
        expect(t, contains("n'est pas une facture"));
        expect(t, contains('Restaurant démo'));
        expect(t, contains('Table T1'));
        expect(t, contains('1 x Pizza margherita'));
        expect(t, contains('14.000'));
        expect(t, contains('Remise'));
        expect(t, contains('-0.500'));
        expect(t, contains('16.000 DT'), reason: 'total après remise');
        expect(t, contains('Déjà réglé'));
        expect(t, contains('Reste à payer'));
        expect(t, contains('10.000'));
        expect(t, contains('TVA'));
        expect(t, contains('15/11/2026'), reason: 'date à l\'heure de Tunis');
        expect(t, contains('11:00'));
      },
    );

    test(
      'l\'addition est une ligne de la file « caisse » et laisse une trace',
      () async {
        final id = await b.commandes.ouvrirVente(tableId: 'table-1');
        await b.commandes.ajouterArticle(commandeId: id, produitId: 'p-cafe');
        await b.tickets.imprimerAddition(id);
        await b.impression.traiter();
        expect(b.imprimante('memoire:caisse').envois, hasLength(1));
        expect(
          (await b.db.select(b.db.caisseOperations).get()).map((o) => o.type),
          contains('addition'),
        );
      },
    );

    test('rapport X puis Z : titres, écart, mention non fiscale', () async {
      final gerant = (await b.personnel.identifierParPin('1234'))!;
      final s = await b.session.ouvrir(fondInitial: 50000, acteur: gerant);
      final x = await b.tickets.imprimerRapport(s.id, acteur: gerant);
      expect(x, contains('RAPPORT X'));
      expect(x, contains('non clôturé'));
      expect(x, isNot(contains('ÉCART')));
      expect(x, contains('50.000'));

      await b.session.cloturer(
        sessionId: s.id,
        especesComptees: 49000,
        acteur: gerant,
      );
      final z = await b.tickets.imprimerRapport(s.id, acteur: gerant);
      expect(z, contains('RAPPORT Z N°1'));
      expect(z, contains('ÉCART'));
      expect(z, contains('-1.000'));
      expect(z, contains('non fiscal'));
      expect(z, contains('Édité par : Gérant'));
    });

    test('ticket de test', () async {
      await b.tickets.imprimerTest('caisse');
      await b.impression.traiter();
      final o = b.imprimante('memoire:caisse').envois.single;
      expect(
        contient(o, EscPos.encoderTexte("TEST D'IMPRESSION".substring(0, 4))),
        isTrue,
      );
    });
  });
}
