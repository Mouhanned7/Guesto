import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:guesto_caisse/data/catalogue.dart';
import 'package:guesto_caisse/data/depot_base.dart';
import 'package:guesto_caisse/data/encaissement_depot.dart';
import 'package:guesto_caisse/data/sauvegarde_depot.dart';
import 'package:guesto_caisse/impression/transport_windows.dart';
import 'package:guesto_caisse/impression/transports.dart';
import 'package:guesto_core/guesto_core.dart';

import 'support.dart';

Matcher refus(String message) => throwsA(
  isA<RegleCaisseException>().having((e) => e.message, 'message', message),
);

void main() {
  late Banc b;
  late Acteur gerant;
  late Acteur ines;
  late Acteur sami;

  setUp(() async {
    b = await Banc.creer();
    gerant = (await b.personnel.identifierParPin('1234'))!;
    ines = (await b.personnel.identifierParPin('2222'))!;
    sami = (await b.personnel.identifierParPin('1111'))!;
  });
  tearDown(() => b.fermer());

  group('administration : carte', () {
    test('créer une catégorie et un produit avec ses options', () async {
      final cat = await b.admin.creerCategorie('Crêpes', acteur: gerant);
      final id = await b.admin.creerProduit(
        nom: 'Crêpe sucrée',
        prix: 6500,
        categorieId: cat,
        tauxTvaCentiemes: 1300,
        variantes: ['Nutella', 'Confiture'],
        supplements: {'Amandes': 1500, 'Chantilly': 0},
        acteur: gerant,
      );
      final p = b.catalogue.produit(id)!;
      expect(
        (p.nom, p.prix, p.tauxTva, p.categorieId),
        ('Crêpe sucrée', 6500, 1300, cat),
      );
      expect(variantesDe(p), ['Nutella', 'Confiture']);
      expect(supplementsDe(p).map((s) => (s.nom, s.prix)), [
        ('Amandes', 1500),
        ('Chantilly', 0),
      ]);
      // Et on peut la vendre, options comprises.
      final v = await b.commandes.ouvrirVente(tableId: 'table-1');
      await b.commandes.ajouterArticle(
        commandeId: v,
        produitId: id,
        variante: 'Nutella',
        supplements: {'Amandes': 1},
      );
      final l = (await b.commandes.lignes(v)).single;
      expect(
        (l.prixUnitaire, l.note, l.tauxTva),
        (8000, 'Nutella, + Amandes', 1300),
      );
    });

    test('droits, validations', () async {
      await expectLater(
        b.admin.creerCategorie('X', acteur: ines),
        throwsA(isA<DroitInsuffisant>()),
      );
      await expectLater(
        b.admin.creerCategorie('  ', acteur: gerant),
        refus('Le nom de la catégorie est obligatoire.'),
      );
      await expectLater(
        b.admin.creerProduit(nom: 'X', prix: -1, acteur: gerant),
        refus('Un prix ne peut pas être négatif.'),
      );
      await expectLater(
        b.admin.creerProduit(
          nom: 'X',
          prix: 1,
          tauxTvaCentiemes: 10001,
          acteur: gerant,
        ),
        refus('Le taux de TVA doit être compris entre 0 et 100.'),
      );
    });

    test('modifier un produit : prix, offre, retirer l\'offre', () async {
      await b.admin.modifierProduit(
        'p-cafe',
        prix: 2800,
        prixPromo: 2500,
        acteur: gerant,
      );
      expect(
        (
          b.catalogue.produit('p-cafe')!.prix,
          b.catalogue.produit('p-cafe')!.prixPromo,
        ),
        (2800, 2500),
      );
      await b.admin.modifierProduit('p-cafe', prixPromo: null, acteur: gerant);
      expect(b.catalogue.produit('p-cafe')!.prixPromo, isNull);
    });

    test('rupture à la main : un caissier peut, un serveur non ; le plat disparaît de la vente', () async {
      await expectLater(
        b.admin.marquerRupture('p-pizza', true, acteur: sami),
        throwsA(isA<DroitInsuffisant>()),
      );
      await b.admin.marquerRupture('p-pizza', true, acteur: ines);
      expect(
        b.catalogue.produitsDe(null).any((p) => p.id == 'p-pizza'),
        isFalse,
      );
      await b.admin.marquerRupture('p-pizza', false, acteur: ines);
      expect(
        b.catalogue.produitsDe(null).any((p) => p.id == 'p-pizza'),
        isTrue,
      );
    });

    test('caisse LIÉE au cloud : la carte, les tables et le personnel sont refusés, la rupture reste permise', () async {
      await b.reglages.ecrireSansEnvoi('cloud_restaurant', 'r-1');
      const m = 'Cette caisse est liée au cloud : ';
      await expectLater(
        b.admin.creerCategorie('X', acteur: gerant),
        refus('${m}la carte se modifie dans le back-office.'),
      );
      await expectLater(
        b.admin.creerTable('Z1', acteur: gerant),
        refus('${m}le plan de salle se modifie dans le back-office.'),
      );
      await expectLater(
        b.admin.creerPersonnel(
          'Ali',
          RoleCaisse.serveur,
          '5555',
          acteur: gerant,
        ),
        refus('${m}le personnel se modifie dans le back-office.'),
      );
      await b.admin.marquerRupture('p-pizza', true, acteur: ines);
      final sortants = (await b.db.select(b.db.syncOutbox).get()).where(
        (o) => o.entite == 'products',
      );
      expect(sortants, isNotEmpty);
    });
  });

  group('administration : tables et personnel', () {
    test('tables : créer, doublon, désactiver (pas avec une note ouverte)', () async {
      final id = await b.admin.creerTable(
        'Terrasse 1',
        places: 6,
        acteur: gerant,
      );
      await expectLater(
        b.admin.creerTable('Terrasse 1', acteur: gerant),
        refus('Une table « Terrasse 1 » existe déjà.'),
      );
      final v = await b.commandes.ouvrirVente(tableId: id);
      await expectLater(
        b.admin.modifierTable(id, actif: false, acteur: gerant),
        refus(
          'Cette table a une note ouverte : soldez-la avant de la désactiver.',
        ),
      );
      await b.commandes.annulerLigne(
        await b.commandes.ajouterArticle(commandeId: v, produitId: 'p-cafe'),
        'test',
      );
      await b.commandes.avancer(v, StatutCommande.cancelled);
      await b.admin.modifierTable(id, actif: false, acteur: gerant);
      final t = await (b.db.select(
        b.db.salleTables,
      )..where((x) => x.id.equals(id))).getSingle();
      expect(t.actif, isFalse);
    });

    test('personnel : créer avec PIN unique, se connecter, interdire de retirer le dernier propriétaire', () async {
      final id = await b.admin.creerPersonnel(
        'Amel',
        RoleCaisse.manager,
        '5656',
        acteur: gerant,
      );
      final a = await b.personnel.identifierParPin('5656');
      expect((a?.nom, a?.role), ('Amel', 'manager'));
      await expectLater(
        b.admin.creerPersonnel(
          'Doublon',
          RoleCaisse.serveur,
          '5656',
          acteur: gerant,
        ),
        refus("Ce code est déjà utilisé par un autre membre de l'équipe."),
      );
      await expectLater(
        b.admin.creerPersonnel('X', RoleCaisse.serveur, '12', acteur: gerant),
        refus('Le code doit contenir exactement quatre chiffres.'),
      );
      await expectLater(
        b.admin.modifierPersonnel('srv-gerant', actif: false, acteur: gerant),
        refus('Il doit rester au moins un propriétaire actif.'),
      );
      await b.admin.modifierPersonnel(id, actif: false, acteur: gerant);
      expect(
        await b.personnel.identifierParPin('5656'),
        isNull,
        reason: 'désactivé : le PIN ne marche plus',
      );
      await expectLater(
        b.admin.creerPersonnel('X', RoleCaisse.serveur, '7777', acteur: ines),
        throwsA(isA<DroitInsuffisant>()),
      );
    });
  });

  group('administration : postes et réglages', () {
    test(
      'poste : créer, modifier l\'imprimante, désactiver ; le routage suit',
      () async {
        final id = await b.admin.creerStation(
          'Pâtisserie',
          categories: {'cat-desserts'},
          imprimante: 'memoire:patisserie',
          acteur: gerant,
        );
        final v = await b.commandes.ouvrirVente(tableId: 'table-1');
        await b.commandes.ajouterArticle(
          commandeId: v,
          produitId: 'p-tiramisu',
        );
        final e = await b.tickets.envoyerEnCuisine(v);
        expect(
          e.bons,
          2,
          reason: 'la cuisine (qui couvre aussi les desserts) ET la pâtisserie',
        );
        await b.admin.modifierStation(id, actif: false, acteur: gerant);
        await b.commandes.ajouterArticle(commandeId: v, produitId: 'p-glace');
        expect((await b.tickets.envoyerEnCuisine(v)).bons, 1);
        await expectLater(
          b.admin.creerStation('X', acteur: ines),
          throwsA(isA<DroitInsuffisant>()),
        );
      },
    );

    test('réglages : largeur de ticket, tiroir automatique, imprimante de la caisse', () async {
      await expectLater(
        b.admin.reglerLargeurTicket(40, acteur: gerant),
        refus('Largeur de ticket : 32 (58 mm), 42 ou 48 (80 mm) colonnes.'),
      );
      await b.admin.reglerLargeurTicket(32, acteur: gerant);
      expect(await b.reglages.largeur(), 32);
      await b.admin.reglerTiroirAutomatique(false, acteur: gerant);
      expect(await b.reglages.tiroirAutomatique(), isFalse);
      await b.admin.reglerImprimanteCaisse('win:XPRINTER', acteur: gerant);
      expect(await b.reglages.lire('imprimante_caisse'), 'win:XPRINTER');
      await expectLater(
        b.admin.reglerImprimanteCaisse('x', acteur: ines),
        throwsA(isA<DroitInsuffisant>()),
      );
    });
  });

  group('transport Windows (partage d\'imprimante)', () {
    test('copie binaire vers \\\\localhost\\NOM, puis nettoie le fichier temporaire', () async {
      List<String>? args;
      String? contenu;
      final t = TransportWindows(
        'XPRINTER',
        lanceur: (exe, a) async {
          expect(exe, 'cmd');
          args = a;
          contenu = File(a[3]).readAsBytesSync().join(',');
          return ProcessResult(0, 0, '', '');
        },
      );
      await t.envoyer(Uint8List.fromList([1, 2, 3]));
      expect(args!.sublist(0, 3), ['/c', 'copy', '/b']);
      expect(args![4], r'\\localhost\XPRINTER');
      expect(contenu, '1,2,3');
      expect(File(args![3]).existsSync(), isFalse);
    });

    test('un partage UNC complet est gardé tel quel ; un échec devient une erreur lisible', () async {
      expect(
        TransportWindows(r'\\CAISSE2\Tickets').destination,
        r'\\CAISSE2\Tickets',
      );
      final t = TransportWindows(
        'X',
        lanceur: (e, a) async => ProcessResult(0, 1, '', 'Accès refusé'),
      );
      await expectLater(
        t.envoyer(Uint8List.fromList([1])),
        throwsA(
          isA<ErreurImpression>().having(
            (e) => e.message,
            'message',
            contains('Accès refusé'),
          ),
        ),
      );
    });

    test('la configuration `win:` choisit ce transport', () {
      expect(transportDepuis('win:EPSON'), isA<TransportWindows>());
    });
  });

  group('sauvegarde', () {
    late Directory dossier;
    setUp(
      () async =>
          dossier = await Directory.systemTemp.createTemp('guesto-sauv'),
    );
    tearDown(() async {
      if (dossier.existsSync()) await dossier.delete(recursive: true);
    });

    test('copie cohérente, vérifiable, avec le contenu de la caisse', () async {
      final v = await b.commandes.ouvrirVente(tableId: 'table-1');
      await b.commandes.ajouterArticle(commandeId: v, produitId: 'p-cafe');
      final f = await b.sauvegarde.sauvegarder(dossier);
      expect(f.existsSync(), isTrue);
      expect(f.path, contains('guesto-caisse-20261115-100000.sqlite'));
      expect(await SauvegardeDepot.verifier(f), 1);
    });

    test('on ne garde que les N plus récentes', () async {
      final court = SauvegardeDepot(
        b.db,
        horloge: () => b.maintenant,
        garder: 2,
      );
      for (var i = 0; i < 4; i++) {
        await court.sauvegarder(dossier);
        b.avancerDe(const Duration(hours: 1));
      }
      final l = await court.lister(dossier);
      expect(l, hasLength(2));
      expect(
        l.first.path,
        contains('130000'),
        reason: 'la plus récente d\'abord',
      );
    });

    test('un fichier qui n\'est pas une sauvegarde est refusé', () async {
      final faux = File('${dossier.path}/n-importe-quoi.sqlite')
        ..writeAsStringSync('pas du sqlite');
      await expectLater(
        SauvegardeDepot.verifier(faux),
        refus("Ce fichier n'est pas une sauvegarde valide de la caisse."),
      );
      await expectLater(
        SauvegardeDepot.verifier(File('${dossier.path}/absent.sqlite')),
        refus('Sauvegarde introuvable.'),
      );
    });
  });

  group('pointage', () {
    test('arrivée puis départ, et les heures', () async {
      expect(await b.pointage.pointer(sami), isTrue);
      expect((await b.pointage.enCours('srv-sami'))?.nomPersonnel, 'Sami');
      b.avancerDe(const Duration(hours: 7, minutes: 30));
      expect(await b.pointage.pointer(sami), isFalse);
      expect(await b.pointage.enCours('srv-sami'), isNull);
      final h = await b.pointage.heures(
        DateTime.utc(2026, 11, 15),
        DateTime.utc(2026, 11, 16),
        acteur: gerant,
      );
      expect(h.single.texte, '7 h 30');
      expect(h.single.enCours, isFalse);
    });

    test('une arrivée sans départ compte jusqu\'à maintenant', () async {
      await b.pointage.pointer(ines);
      b.avancerDe(const Duration(hours: 2));
      final h = await b.pointage.heures(
        DateTime.utc(2026, 11, 15),
        DateTime.utc(2026, 11, 16),
        acteur: gerant,
      );
      expect((h.single.minutes, h.single.enCours), (120, true));
    });

    test('une période coupe les pointages qui la chevauchent', () async {
      await b.pointage.pointer(sami); // 10:00
      b.avancerDe(const Duration(hours: 4)); // 14:00
      await b.pointage.pointer(sami);
      final h = await b.pointage.heures(
        DateTime.utc(2026, 11, 15, 12),
        DateTime.utc(2026, 11, 15, 13),
        acteur: gerant,
      );
      expect(h.single.minutes, 60);
    });

    test('correction d\'un oubli de départ : propriétaire seulement', () async {
      await b.pointage.pointer(sami);
      final p = (await b.pointage.enCours('srv-sami'))!;
      await expectLater(
        b.pointage.corrigerDepart(
          p.id,
          b.maintenant.add(const Duration(hours: 5)),
          acteur: ines,
        ),
        throwsA(isA<DroitInsuffisant>()),
      );
      await expectLater(
        b.pointage.corrigerDepart(
          p.id,
          b.maintenant.subtract(const Duration(hours: 1)),
          acteur: gerant,
        ),
        refus("Le départ doit être après l'arrivée."),
      );
      await b.pointage.corrigerDepart(
        p.id,
        b.maintenant.add(const Duration(hours: 5)),
        acteur: gerant,
      );
      expect(await b.pointage.enCours('srv-sami'), isNull);
    });

    test(
      'les heures sont une donnée de gestion : réservées aux responsables',
      () async {
        await expectLater(
          b.pointage.heures(b.maintenant, b.maintenant, acteur: ines),
          throwsA(isA<DroitInsuffisant>()),
        );
      },
    );
  });

  group('rapports, historique et export', () {
    final jour1 = DateTime.utc(2026, 11, 15);
    final jour3 = DateTime.utc(2026, 11, 17);

    Future<String> vendre(
      String table,
      Map<String, int> produits,
      MoyenPaiement moyen,
      Acteur serveur,
      Acteur caissier,
    ) async {
      final id = await b.commandes.ouvrirVente(
        tableId: table,
        acteur: serveur,
        couverts: 2,
      );
      for (final e in produits.entries) {
        await b.commandes.ajouterArticle(
          commandeId: id,
          produitId: e.key,
          quantite: e.value,
          acteur: serveur,
        );
      }
      await b.commandes.avancer(id, StatutCommande.served);
      await b.encaissement.encaisser(
        commandeId: id,
        moyen: moyen,
        acteur: caissier,
      );
      return id;
    }

    late String a;
    setUp(() async {
      await b.session.ouvrir(fondInitial: 0);
      a = await vendre(
        'table-1',
        {'p-pizza': 1, 'p-cafe': 1},
        MoyenPaiement.cash,
        sami,
        ines,
      ); // 16500, 10:00Z
      b.maintenant = DateTime.utc(2026, 11, 15, 15);
      await vendre(
        'table-2',
        {'p-tiramisu': 1},
        MoyenPaiement.card,
        sami,
        ines,
      ); // 8000, 16h Tunis
      b.maintenant = DateTime.utc(2026, 11, 16, 10);
      await vendre(
        'table-3',
        {'p-cafe': 2},
        MoyenPaiement.cash,
        ines,
        ines,
      ); // 5000, jour 2
      await b.encaissement.rembourser(
        commandeId: a,
        montant: 1000,
        moyen: MoyenPaiement.cash,
        motif: 'geste',
        acteur: gerant,
      );
    });

    test('synthèse de la période', () async {
      final s = await b.rapports.synthese(jour1, jour3, acteur: gerant);
      expect((s.tickets, s.couverts), (3, 6));
      expect(s.ca, 16500 + 8000 + 5000 - 1000);
      expect(s.remboursements, 1000);
      expect(s.panierMoyen, divRound(28500, 3));
      final j1 = await b.rapports.synthese(
        jour1,
        DateTime.utc(2026, 11, 16),
        acteur: gerant,
      );
      expect((j1.tickets, j1.ca), (2, 24500));
    });

    test('par jour : le remboursement compte le jour où il est fait', () async {
      final l = await b.rapports.parJour(jour1, jour3, acteur: gerant);
      expect(l.map((x) => (x.jour, x.tickets, x.total)), [
        ('2026-11-15', 2, 24500),
        ('2026-11-16', 1, 4000),
      ]);
      expect(l.first.panierMoyen, 12250);
    });

    test('par produit, catégorie, serveur, moyen, heure', () async {
      final p = await b.rapports.parProduit(jour1, jour3, acteur: gerant);
      expect(p.map((x) => (x.nom, x.quantite, x.ca)), [
        ('Pizza margherita', 1, 14000),
        ('Tiramisu', 1, 8000),
        ('Café', 3, 7500),
      ]);
      final c = await b.rapports.parCategorie(jour1, jour3, acteur: gerant);
      expect(c.map((x) => (x.libelle, x.total)), [
        ('Plats', 14000),
        ('Desserts', 8000),
        ('Boissons', 7500),
      ]);
      final s = await b.rapports.parServeur(jour1, jour3, acteur: gerant);
      expect(s.map((x) => (x.libelle, x.nombre, x.total)), [
        ('Sami', 2, 24500),
        ('Inès', 1, 5000),
      ]);
      final m = await b.rapports.parMoyen(jour1, jour3, acteur: gerant);
      expect(m.map((x) => (x.libelle, x.total)), [
        ('cash', 20500),
        ('card', 8000),
      ]);
      final h = await b.rapports.parHeure(jour1, jour3, acteur: gerant);
      expect(h.map((x) => (x.libelle, x.nombre, x.total)), [
        ('11 h', 2, 21500),
        ('16 h', 1, 8000),
      ]);
    });

    test('remises, offerts et annulations sont comptés à part', () async {
      b.maintenant = DateTime.utc(2026, 11, 16, 12);
      final id = await b.commandes.ouvrirVente(
        tableId: 'table-4',
        acteur: sami,
      );
      final l1 = await b.commandes.ajouterArticle(
        commandeId: id,
        produitId: 'p-pizza',
      );
      final l2 = await b.commandes.ajouterArticle(
        commandeId: id,
        produitId: 'p-tiramisu',
      );
      final l3 = await b.commandes.ajouterArticle(
        commandeId: id,
        produitId: 'p-cafe',
      );
      await b.commandes.remiseLigne(
        l1,
        pourcentCentiemes: 1000,
        acteur: ines,
      ); // 1400
      await b.commandes.offrirLigne(l2, acteur: gerant); // 8000 offert
      await b.commandes.annulerLigne(l3, 'erreur', acteur: sami);
      await b.commandes.remiseCommande(id, montant: 600, acteur: ines);
      await b.commandes.avancer(id, StatutCommande.served);
      await b.encaissement.encaisser(
        commandeId: id,
        moyen: MoyenPaiement.cash,
        acteur: ines,
      );
      final s = await b.rapports.synthese(
        DateTime.utc(2026, 11, 16),
        jour3,
        acteur: gerant,
      );
      expect(
        (s.remises, s.offerts, s.annulationsNombre, s.annulationsValeur),
        (1400 + 600, 8000, 1, 2500),
      );
    });

    test('réservés aux responsables', () async {
      await expectLater(
        b.rapports.synthese(jour1, jour3, acteur: ines),
        throwsA(isA<DroitInsuffisant>()),
      );
      await expectLater(
        b.rapports.csvVentes(jour1, jour3, acteur: sami),
        throwsA(isA<DroitInsuffisant>()),
      );
    });

    test('historique : par numéro, par table, par statut', () async {
      final tous = await b.rapports.tickets(acteur: ines);
      expect(tous, hasLength(3));
      expect(tous.first.commande.numero, 3, reason: 'le plus récent d\'abord');
      expect(
        (await b.rapports.tickets(
          recherche: 'C-2',
          acteur: ines,
        )).single.tableLabel,
        'T2',
      );
      expect(
        (await b.rapports.tickets(
          recherche: 't1',
          acteur: ines,
        )).single.serveur,
        'Sami',
      );
      expect(
        await b.rapports.tickets(statut: 'cancelled', acteur: ines),
        isEmpty,
      );
      await expectLater(
        b.rapports.tickets(acteur: sami),
        throwsA(isA<DroitInsuffisant>()),
      );
    });

    test(
      'CSV des ventes : une ligne par ticket, TVA ventilée, remboursement',
      () async {
        final csv = await b.rapports.csvVentes(jour1, jour3, acteur: gerant);
        final lignes = csv.trim().split('\n');
        expect(
          lignes.first,
          startsWith('date_heure;ticket;table;serveur;canal;total_ttc;'),
        );
        expect(lignes, hasLength(4));
        final c = lignes[1].split(';');
        // 2026-11-15 11:00:00 (heure de Tunis) ; C-1 ; T1 ; Sami ; sur_place ; 16.500
        expect(c.sublist(0, 6), [
          '2026-11-15 11:00:00',
          'C-1',
          'T1',
          'Sami',
          'sur_place',
          '16.500',
        ]);
        // Pizza 14 000 à 19 %, café 2 500 à 7 % : HT/TVA par taux.
        expect(c.sublist(8, 14), [
          '2.336',
          '0.164',
          '0.000',
          '0.000',
          '11.765',
          '2.235',
        ]);
        // Règlement : espèces 16.500, carte 0, pourboire 0 ; remboursé 1.000 le lendemain.
        expect(c.sublist(15, 20), [
          '16.500',
          '0.000',
          '0.000',
          '0.000',
          '1.000',
        ]);
      },
    );

    test(
      'CSV des lignes et fichiers exportés (BOM UTF-8 pour Excel)',
      () async {
        final csv = await b.rapports.csvLignes(jour1, jour3, acteur: gerant);
        expect(
          csv,
          contains('C-1;Pizza margherita;;1;14.000;0.000;non;19.00;14.000'),
        );
        final dossier = await Directory.systemTemp.createTemp('guesto-export');
        addTearDown(() => dossier.delete(recursive: true));
        final fichiers = await b.rapports.exporter(
          dossier,
          jour1,
          jour3,
          acteur: gerant,
        );
        expect(fichiers.map((f) => f.uri.pathSegments.last), [
          'ventes-2026-11-15.csv',
          'lignes-2026-11-15.csv',
        ]);
        expect(fichiers.first.readAsBytesSync().sublist(0, 3), [
          0xEF,
          0xBB,
          0xBF,
        ]);
      },
    );

    test('un champ avec `;` ou `"` est protégé', () async {
      final v = await b.commandes.ouvrirVente(tableId: 'table-4');
      await b.commandes.ajouterArticle(
        commandeId: v,
        produitId: 'p-cafe',
        note: 'sans sucre; "bien chaud"',
      );
      await b.commandes.avancer(v, StatutCommande.served);
      await b.encaissement.encaisser(commandeId: v, moyen: MoyenPaiement.cash);
      final csv = await b.rapports.csvLignes(jour1, jour3, acteur: gerant);
      expect(csv, contains('"sans sucre; ""bien chaud"""'));
    });
  });
}
