import 'package:bcrypt/bcrypt.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:guesto_caisse/data/base.dart';
import 'package:guesto_caisse/data/depot_base.dart';
import 'package:guesto_caisse/data/encaissement_depot.dart';
import 'package:guesto_caisse/data/stock_depot.dart';
import 'package:guesto_caisse/sync/moteur_sync.dart';
import 'package:guesto_core/guesto_core.dart';

import 'cloud_fictif.dart';
import 'support.dart';

Matcher refus(String message) => throwsA(
  isA<RegleCaisseException>().having((e) => e.message, 'message', message),
);

Map<String, Object?> configCloud({
  String version = 'v1',
  List<Map<String, Object?>>? tables,
  List<Map<String, Object?>>? produits,
  List<Map<String, Object?>>? stations,
}) => {
  'version': version,
  'restaurant': {
    'id': 'r-cloud',
    'nom': 'Chez Cloud',
    'tva_taux_defaut': '19',
    'frais_livraison_defaut': '3.000',
    'fuseau': 'Africa/Tunis',
    'sans_confirmation_serveur': false,
    'sans_preparation': true,
    'sans_prete': false,
  },
  'tables':
      tables ??
      [
        {'id': 't-1', 'label': 'A1', 'places': 4, 'actif': true, 'ordre': 1},
        {'id': 't-2', 'label': 'A2', 'places': 2, 'actif': true, 'ordre': 2},
      ],
  'categories': [
    {'id': 'c-1', 'nom': 'Plats', 'ordre': 0, 'actif': true},
  ],
  'products':
      produits ??
      [
        {
          'id': 'p-1',
          'categorie_id': 'c-1',
          'nom': 'Pizza',
          'prix': '14.000',
          'prix_promo': null,
          'taux_tva': '19.00',
          'disponible': true,
          'ordre': 0,
        },
        {
          'id': 'p-2',
          'categorie_id': 'c-1',
          'nom': 'Salade',
          'prix': '9.500',
          'prix_promo': '8.000',
          'taux_tva': '7',
          'disponible': true,
          'ordre': 1,
        },
      ],
  'happy_hours': <Object?>[],
  'stations':
      stations ??
      [
        {
          'id': 'st-x',
          'nom': 'Cuisine',
          'genre': 'printer',
          'categories': 'c-1',
          'actif': true,
          'ordre': 0,
        },
      ],
  'personnel': [
    {
      'id': 'u-owner',
      'nom': 'Patron',
      'role': 'owner',
      'pin_hash': BCrypt.hashpw('4242', BCrypt.gensalt(logRounds: 4)),
      'actif': true,
    },
    {
      'id': 'u-sami',
      'nom': 'Sami',
      'role': 'serveur',
      'pin_hash': null,
      'actif': true,
    },
  ],
};

Map<String, Object?> commandeCloud(
  String id, {
  String table = 't-1',
  String statut = 'confirmed',
  int maj = 0,
  int? numero,
  List<Map<String, Object?>>? items,
}) => {
  'order': {
    'id': id,
    'table_id': table,
    'server_id': null,
    'status': statut,
    'payment_status': 'unpaid',
    'guest_count': 2,
    'canal': 'sur_place',
    'remise_montant': '0.000',
    'remise_motif': null,
    'frais_livraison': '0.000',
    'adresse_livraison': null,
    'order_number': numero ?? 7,
    'created_at': '2026-11-15T09:00:00.000+00:00',
    'confirmed_at': '2026-11-15T09:01:00.000+00:00',
    'maj': DateTime.utc(
      2026,
      11,
      15,
      10,
    ).add(Duration(seconds: maj)).toIso8601String(),
  },
  'items':
      items ??
      [
        {
          'id': '$id-i1',
          'product_id': 'p-1',
          'product_name': 'Pizza',
          'unit_price': '14.000',
          'qty': 2,
          'note': null,
          'remise_montant': '0.000',
          'offert': false,
          'item_status': 'accepted',
          'annule_motif': null,
          'tva_taux': '19.00',
          'created_at': '2026-11-15T09:00:30.000+00:00',
          'convive': 'Ali',
        },
      ],
  'payments': <Object?>[],
};

void main() {
  late Banc b;
  late CloudFictif cloud;
  late MoteurSync moteur;
  late Acteur gerant;
  late Acteur sami;
  late Acteur ines;

  setUp(() async {
    b = await Banc.creer();
    cloud = CloudFictif();
    moteur = MoteurSync(
      b.db,
      cloud,
      b.reglages,
      b.catalogue,
      horloge: () => b.maintenant,
    );
    gerant = (await b.personnel.identifierParPin('1234'))!;
    sami = (await b.personnel.identifierParPin('1111'))!;
    ines = (await b.personnel.identifierParPin('2222'))!;
  });
  tearDown(() => b.fermer());

  Future<String> vendre(String table, {bool encaisser = true}) async {
    final id = await b.commandes.ouvrirVente(tableId: table, acteur: sami);
    await b.commandes.ajouterArticle(commandeId: id, produitId: 'p-pizza');
    await b.commandes.ajouterArticle(commandeId: id, produitId: 'p-cafe');
    if (encaisser) {
      await b.commandes.avancer(id, StatutCommande.served);
      await b.encaissement.encaisser(
        commandeId: id,
        moyen: MoyenPaiement.cash,
        pourboire: 500,
        acteur: ines,
      );
    }
    return id;
  }

  group('montée : caisse → cloud', () {
    test('sans liaison, rien ne part', () async {
      await vendre('table-1');
      final r = await moteur.pousser();
      expect(r.nonLie, isTrue);
      expect(cloud.appelsPush, 0);
      expect(
        await moteur.enAttente(),
        greaterThan(0),
        reason: 'rien n\'est perdu',
      );
    });

    test(
      'une vente complète arrive : session, commande, règlement, journal',
      () async {
        await b.session.ouvrir(fondInitial: 50000, acteur: gerant);
        final id = await vendre('table-1');
        await moteur.lier('r-cloud');
        final r = await moteur.pousser();
        expect(
          (r.envoyes, r.echecs, r.horsLigne),
          (7, 0, false),
        ); // 1 session + 1 commande + 5 actes
        expect(await moteur.enAttente(), 0);

        final c = cloud.commandes[id]!;
        final o = c['order']! as Map<String, Object?>;
        expect(
          (o['status'], o['payment_status'], o['numero_caisse']),
          ('paid', 'paid', 1),
        );
        expect(o['table_id'], 'table-1');
        final lignes = (c['items']! as Map<String, Object?>).values
            .cast<Map<String, Object?>>()
            .toList();
        expect(
          lignes.map(
            (l) => (l['product_name'], l['unit_price'], l['tva_taux']),
          ),
          [('Pizza margherita', '14.000', '19.00'), ('Café', '2.500', '7.00')],
        );
        final p =
            (c['payments']! as Map<String, Object?>).values.single
                as Map<String, Object?>;
        expect(
          (p['provider'], p['state'], p['amount'], p['pourboire']),
          ('cash', 'succeeded', '16.500', '0.500'),
        );
        expect(cloud.sessions, hasLength(1));
        expect(cloud.operations, hasLength(5));
      },
    );

    test('dépendances : la session avant la commande, la commande avant le journal', () async {
      await b.session.ouvrir(fondInitial: 0);
      await vendre('table-1');
      await moteur.lier('r-cloud');
      await moteur.pousser();
      final types = cloud.arrivee.map((a) => a.split(':').first).toList();
      expect(types.first, 'session');
      expect(types.indexOf('commande'), lessThan(types.indexOf('operation')));
      expect(types.where((t) => t == 'commande'), hasLength(1));
    });

    test('mille modifications d\'une même commande = UN élément', () async {
      final id = await b.commandes.ouvrirVente(tableId: 'table-1');
      for (var i = 0; i < 5; i++) {
        await b.commandes.ajouterArticle(commandeId: id, produitId: 'p-cafe');
      }
      await moteur.lier('r-cloud');
      await moteur.pousser();
      expect(
        cloud.arrivee.where((a) => a.startsWith('commande:')),
        hasLength(1),
      );
      final lignes = (cloud.commandes[id]!['items']! as Map<String, Object?>)
          .values
          .cast<Map<String, Object?>>();
      expect(lignes.single['qty'], 5);
    });

    test('l\'envoi est IDEMPOTENT : une réponse perdue puis un renvoi ne duplique rien', () async {
      final id = await vendre('table-1');
      await moteur.lier('r-cloud');
      cloud.perdreReponse = true;
      final r1 = await moteur.pousser();
      expect(r1.horsLigne, isTrue, reason: 'le client croit que ça a échoué');
      expect(
        cloud.commandes,
        hasLength(1),
        reason: 'alors que le cloud l\'a reçu',
      );
      expect(await moteur.enAttente(), greaterThan(0));

      final r2 = await moteur.pousser();
      expect(r2.horsLigne, isFalse);
      expect(await moteur.enAttente(), 0);
      expect(cloud.commandes, hasLength(1));
      expect((cloud.commandes[id]!['items']! as Map).length, 2);
      expect((cloud.commandes[id]!['payments']! as Map).length, 1);
    });

    test('hors ligne : rien n\'est perdu, tout part au retour', () async {
      await b.session.ouvrir(fondInitial: 0);
      await vendre('table-1');
      await vendre('table-2');
      await moteur.lier('r-cloud');
      // La file contient aussi des lignes qui ne partent jamais (matériel) ; la
      // première passe les vide. On compte donc ce qui DOIT partir.
      final avant = (await b.db.select(b.db.syncOutbox).get())
          .where(
            (o) => !{
              'servers',
              'reglages',
              'print_jobs',
              'restaurants',
            }.contains(o.entite),
          )
          .length;

      cloud.enPanne = true;
      final r = await moteur.pousser();
      expect(r.horsLigne, isTrue);
      expect(await moteur.enAttente(), avant);
      expect(moteur.etat.value.enLigne, isFalse);
      expect(moteur.etat.value.derniereErreur, 'Réseau indisponible');
      expect(moteur.etat.value.enAttente, avant);

      cloud.enPanne = false;
      final r2 = await moteur.pousser();
      expect(r2.horsLigne, isFalse);
      expect(await moteur.enAttente(), 0);
      expect(cloud.commandes, hasLength(2));
      expect(moteur.etat.value.enLigne, isTrue);
      expect(moteur.etat.value.derniereReussite, b.maintenant);
    });

    test('un élément refusé n\'empêche pas les autres ; il est réessayé avec son erreur', () async {
      final a = await vendre('table-1');
      final c = await vendre('table-2');
      await moteur.lier('r-cloud');
      cloud.refuser.add(a);
      final r = await moteur.pousser();
      expect((r.envoyes >= 1, r.echecs), (true, 1));
      expect(cloud.commandes.containsKey(c), isTrue);
      expect(cloud.commandes.containsKey(a), isFalse);

      final restes = await b.db.select(b.db.syncOutbox).get();
      expect(
        restes.every(
          (o) => o.tentatives == 1 && o.derniereErreur == 'refusé (test)',
        ),
        isTrue,
      );
      expect(moteur.etat.value.derniereErreur, contains('refusé'));

      cloud.refuser.clear();
      await moteur.pousser();
      expect(cloud.commandes.containsKey(a), isTrue);
      expect(await moteur.enAttente(), 0);
    });

    test('la configuration et le matériel ne partent jamais', () async {
      await b.reglages.ecrire('largeur_ticket', '32');
      await b.personnel.definirPin('srv-sami', '4821');
      await moteur.lier('r-cloud');
      final r = await moteur.pousser();
      expect(r.envoyes, 0);
      expect(cloud.appelsPush, 0);
      expect(
        await moteur.enAttente(),
        0,
        reason: 'la file est vidée de ce qui ne part pas',
      );
    });

    test(
      'une commande modifiée après un premier envoi repart ENTIÈRE',
      () async {
        final id = await b.commandes.ouvrirVente(tableId: 'table-1');
        await b.commandes.ajouterArticle(commandeId: id, produitId: 'p-cafe');
        await moteur.lier('r-cloud');
        await moteur.pousser();
        expect((cloud.commandes[id]!['items']! as Map).length, 1);

        await b.commandes.ajouterArticle(commandeId: id, produitId: 'p-pizza');
        await b.commandes.avancer(id, StatutCommande.served);
        await moteur.pousser();
        expect((cloud.commandes[id]!['items']! as Map).length, 2);
        expect(((cloud.commandes[id]!['order']! as Map)['status']), 'served');
      },
    );

    test('annulation de règlement : l\'état `refunded` voyage, rien n\'est supprimé', () async {
      final id = await vendre('table-1', encaisser: false);
      await b.commandes.avancer(id, StatutCommande.served);
      await b.encaissement.encaisser(
        commandeId: id,
        moyen: MoyenPaiement.cash,
        montant: 1000,
        acteur: ines,
      );
      await moteur.lier('r-cloud');
      await moteur.pousser();
      final p = (await b.db.select(b.db.payments).get()).single;
      await b.encaissement.annulerReglement(
        p.id,
        'erreur',
        acteur: (await b.personnel.identifierParPin('1234'))!,
      );
      await moteur.pousser();
      final paiements =
          (cloud.commandes[id]!['payments']! as Map<String, Object?>).values
              .cast<Map<String, Object?>>();
      expect(paiements.single['state'], 'refunded');
    });

    test('ligne annulée : item_status rejected + motif', () async {
      final id = await b.commandes.ouvrirVente(tableId: 'table-1');
      final l = await b.commandes.ajouterArticle(
        commandeId: id,
        produitId: 'p-pizza',
      );
      await b.commandes.annulerLigne(l, 'renvoyé');
      await moteur.lier('r-cloud');
      await moteur.pousser();
      final ligne =
          (cloud.commandes[id]!['items']! as Map<String, Object?>).values.single
              as Map<String, Object?>;
      expect(
        (ligne['item_status'], ligne['annule_motif']),
        ('rejected', 'renvoyé'),
      );
    });

    test(
      'Z : le rapport figé part avec la session, montants décimaux',
      () async {
        final s = await b.session.ouvrir(fondInitial: 50000, acteur: gerant);
        await vendre('table-1');
        await b.session.cloturer(
          sessionId: s.id,
          especesComptees: 67000,
          acteur: gerant,
        );
        await moteur.lier('r-cloud');
        await moteur.pousser();
        final d = cloud.sessions[s.id]!;
        expect(d['numero_z'], 1);
        expect(d['fond_initial'], '50.000');
        expect(d['especes_comptees'], '67.000');
        final rap = d['rapport']! as Map<String, Object?>;
        expect(
          (rap['total_ventes'], rap['total_especes'], rap['nb_commandes']),
          ('16.500', '16.500', 1),
        );
        expect((rap['ventilation_tva']! as List).length, 2);
      },
    );
  });

  group('descente : configuration', () {
    test(
      'première liaison : la démo est remplacée par le restaurant du cloud',
      () async {
        cloud.config = configCloud();
        await moteur.lier('r-cloud');
        expect(await moteur.tirerConfig(), isTrue);

        final r = (await b.db.select(b.db.restaurants).get()).single;
        expect(
          (
            r.id,
            r.nom,
            r.tvaTauxDefaut,
            r.fraisLivraisonDefaut,
            r.sansPreparation,
          ),
          ('r-cloud', 'Chez Cloud', 1900, 3000, true),
        );
        expect(
          (await b.db.select(b.db.salleTables).get()).map((t) => t.label),
          ['A1', 'A2'],
        );
        final prods = await b.db.select(b.db.products).get();
        expect(prods.map((p) => (p.nom, p.prix, p.prixPromo, p.tauxTva)), [
          ('Pizza', 14000, null, 1900),
          ('Salade', 9500, 8000, 700),
        ]);
        expect(
          b.catalogue.produits,
          hasLength(2),
          reason: 'carte rechargée en mémoire',
        );
        expect(b.catalogue.restaurant?.nom, 'Chez Cloud');
        expect(
          await moteur.enAttente(),
          0,
          reason: 'une descente n\'alimente JAMAIS l\'outbox',
        );
      },
    );

    test('le personnel du cloud se connecte par PIN ; les PIN de la démo disparaissent', () async {
      cloud.config = configCloud();
      await moteur.lier('r-cloud');
      await moteur.tirerConfig();
      final a = await b.personnel.identifierParPin('4242');
      expect((a?.nom, a?.role), ('Patron', 'owner'));
      expect(await b.personnel.identifierParPin('1111'), isNull);
    });

    test('version inchangée : rien n\'est réécrit', () async {
      cloud.config = configCloud();
      await moteur.lier('r-cloud');
      expect(await moteur.tirerConfig(), isTrue);
      await (b.db.update(b.db.products)..where((p) => p.id.equals('p-1')))
          .write(const ProductsCompanion(nom: Value('Modifiée en local')));
      expect(await moteur.tirerConfig(), isFalse);
      expect(
        (await (b.db.select(
          b.db.products,
        )..where((p) => p.id.equals('p-1'))).getSingle()).nom,
        'Modifiée en local',
      );
    });

    test('ligne absente de l\'instantané : DÉSACTIVÉE, jamais supprimée ; l\'imprimante locale est gardée', () async {
      cloud.config = configCloud();
      await moteur.lier('r-cloud');
      await moteur.tirerConfig();
      await (b.db.update(
        b.db.stations,
      )..where((s) => s.id.equals('st-x'))).write(
        const StationsCompanion(imprimante: Value('tcp:192.168.1.50:9100')),
      );

      cloud.config = configCloud(
        version: 'v2',
        tables: [
          {
            'id': 't-1',
            'label': 'A1 (terrasse)',
            'places': 4,
            'actif': true,
            'ordre': 1,
          },
        ],
        produits: [
          {
            'id': 'p-1',
            'categorie_id': 'c-1',
            'nom': 'Pizza',
            'prix': '15.000',
            'prix_promo': null,
            'taux_tva': '19.00',
            'disponible': true,
            'ordre': 0,
          },
        ],
        stations: [
          {
            'id': 'st-x',
            'nom': 'Cuisine chaude',
            'genre': 'printer',
            'categories': 'c-1',
            'actif': true,
            'ordre': 0,
          },
        ],
      );
      expect(await moteur.tirerConfig(), isTrue);

      final tables = {
        for (final t in await b.db.select(b.db.salleTables).get()) t.id: t,
      };
      expect(
        (tables['t-1']!.label, tables['t-1']!.actif, tables['t-2']!.actif),
        ('A1 (terrasse)', true, false),
      );
      final prods = {
        for (final p in await b.db.select(b.db.products).get()) p.id: p,
      };
      expect((prods['p-1']!.prix, prods['p-2']!.disponible), (15000, false));
      final st = (await b.db.select(b.db.stations).get()).single;
      expect(
        (st.nom, st.imprimante),
        ('Cuisine chaude', 'tcp:192.168.1.50:9100'),
      );
    });

    test('une caisse qui contient des ventes d\'un autre restaurant refuse la liaison', () async {
      await vendre('table-1');
      cloud.config = configCloud();
      await moteur.lier('r-cloud');
      await expectLater(
        moteur.tirerConfig(),
        refus(
          "Cette caisse contient des ventes d'un autre restaurant : liaison refusée.",
        ),
      );
      expect(
        (await b.db.select(b.db.restaurants).get()).single.id,
        'resto-demo',
        reason: 'rien n\'a bougé',
      );
    });

    test('hors ligne : la configuration locale reste utilisable', () async {
      cloud.config = configCloud();
      await moteur.lier('r-cloud');
      cloud.enPanne = true;
      expect(await moteur.tirerConfig(), isFalse);
      expect(moteur.etat.value.enLigne, isFalse);
      expect(
        (await b.db.select(b.db.restaurants).get()).single.id,
        'resto-demo',
      );
    });
  });

  group('descente : commandes des convives', () {
    setUp(() async {
      cloud.config = configCloud();
      await moteur.lier('r-cloud');
      await moteur.tirerConfig();
    });

    test(
      'une commande née dans le cloud arrive, avec son total recalculé',
      () async {
        cloud.commandesCloud = [commandeCloud('o-1')];
        expect(await moteur.tirerCommandes(), 1);
        final o = (await b.db.select(b.db.orders).get()).single;
        expect(
          (o.id, o.origine, o.numero, o.statut, o.total, o.couverts),
          ('o-1', 'cloud', 7, 'confirmed', 28000, 2),
        );
        final l = (await b.db.select(b.db.orderItems).get()).single;
        expect(
          (l.nom, l.quantite, l.prixUnitaire, l.tauxTva, l.convive),
          ('Pizza', 2, 14000, 1900, 'Ali'),
        );
        expect(await moteur.enAttente(), 0);
        expect(
          await b.reglages.lire(MoteurSync.cleCurseurCommandes),
          isNotNull,
        );
      },
    );

    test('rejouer le même lot ne duplique rien', () async {
      cloud.commandesCloud = [commandeCloud('o-1')];
      await moteur.tirerCommandes();
      await moteur.tirerCommandes();
      expect(await b.compter('orders'), 1);
      expect(await b.compter('order_items'), 1);
    });

    test(
      'une commande du cloud peut ensuite être encaissée sur la caisse',
      () async {
        cloud.commandesCloud = [commandeCloud('o-1', statut: 'served')];
        await moteur.tirerCommandes();
        await b.encaissement.encaisser(
          commandeId: 'o-1',
          moyen: MoyenPaiement.card,
        );
        expect((await b.commandes.lire('o-1')).statut, 'paid');
        await moteur.pousser();
        final o = cloud.commandes['o-1']!['order']! as Map<String, Object?>;
        expect(o['status'], 'paid');
      },
    );

    test('des changements locaux pas encore envoyés GAGNENT sur la version du cloud', () async {
      cloud.commandesCloud = [commandeCloud('o-1')];
      await moteur.tirerCommandes();
      await b.commandes.ajouterArticle(commandeId: 'o-1', produitId: 'p-1');

      cloud.commandesCloud = [
        commandeCloud('o-1', statut: 'preparing', maj: 5),
      ];
      expect(await moteur.tirerCommandes(), 0);
      expect((await b.commandes.lire('o-1')).statut, 'confirmed');

      await moteur.pousser();
      expect(await moteur.enAttente(), 0);
      expect(
        await moteur.tirerCommandes(),
        1,
        reason: 'une fois envoyé, la version du cloud s\'applique',
      );
      expect((await b.commandes.lire('o-1')).statut, 'preparing');
    });

    test(
      'une commande créée sur la caisse n\'est JAMAIS réécrite par le cloud',
      () async {
        final id = await b.commandes.ouvrirVente(tableId: 't-1');
        await moteur.pousser();
        cloud.commandesCloud = [commandeCloud(id, statut: 'cancelled', maj: 3)];
        expect(await moteur.tirerCommandes(), 0);
        expect((await b.commandes.lire(id)).statut, 'confirmed');
      },
    );

    test('une table inconnue n\'arrête pas le tirage', () async {
      cloud.commandesCloud = [
        commandeCloud('o-zz', table: 't-inconnue'),
        commandeCloud('o-2', maj: 1),
      ];
      expect(await moteur.tirerCommandes(), 1);
      expect((await b.db.select(b.db.orders).get()).map((o) => o.id), ['o-2']);
    });

    test('les règlements du cloud arrivent aussi', () async {
      final c = commandeCloud('o-1', statut: 'paid');
      (c['payments']! as List<Object?>).add({
        'id': 'pay-1',
        'provider': 'card',
        'state': 'succeeded',
        'amount': '28.000',
        'pourboire': '0.000',
        'nom_encaisseur': 'Sami',
        'note': null,
        'created_at': '2026-11-15T09:30:00.000+00:00',
      });
      cloud.commandesCloud = [c];
      await moteur.tirerCommandes();
      final p = (await b.db.select(b.db.payments).get()).single;
      expect((p.moyen, p.montant, p.etat), ('card', 28000, 'succeeded'));
      expect(await b.encaissement.restant('o-1'), 0);
    });

    test('plusieurs pages : 250 commandes, aucune perdue', () async {
      cloud.commandesCloud = [
        for (var i = 0; i < 250; i++)
          commandeCloud('o-$i', maj: i, numero: 1000 + i),
      ];
      await moteur.tirerCommandes();
      expect(await b.compter('orders'), 250);
      expect(await b.compter('order_items'), 250);
    });

    test('hors ligne : le curseur n\'avance pas', () async {
      cloud.commandesCloud = [commandeCloud('o-1')];
      cloud.enPanne = true;
      expect(await moteur.tirerCommandes(), 0);
      expect(await b.reglages.lire(MoteurSync.cleCurseurCommandes), isNull);
      cloud.enPanne = false;
      expect(await moteur.tirerCommandes(), 1);
    });
  });

  test(
    'synchroniser : pousse, puis tire ; hors ligne il s\'arrête net',
    () async {
      cloud.config = configCloud();
      await moteur.lier('r-cloud');
      cloud.commandesCloud = [commandeCloud('o-1')];
      await moteur.synchroniser(config: true);
      expect(cloud.appelsConfig, 1);
      expect(await b.compter('orders'), 1);

      // Quelque chose à envoyer : c'est la montée qui découvre la panne.
      final id = await b.commandes.ouvrirVente(tableId: 't-2');
      await b.commandes.ajouterArticle(commandeId: id, produitId: 'p-1');
      cloud.enPanne = true;
      final avant = cloud.appelsConfig;
      await moteur.synchroniser(config: true);
      expect(
        cloud.appelsConfig,
        avant,
        reason: 'la montée a échoué : on ne tente pas la descente',
      );
    },
  );

  group('montée : remboursements, stock et disponibilité des produits', () {
    test('un remboursement part au cloud avec son motif et son moyen', () async {
      await b.session.ouvrir(fondInitial: 50000, acteur: gerant);
      final id = await vendre('table-1');
      await moteur.lier('r-cloud');
      await moteur.pousser();
      await b.encaissement.rembourser(commandeId: id, montant: 1000, moyen: MoyenPaiement.cash, motif: 'geste', acteur: gerant);
      final r = await moteur.pousser();
      expect(r.echecs, 0);
      final d = cloud.remboursements.values.single;
      expect((d['commande_id'], d['montant'], d['moyen'], d['motif'], d['nom_acteur']), (id, '1.000', 'cash', 'geste', 'Gérant'));
      expect(await moteur.enAttente(), 0);
    });

    test('le stock part dans l\'ordre : fournisseurs, ingrédients, achats, recettes, mouvements', () async {
      final f = await b.stock.creerFournisseur('Minoterie', acteur: gerant);
      final farine = await b.stock.creerIngredient(nom: 'Farine', unite: 'kg', coutMoyen: 2000, stockInitial: 10000, acteur: gerant);
      await b.stock.recevoir(
        fournisseurId: f,
        lignes: [LigneReception(ingredientId: farine, quantite: 5000, coutUnitaire: 2600)],
        acteur: gerant,
      );
      await b.stock.definirRecette('p-pizza', {farine: 250}, acteur: gerant);
      await moteur.lier('r-cloud');
      final r = await moteur.pousser();
      expect(r.echecs, 0);
      expect(cloud.stock['fournisseurs']!.keys, [f]);
      final ing = cloud.stock['ingredients']![farine]!;
      expect((ing['nom'], ing['unite'], ing['stock'], ing['cout_moyen']), ('Farine', 'kg', 15000, 2200));
      expect(cloud.stock['mouvements_stock'], hasLength(2));
      expect(cloud.stock['achats'], hasLength(1));
      expect(cloud.stock['achat_lignes'], hasLength(1));
      expect(cloud.stock['recettes']!.values.single['quantite'], 250);
      // L'ordre d'arrivée respecte les dépendances (parents avant enfants).
      final ordre = cloud.arrivee.where((a) => a.startsWith('stock:')).toList();
      expect(ordre.indexOf('stock:$f'), lessThan(ordre.indexOf('stock:$farine')));
      expect(await moteur.enAttente(), 0);
    });

    test('une fiche remplacée : l\'ancienne ligne est SUPPRIMÉE côté cloud', () async {
      final farine = await b.stock.creerIngredient(nom: 'Farine', acteur: gerant);
      final sel = await b.stock.creerIngredient(nom: 'Sel', acteur: gerant);
      await b.stock.definirRecette('p-pizza', {farine: 250, sel: 5}, acteur: gerant);
      await moteur.lier('r-cloud');
      await moteur.pousser();
      expect(cloud.stock['recettes'], hasLength(2));

      await b.stock.definirRecette('p-pizza', {farine: 300}, acteur: gerant);
      await moteur.pousser();
      expect(cloud.stock['recettes'], hasLength(1));
      expect(cloud.stock['recettes']!.values.single['quantite'], 300);
    });

    test('la disponibilité d\'un produit (rupture à la main ou par le stock) remonte', () async {
      await b.admin.marquerRupture('p-pizza', true, acteur: ines);
      await moteur.lier('r-cloud');
      await moteur.pousser();
      expect(cloud.produits['p-pizza'], {'disponible': false});
      await b.admin.marquerRupture('p-pizza', false, acteur: ines);
      await moteur.pousser();
      expect(cloud.produits['p-pizza'], {'disponible': true});
    });

    test('la session est envoyée avec ses remboursements dans le Z figé', () async {
      final s = await b.session.ouvrir(fondInitial: 0, acteur: gerant);
      final id = await vendre('table-1');
      await b.encaissement.rembourser(commandeId: id, montant: 500, moyen: MoyenPaiement.cash, motif: 'x', acteur: gerant);
      await b.session.cloturer(sessionId: s.id, especesComptees: 16000, acteur: gerant);
      await moteur.lier('r-cloud');
      await moteur.pousser();
      final rap = cloud.sessions[s.id]!['rapport']! as Map<String, Object?>;
      expect((rap['remboursements_especes'], rap['remboursements_autres']), ('0.500', '0.000'));
    });
  });
}
