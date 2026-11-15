import 'package:flutter_test/flutter_test.dart';
import 'package:guesto_caisse/data/base.dart';
import 'package:guesto_caisse/data/depot_base.dart';
import 'package:guesto_caisse/data/encaissement_depot.dart';
import 'package:guesto_caisse/data/personnel_depot.dart';
import 'package:guesto_core/guesto_core.dart';

import 'support.dart';

Matcher refus(String message) => throwsA(
  isA<RegleCaisseException>().having((e) => e.message, 'message', message),
);

void main() {
  late Banc b;
  late Acteur sami; // serveur
  late Acteur ines; // caissier
  late Acteur gerant; // owner

  setUp(() async {
    b = await Banc.creer();
    sami = (await b.personnel.identifierParPin('1111'))!;
    ines = (await b.personnel.identifierParPin('2222'))!;
    gerant = (await b.personnel.identifierParPin('1234'))!;
  });
  tearDown(() => b.fermer());

  Future<String> note(
    String table,
    Map<String, int> produits, {
    Acteur? par,
  }) async {
    final id = await b.commandes.ouvrirVente(
      tableId: table,
      acteur: par ?? sami,
    );
    for (final e in produits.entries) {
      await b.commandes.ajouterArticle(
        commandeId: id,
        produitId: e.key,
        quantite: e.value,
        acteur: par ?? sami,
      );
    }
    return id;
  }

  Future<LigneCommandeLocale> ligne(String id, String nom) async =>
      (await b.commandes.lignes(id)).firstWhere((l) => l.nom == nom);

  group('droits par rôle', () {
    test('un serveur prend la commande mais n\'encaisse pas', () async {
      final id = await note('table-1', {'p-cafe': 1});
      await b.commandes.avancer(id, StatutCommande.served);
      await expectLater(
        b.encaissement.encaisser(
          commandeId: id,
          moyen: MoyenPaiement.cash,
          acteur: sami,
        ),
        throwsA(
          isA<DroitInsuffisant>().having(
            (e) => e.message,
            'message',
            'Droit insuffisant : encaisser. Un responsable doit valider avec son code.',
          ),
        ),
      );
      expect(await b.compter('payments'), 0);
    });

    test('l\'autorisation d\'un responsable couvre CET acte, et se retrouve au journal', () async {
      final id = await note('table-1', {'p-pizza': 1});
      final l = await ligne(id, 'Pizza margherita');
      await expectLater(
        b.commandes.offrirLigne(l.id, acteur: ines),
        throwsA(isA<DroitInsuffisant>()),
      );
      await b.commandes.offrirLigne(l.id, acteur: ines, autorisePar: gerant);
      expect((await b.commandes.lire(id)).total, 0);
      final op = (await b.db.select(b.db.caisseOperations).get()).lastWhere(
        (o) => o.type == 'offert',
      );
      expect(op.nomAffiche, 'Inès');
      expect(op.motif, 'plat offert · autorisé par Gérant');
    });

    test(
      'un caissier ne s\'autorise pas lui-même, ni par un autre caissier',
      () async {
        final id = await note('table-1', {'p-pizza': 1});
        final l = await ligne(id, 'Pizza margherita');
        await expectLater(
          b.commandes.offrirLigne(l.id, acteur: ines, autorisePar: ines),
          throwsA(isA<DroitInsuffisant>()),
        );
      },
    );

    test(
      'remises : un caissier jusqu\'à 10 %, au-delà un responsable valide',
      () async {
        final id = await note('table-1', {'p-pizza': 1}); // 14000
        final l = await ligne(id, 'Pizza margherita');
        expect(
          await b.commandes.remiseLigne(
            l.id,
            pourcentCentiemes: 1000,
            acteur: ines,
          ),
          1400,
        );
        await expectLater(
          b.commandes.remiseLigne(l.id, pourcentCentiemes: 1001, acteur: ines),
          throwsA(isA<DroitInsuffisant>()),
        );
        expect(
          await b.commandes.remiseLigne(
            l.id,
            pourcentCentiemes: 2500,
            acteur: ines,
            autorisePar: gerant,
          ),
          3500,
        );
        // En valeur : 1500 sur 14000 = 10,71 % > 10 %.
        await expectLater(
          b.commandes.remiseLigne(l.id, montant: 1500, acteur: ines),
          throwsA(isA<DroitInsuffisant>()),
        );
        expect(
          await b.commandes.remiseLigne(l.id, montant: 1400, acteur: ines),
          1400,
        );
      },
    );

    test(
      'un serveur ne remise jamais seul ; le responsable de salle, sans limite',
      () async {
        final id = await note('table-1', {'p-pizza': 1});
        await expectLater(
          b.commandes.remiseCommande(id, pourcentCentiemes: 100, acteur: sami),
          throwsA(isA<DroitInsuffisant>()),
        );
        await b.commandes.remiseCommande(
          id,
          pourcentCentiemes: 9000,
          acteur: gerant,
        );
      },
    );

    test('le compte du restaurant (sans PIN) garde tous les droits', () async {
      final id = await note('table-1', {'p-cafe': 1}, par: null);
      await b.commandes.avancer(id, StatutCommande.served);
      await b.encaissement.encaisser(commandeId: id, moyen: MoyenPaiement.cash);
      expect((await b.commandes.lire(id)).statut, 'paid');
    });

    test('mouvement d\'espèces : caissier oui, serveur non', () async {
      await b.session.ouvrir(fondInitial: 0);
      await expectLater(
        b.session.ajouterMouvement(
          sens: 'sortie',
          montant: 100,
          motif: 'x',
          acteur: sami,
        ),
        throwsA(isA<DroitInsuffisant>()),
      );
      await b.session.ajouterMouvement(
        sens: 'sortie',
        montant: 100,
        motif: 'x',
        acteur: ines,
      );
    });

    test('tiroir sans vente et PIN du personnel : réservés', () async {
      await expectLater(
        b.impression.ouvrirTiroir(acteur: ines),
        throwsA(isA<DroitInsuffisant>()),
      );
      await expectLater(
        b.personnel.definirPin(
          'srv-sami',
          '4821',
          acteur: gerant.roleCaisse == RoleCaisse.owner ? ines : null,
        ),
        throwsA(isA<DroitInsuffisant>()),
      );
      await b.personnel.definirPin('srv-sami', '4821', acteur: gerant);
    });
  });

  group('PIN : verrouillage persistant', () {
    test('le verrou survit à un redémarrage', () async {
      for (var i = 0; i < 5; i++) {
        await b.personnel.identifierParPin('0000');
      }
      final apres = PersonnelDepot(b.db, horloge: () => b.maintenant);
      await expectLater(
        apres.identifierParPin('1111'),
        throwsA(
          isA<RegleCaisseException>().having(
            (e) => e.message,
            'message',
            startsWith("Trop d'essais"),
          ),
        ),
      );
      b.avancerDe(const Duration(seconds: 61));
      expect((await apres.identifierParPin('1111'))?.nom, 'Sami');
    });
  });

  group('remise et quantité', () {
    test('DÉCISION n° 5 : la remise suit la quantité', () async {
      final id = await note('table-1', {'p-pizza': 3}); // 42000
      final l = await ligne(id, 'Pizza margherita');
      await b.commandes.remiseLigne(l.id, montant: 2500, acteur: gerant);
      await b.commandes.changerQuantite(l.id, 2, acteur: sami);
      final apres = await ligne(id, 'Pizza margherita');
      expect(apres.remise, 1667);
      expect((await b.commandes.lire(id)).total, 28000 - 1667);
    });
  });

  group('variantes et suppléments', () {
    test('type au choix : dans la note, sans effet sur le prix', () async {
      final id = await b.commandes.ouvrirVente(tableId: 'table-1');
      await b.commandes.ajouterArticle(
        commandeId: id,
        produitId: 'p-glace',
        variante: 'Fraise',
      );
      final l = (await b.commandes.lignes(id)).single;
      expect((l.note, l.prixUnitaire), ('Fraise', 6000));
    });

    test(
      'suppléments : prix relu dans la carte, note au format de l\'app client',
      () async {
        final id = await b.commandes.ouvrirVente(tableId: 'table-1');
        await b.commandes.ajouterArticle(
          commandeId: id,
          produitId: 'p-pizza',
          supplements: {'Fromage': 1, 'Thon': 2, 'Olives': 1},
          note: 'bien cuite',
        );
        final l = (await b.commandes.lignes(id)).single;
        // 14000 + 2000 + 2 × 3500 + 0 = 23000
        expect(l.prixUnitaire, 23000);
        expect(l.note, '+ Fromage, + 2 × Thon, + Olives, bien cuite');
      },
    );

    test(
      'deux compositions différentes ne fusionnent pas ; la même fusionne',
      () async {
        final id = await b.commandes.ouvrirVente(tableId: 'table-1');
        await b.commandes.ajouterArticle(
          commandeId: id,
          produitId: 'p-pizza',
          supplements: {'Fromage': 1},
        );
        await b.commandes.ajouterArticle(
          commandeId: id,
          produitId: 'p-pizza',
          supplements: {'Fromage': 1},
        );
        await b.commandes.ajouterArticle(
          commandeId: id,
          produitId: 'p-pizza',
          supplements: {'Thon': 1},
        );
        final l = await b.commandes.lignes(id);
        expect(l.map((x) => x.quantite), [2, 1]);
      },
    );

    test('un choix ou un supplément inconnu est refusé', () async {
      final id = await b.commandes.ouvrirVente(tableId: 'table-1');
      await expectLater(
        b.commandes.ajouterArticle(
          commandeId: id,
          produitId: 'p-glace',
          variante: 'Pistache',
        ),
        refus('Choix inconnu pour « Glace 2 boules » : Pistache'),
      );
      await expectLater(
        b.commandes.ajouterArticle(
          commandeId: id,
          produitId: 'p-pizza',
          supplements: {'Caviar': 1},
        ),
        refus('Supplément inconnu pour « Pizza margherita » : Caviar'),
      );
      expect(await b.compter('order_items'), 0);
    });

    test('le plafond de 9 par supplément est celui de l\'app client', () async {
      final id = await b.commandes.ouvrirVente(tableId: 'table-1');
      await b.commandes.ajouterArticle(
        commandeId: id,
        produitId: 'p-pizza',
        supplements: {'Fromage': 50},
      );
      final l = (await b.commandes.lignes(id)).single;
      expect(l.prixUnitaire, 14000 + 9 * 2000);
    });
  });

  group('transferts et regroupements', () {
    test('SCN-TRF-01/02 : déplacer vers une table libre, refuser une table inconnue', () async {
      final id = await note('table-1', {'p-cafe': 1});
      await b.commandes.transferer(id, 'table-5', acteur: sami);
      expect((await b.commandes.lire(id)).tableId, 'table-5');
      final op = (await b.db.select(b.db.caisseOperations).get()).lastWhere(
        (o) => o.type == 'transfert',
      );
      expect(op.motif, 'déplacée de T1 vers T5');
      await expectLater(
        b.commandes.transferer(id, 'nulle-part'),
        refus('Table de destination introuvable dans cet établissement.'),
      );
    });

    test('une note payée ne se déplace plus', () async {
      final id = await note('table-1', {'p-cafe': 1});
      await b.commandes.avancer(id, StatutCommande.served);
      await b.encaissement.encaisser(commandeId: id, moyen: MoyenPaiement.cash);
      await expectLater(
        b.commandes.transferer(id, 'table-2'),
        refus('Cette commande est close : elle ne se déplace plus.'),
      );
    });

    test('SCN-TRF-03 : regrouper reprend lignes, remise et frais ; la source est ANNULÉE, pas supprimée', () async {
      final cible = await note('table-1', {'p-pizza': 1}); // 14000
      final source = await note('table-2', {'p-cafe': 2}); // 5000
      await b.commandes.remiseCommande(source, montant: 500, acteur: gerant);
      await b.commandes.definirCanal(
        source,
        'livraison',
        adresse: 'Rue X',
        frais: 3000,
      );
      final n = await b.commandes.regrouper(cible, [source], acteur: ines);
      expect(n, 1);
      final c = await b.commandes.lire(cible);
      expect(c.total, 14000 + 5000 - 500 + 3000);
      expect((c.remiseMontant, c.fraisLivraison), (500, 3000));
      expect(await b.commandes.lignes(cible), hasLength(2));
      final s = await b.commandes.lire(source);
      expect((s.statut, s.total), ('cancelled', 0));
      expect(await b.compter('orders'), 2, reason: 'rien n\'est supprimé');
    });

    test(
      'SCN-TRF-04/05/06 : source déjà réglée, soi-même, source close',
      () async {
        final cible = await note('table-1', {'p-cafe': 1});
        final source = await note('table-2', {'p-cafe': 1});
        await b.commandes.avancer(source, StatutCommande.served);
        await b.encaissement.encaisser(
          commandeId: source,
          moyen: MoyenPaiement.cash,
          montant: 1000,
        );
        await expectLater(
          b.commandes.regrouper(cible, [source]),
          refus(
            'Une des commandes porte déjà un règlement : encaissez-la séparément plutôt que de la regrouper.',
          ),
        );
        expect(await b.commandes.regrouper(cible, [cible]), 0);
        await b.encaissement.encaisser(
          commandeId: source,
          moyen: MoyenPaiement.cash,
        );
        await expectLater(
          b.commandes.regrouper(cible, [source]),
          refus('Une des commandes à regrouper est introuvable ou déjà close.'),
        );
      },
    );

    test(
      'tout ou rien : une source invalide annule aussi les fusions déjà faites',
      () async {
        final cible = await note('table-1', {'p-cafe': 1});
        final bonne = await note('table-2', {'p-cafe': 1});
        await expectLater(
          b.commandes.regrouper(cible, [bonne, 'fantome']),
          throwsA(isA<RegleCaisseException>()),
        );
        expect(await b.commandes.lignes(cible), hasLength(1));
        expect((await b.commandes.lire(bonne)).statut, 'confirmed');
      },
    );
  });

  group('partage de note', () {
    test('par convive : la somme des parts vaut EXACTEMENT le total, remise et frais compris', () async {
      final id = await note('table-1', {
        'p-pizza': 1,
        'p-pates': 1,
        'p-cafe': 1,
      });
      final ls = await b.commandes.lignes(id);
      await b.commandes.assignerConvive(ls[0].id, 'Ali', acteur: ines);
      await b.commandes.assignerConvive(ls[1].id, 'Sami', acteur: ines);
      await b.commandes.assignerConvive(ls[2].id, 'Ali', acteur: ines);
      await b.commandes.remiseCommande(
        id,
        pourcentCentiemes: 1000,
        acteur: ines,
      ); // 10 %
      final parts = await b.encaissement.partsParConvive(id);
      expect(parts.map((p) => p.convive), ['Ali', 'Sami']);
      final total = (await b.commandes.lire(id)).total;
      expect(parts.fold<int>(0, (s, p) => s + p.du), total);
    });

    test(
      'chacun règle sa part ; la note se solde quand tout le monde a payé',
      () async {
        final id = await note('table-1', {
          'p-pizza': 1,
          'p-pates': 1,
        }); // 14000 + 16000
        final ls = await b.commandes.lignes(id);
        await b.commandes.assignerConvive(ls[0].id, 'Ali');
        await b.commandes.assignerConvive(ls[1].id, 'Sami');
        await b.commandes.avancer(id, StatutCommande.served);

        var parts = await b.encaissement.partsParConvive(id);
        final ali = parts.firstWhere((p) => p.convive == 'Ali');
        await b.encaissement.encaisserPart(
          commandeId: id,
          convive: 'Ali',
          montant: ali.restant,
          moyen: MoyenPaiement.cash,
          acteur: ines,
        );
        parts = await b.encaissement.partsParConvive(id);
        expect(parts.firstWhere((p) => p.convive == 'Ali').restant, 0);
        expect(parts.firstWhere((p) => p.convive == 'Sami').restant, 16000);
        expect((await b.commandes.lire(id)).statutPaiement, 'partial');

        await b.encaissement.encaisserPart(
          commandeId: id,
          convive: 'Sami',
          montant: 16000,
          moyen: MoyenPaiement.card,
          acteur: ines,
        );
        expect((await b.commandes.lire(id)).statut, 'paid');
      },
    );

    test(
      'un convive ne peut pas régler plus que le restant de la note',
      () async {
        final id = await note('table-1', {'p-cafe': 1});
        await b.commandes.avancer(id, StatutCommande.served);
        await expectLater(
          b.encaissement.encaisserPart(
            commandeId: id,
            convive: 'Ali',
            montant: 99999,
            moyen: MoyenPaiement.cash,
            acteur: ines,
          ),
          throwsA(isA<RegleCaisseException>()),
        );
      },
    );

    test('parts égales : le millime en trop va aux premières parts, la somme est exacte', () async {
      final id = await note('table-1', {'p-pizza': 1, 'p-cafe': 1}); // 16500
      await b.commandes.avancer(id, StatutCommande.served);
      var parts = await b.encaissement.partsEgalesDe(id, 3);
      expect(parts.map((p) => p.du), [5500, 5500, 5500]);
      expect(parts.map((p) => p.libelle), ['Part 1/3', 'Part 2/3', 'Part 3/3']);

      final id2 = await note('table-2', {
        'p-cafe': 1,
        'p-eau': 1,
      }); // 4000 en 3 → 1334, 1333, 1333
      parts = await b.encaissement.partsEgalesDe(id2, 3);
      expect(parts.map((p) => p.du), [1334, 1333, 1333]);
      await b.commandes.avancer(id2, StatutCommande.served);
      for (final p in parts) {
        await b.encaissement.encaisserPart(
          commandeId: id2,
          convive: p.libelle,
          montant: p.du,
          moyen: MoyenPaiement.cash,
          acteur: ines,
        );
      }
      expect((await b.commandes.lire(id2)).statut, 'paid');
      parts = await b.encaissement.partsEgalesDe(id2, 3);
      expect(parts.every((p) => p.restant == 0), isTrue);
    });
  });

  group('remboursement d\'une note payée', () {
    late String id;
    setUp(() async {
      await b.session.ouvrir(fondInitial: 50000, acteur: gerant);
      id = await note('table-1', {'p-pizza': 1, 'p-cafe': 1}); // 16500
      await b.commandes.avancer(id, StatutCommande.served);
      await b.encaissement.encaisser(
        commandeId: id,
        moyen: MoyenPaiement.cash,
        acteur: ines,
      );
    });

    test(
      'réservé aux responsables, motif obligatoire, note payée seulement',
      () async {
        await expectLater(
          b.encaissement.rembourser(
            commandeId: id,
            montant: 1000,
            moyen: MoyenPaiement.cash,
            motif: 'x',
            acteur: ines,
          ),
          throwsA(isA<DroitInsuffisant>()),
        );
        await expectLater(
          b.encaissement.rembourser(
            commandeId: id,
            montant: 1000,
            moyen: MoyenPaiement.cash,
            motif: '  ',
            acteur: gerant,
          ),
          refus('Le motif est obligatoire pour un remboursement.'),
        );
        await expectLater(
          b.encaissement.rembourser(
            commandeId: id,
            montant: 0,
            moyen: MoyenPaiement.cash,
            motif: 'x',
            acteur: gerant,
          ),
          refus('Le montant doit être supérieur à zéro.'),
        );
        final ouverte = await note('table-2', {'p-cafe': 1});
        await expectLater(
          b.encaissement.rembourser(
            commandeId: ouverte,
            montant: 100,
            moyen: MoyenPaiement.cash,
            motif: 'x',
            acteur: gerant,
          ),
          refus("Cette note n'est pas payée : annulez plutôt le règlement."),
        );
      },
    );

    test('un responsable rembourse sur autorisation ; le plafond est ce qui a été payé', () async {
      await b.encaissement.rembourser(
        commandeId: id,
        montant: 2500,
        moyen: MoyenPaiement.cash,
        motif: 'café renversé',
        acteur: ines,
        autorisePar: gerant,
      );
      expect(await b.encaissement.remboursable(id), 14000);
      await expectLater(
        b.encaissement.rembourser(
          commandeId: id,
          montant: 14001,
          moyen: MoyenPaiement.cash,
          motif: 'x',
          acteur: gerant,
        ),
        refus(
          'Le remboursement dépasse ce qui a été payé (14.000 DT remboursables).',
        ),
      );
      final op = (await b.db.select(b.db.caisseOperations).get()).lastWhere(
        (o) => o.type == 'remboursement',
      );
      expect(
        (op.nomAffiche, op.montant, op.motif),
        ('Inès', 2500, 'cash · café renversé · autorisé par Gérant'),
      );
    });

    test('espèces : il faut une session ouverte', () async {
      final s = (await b.session.sessionOuverte())!;
      await b.session.cloturer(
        sessionId: s.id,
        especesComptees: 66500,
        acteur: gerant,
      );
      await expectLater(
        b.encaissement.rembourser(
          commandeId: id,
          montant: 1000,
          moyen: MoyenPaiement.cash,
          motif: 'x',
          acteur: gerant,
        ),
        refus('Ouvrez la caisse pour rembourser en espèces.'),
      );
      await b.encaissement.rembourser(
        commandeId: id,
        montant: 1000,
        moyen: MoyenPaiement.card,
        motif: 'x',
        acteur: gerant,
      );
    });

    test(
      'le Z : espèces attendues, chiffre d\'affaires et TVA diminuent',
      () async {
        final s = (await b.session.sessionOuverte())!;
        await b.encaissement.rembourser(
          commandeId: id,
          montant: 5000,
          moyen: MoyenPaiement.cash,
          motif: 'geste',
          acteur: gerant,
        );
        final x = await b.session.rapport(s.id);
        expect(x.caisse.remboursementsEspeces, 5000);
        expect(x.totalVentes, 16500 - 5000);
        // 50000 + 16500 − 5000
        expect(x.caisse.especesAttendues, 61500);
        final ttc = x.tva.fold<int>(0, (a, v) => a + v.ttc);
        expect(ttc, 16500 - 5000, reason: 'la TVA remboursée suit le montant');
        final z = await b.session.cloturer(
          sessionId: s.id,
          especesComptees: 61500,
          acteur: gerant,
        );
        expect(z.caisse.ecart, 0);
        expect(
          (await b.session.rapport(s.id)).caisse.remboursementsEspeces,
          5000,
        );
      },
    );

    test('remboursement par carte : ne touche pas au tiroir', () async {
      final s = (await b.session.sessionOuverte())!;
      await b.encaissement.rembourser(
        commandeId: id,
        montant: 5000,
        moyen: MoyenPaiement.card,
        motif: 'geste',
        acteur: gerant,
      );
      final x = await b.session.rapport(s.id);
      expect(
        (x.caisse.remboursementsEspeces, x.caisse.remboursementsAutres),
        (0, 5000),
      );
      expect(x.caisse.especesAttendues, 66500);
      expect(x.totalVentes, 11500);
    });
  });

  group('bon d\'annulation', () {
    late String id;
    setUp(() async {
      id = await note('table-1', {'p-pizza': 2, 'p-cafe': 1});
      await b.tickets.envoyerEnCuisine(id, acteur: sami);
      await b.impression.traiter();
      b.imprimante('memoire:cuisine').envois.clear();
      b.imprimante('memoire:bar').envois.clear();
    });

    Future<List<TravailImpression>> annulations() async =>
        (await b.db.select(b.db.printJobs).get())
            .where((j) => j.titre.startsWith('ANNULATION'))
            .toList();

    test('annuler un plat déjà envoyé : droit de responsable + bon au poste concerné', () async {
      final l = await ligne(id, 'Pizza margherita');
      await expectLater(
        b.commandes.annulerLigne(l.id, 'client parti', acteur: sami),
        throwsA(isA<DroitInsuffisant>()),
      );
      expect(await annulations(), isEmpty);

      await b.commandes.annulerLigne(
        l.id,
        'client parti',
        acteur: sami,
        autorisePar: gerant,
      );
      final a = await annulations();
      expect(a, hasLength(1));
      expect(a.single.cible, 'st-cuisine');
      expect(
        a.single.apercu,
        allOf(
          contains('*** ANNULATION ***'),
          contains('ANNULER 2 x Pizza'),
          contains('Motif : client parti'),
        ),
      );
      await b.impression.traiter();
      expect(b.imprimante('memoire:cuisine').envois, hasLength(1));
      expect(
        b.imprimante('memoire:bar').envois,
        isEmpty,
        reason: 'le bar n\'est pas concerné',
      );
    });

    test(
      'un plat PAS encore envoyé s\'annule sans bon ni autorisation',
      () async {
        await b.commandes.ajouterArticle(
          commandeId: id,
          produitId: 'p-tiramisu',
        );
        final l = await ligne(id, 'Tiramisu');
        await b.commandes.annulerLigne(l.id, 'erreur', acteur: sami);
        expect(await annulations(), isEmpty);
      },
    );

    test(
      'réduire sous ce qui est parti : bon pour la différence seulement',
      () async {
        final l = await ligne(id, 'Pizza margherita');
        await b.commandes.changerQuantite(
          l.id,
          1,
          acteur: sami,
          autorisePar: gerant,
        );
        final a = await annulations();
        expect(a.single.apercu, contains('ANNULER 1 x Pizza'));
        expect((await ligne(id, 'Pizza margherita')).quantiteEnvoyee, 1);
      },
    );

    test('réduire sans autorisation une quantité déjà envoyée : refusé, rien ne change', () async {
      final l = await ligne(id, 'Pizza margherita');
      await expectLater(
        b.commandes.changerQuantite(l.id, 1, acteur: sami),
        throwsA(isA<DroitInsuffisant>()),
      );
      expect((await ligne(id, 'Pizza margherita')).quantite, 2);
    });

    test(
      'augmenter reste libre ; la différence repart au prochain envoi',
      () async {
        final l = await ligne(id, 'Pizza margherita');
        await b.commandes.changerQuantite(l.id, 3, acteur: sami);
        final e = await b.tickets.envoyerEnCuisine(id, acteur: sami);
        expect(e.plats, 1);
      },
    );
  });

  group('numéros de ticket', () {
    test('une commande de la caisse porte le préfixe C-, une commande du cloud non', () async {
      final id = await note('table-1', {'p-cafe': 1});
      final c = await b.commandes.lire(id);
      expect(numeroAffiche(c), 'C-1');
      final t = await b.tickets.imprimerAddition(id);
      expect(t, contains('N° C-1'));
    });

    test(
      'duplicata d\'addition : droit de caissier, mention DUPLICATA',
      () async {
        final id = await note('table-1', {'p-cafe': 1});
        await expectLater(
          b.tickets.imprimerAddition(id, acteur: sami, duplicata: true),
          throwsA(isA<DroitInsuffisant>()),
        );
        final t = await b.tickets.imprimerAddition(
          id,
          acteur: ines,
          duplicata: true,
        );
        expect(t, contains('*** DUPLICATA ***'));
      },
    );
  });
}
