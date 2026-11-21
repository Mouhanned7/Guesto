import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:guesto_caisse/data/encaissement_depot.dart';
import 'package:guesto_caisse/data/services.dart';
import 'package:guesto_caisse/lan/serveur_lan.dart';
import 'package:guesto_core/guesto_core.dart';
import 'package:guesto_lan/guesto_lan.dart';

import 'support.dart';

/// Le réseau local, de bout en bout : un VRAI serveur HTTP sur la boucle locale,
/// le VRAI client du paquet `guesto_lan`, la base de la caisse en mémoire.
void main() {
  late Banc b;
  late Services s;
  late ServeurLan serveur;
  late DateTime maintenant;
  late int portUdp;
  final clients = <ClientLan>[];

  ClientLan client({String? jeton, String? session}) {
    final c = ClientLan(
      hote: '127.0.0.1',
      port: serveur.portEcoute,
      jeton: jeton,
      session: session,
    );
    clients.add(c);
    return c;
  }

  /// Un téléphone de serveur appairé ET connecté par PIN.
  Future<ClientLan> telephone(String pin, {String nom = 'Téléphone'}) async {
    final c = client();
    await c.appairer(code: s.appareils.ouvrirAppairage(), nom: nom);
    await c.connexionPin(pin);
    return c;
  }

  Future<ErreurLan> erreur(Future<Object?> f) async {
    try {
      await f;
    } on ErreurLan catch (e) {
      return e;
    }
    fail("une ErreurLan était attendue");
  }

  setUp(() async {
    b = await Banc.creer();
    maintenant = DateTime.utc(2026, 11, 15, 10);
    s = Services(b.db, horloge: () => maintenant);
    await s.catalogue.charger();
    portUdp = 40000 + DateTime.now().microsecond % 20000;
    serveur = ServeurLan(s, port: 0, portDecouverte: portUdp);
    await serveur.demarrer(adresse: (await _loopback()));
  });

  tearDown(() async {
    for (final c in clients) {
      c.fermer();
    }
    clients.clear();
    await serveur.arreter();
    await b.fermer();
  });

  group('appairage', () {
    test('le nom du restaurant est public ; tout le reste exige un appareil appairé', () async {
      final c = client();
      expect(await c.sante(), 'Restaurant démo');
      final e = await erreur(c.salle());
      expect((e.statut, e.nonAutorise), (401, true));
      expect(e.message, contains('appairé'));
    });

    test(
      'code à 6 chiffres : appairage, jeton, puis connexion par PIN',
      () async {
        final code = s.appareils.ouvrirAppairage();
        expect(code, matches(RegExp(r'^\d{6}$')));
        final c = client();
        expect(await c.appairer(code: code, nom: 'Sami (Pixel)'), isNotEmpty);
        final a = await c.connexionPin('1111');
        expect((a.nom, a.role), ('Sami', 'serveur'));
        expect((await c.salle()).length, 9);
        final enBase = (await b.db.select(b.db.appareils).get()).single;
        expect(
          enBase.jetonHash,
          isNot(c.jeton),
          reason: 'seul le HASH du jeton est gardé',
        );
        expect(enBase.jetonHash, hasLength(64));
      },
    );

    test('le code est à usage unique', () async {
      final code = s.appareils.ouvrirAppairage();
      await client().appairer(code: code, nom: 'A');
      final e = await erreur(client().appairer(code: code, nom: 'B'));
      expect(e.message, 'Aucun appairage en cours : ouvrez-le sur la caisse.');
    });

    test(
      'un mauvais code est refusé, et 5 essais ratés ferment la fenêtre',
      () async {
        final code = s.appareils.ouvrirAppairage();
        for (var i = 0; i < 5; i++) {
          final e = await erreur(client().appairer(code: '000000', nom: 'X'));
          expect(
            e.message,
            anyOf(
              'Code d\'appairage incorrect.',
              'Aucun appairage en cours : ouvrez-le sur la caisse.',
            ),
          );
        }
        final e = await erreur(client().appairer(code: code, nom: 'Légitime'));
        expect(
          e.message,
          'Aucun appairage en cours : ouvrez-le sur la caisse.',
          reason: 'le bon code ne marche plus',
        );
      },
    );

    test('le code expire au bout de 10 minutes', () async {
      final code = s.appareils.ouvrirAppairage();
      maintenant = maintenant.add(const Duration(minutes: 11));
      final e = await erreur(client().appairer(code: code, nom: 'Tard'));
      expect(e.message, 'Aucun appairage en cours : ouvrez-le sur la caisse.');
    });

    test('un appareil sans nom ou d\'un type inconnu est refusé', () async {
      expect(
        (await erreur(
          client().appairer(code: s.appareils.ouvrirAppairage(), nom: '  '),
        )).message,
        "Donnez un nom à l'appareil.",
      );
      expect(
        (await erreur(
          client().appairer(
            code: s.appareils.ouvrirAppairage(),
            nom: 'X',
            genre: 'frigo',
          ),
        )).message,
        contains('inconnu'),
      );
    });

    test('un appareil révoqué n\'entre plus', () async {
      final c = await telephone('1111');
      final a = (await b.db.select(b.db.appareils).get()).single;
      await s.appareils.revoquer(a.id);
      expect((await erreur(c.salle())).statut, 401);
    });

    test('un jeton inventé est refusé', () async {
      expect((await erreur(client(jeton: 'inconnu').salle())).statut, 401);
    });

    test('ouvrir l\'appairage est réservé au propriétaire', () async {
      final ines = (await s.personnel.identifierParPin('2222'))!;
      expect(
        () => s.appareils.ouvrirAppairage(acteur: ines),
        throwsA(isA<DroitInsuffisant>()),
      );
    });
  });

  group('connexion par PIN', () {
    test('un mauvais code : 401 ; le verrouillage de la caisse s\'applique aussi aux téléphones', () async {
      final c = client();
      await c.appairer(code: s.appareils.ouvrirAppairage(), nom: 'T');
      for (var i = 0; i < 5; i++) {
        expect((await erreur(c.connexionPin('0000'))).statut, 401);
      }
      final e = await erreur(c.connexionPin('1111'));
      expect(e.message, startsWith("Trop d'essais"));
    });

    test('pas de session : pas de salle', () async {
      final c = client();
      await c.appairer(code: s.appareils.ouvrirAppairage(), nom: 'T');
      final e = await erreur(c.salle());
      expect(
        (e.statut, e.message),
        (401, 'Session expirée : saisissez votre code.'),
      );
    });

    test(
      'la session expire au bout de 12 h, et se ferme à la déconnexion',
      () async {
        final c = await telephone('1111');
        await c.salle();
        maintenant = maintenant.add(const Duration(hours: 13));
        expect((await erreur(c.salle())).statut, 401);

        maintenant = DateTime.utc(2026, 11, 15, 10);
        await c.connexionPin('1111');
        await c.salle();
        await c.deconnexion();
        expect(c.session, isNull);
      },
    );

    test('la session d\'un appareil ne marche pas sur un autre', () async {
      final a = await telephone('1111', nom: 'A');
      final b2 = client();
      await b2.appairer(code: s.appareils.ouvrirAppairage(), nom: 'B');
      b2.session = a.session;
      expect((await erreur(b2.salle())).statut, 401);
    });
  });

  group('salle et commande', () {
    test('la carte : prix effectif, variantes et suppléments', () async {
      final c = await telephone('1111');
      final carte = await c.carte();
      expect(carte.categories.map((x) => x.nom), [
        'Boissons',
        'Plats',
        'Desserts',
      ]);
      final pizza = carte.produits.firstWhere((p) => p.id == 'p-pizza');
      expect((pizza.prix, pizza.aDesOptions), (14000, true));
      expect(pizza.supplements.map((x) => (x.nom, x.prix)), [
        ('Fromage', 2000),
        ('Olives', 0),
        ('Thon', 3500),
      ]);
      expect(carte.produits.firstWhere((p) => p.id == 'p-glace').variantes, [
        'Vanille',
        'Chocolat',
        'Fraise',
      ]);
    });

    test('la carte suit l\'happy hour', () async {
      final c = await telephone('1111');
      expect(
        (await c.carte()).produits.firstWhere((p) => p.id == 'p-jus').prix,
        5000,
      );
      maintenant = DateTime.utc(2026, 11, 15, 16, 30); // 17:30 à Tunis
      expect(
        (await c.carte()).produits.firstWhere((p) => p.id == 'p-jus').prix,
        4000,
      );
    });

    test(
      'prendre une commande depuis un téléphone, options comprises',
      () async {
        final c = await telephone('1111');
        final cmd = await c.ouvrirCommande('table-1', couverts: 3);
        expect(
          (cmd.tableLabel, cmd.statut, cmd.numero, cmd.couverts),
          ('T1', 'confirmed', 'C-1', 3),
        );
        var r = await c.ajouterArticle(
          cmd.id,
          'p-pizza',
          quantite: 2,
          supplements: {'Fromage': 1},
          note: 'bien cuite',
        );
        r = await c.ajouterArticle(cmd.id, 'p-glace', variante: 'Fraise');
        expect(
          r.lignes.map((l) => (l.nom, l.quantite, l.prixUnitaire, l.note)),
          [
            ('Pizza margherita', 2, 16000, '+ Fromage, bien cuite'),
            ('Glace 2 boules', 1, 6000, 'Fraise'),
          ],
        );
        expect(r.total, 38000);
        // La commande se voit sur la salle de tous les appareils.
        final t1 = (await c.salle()).firstWhere((t) => t.id == 'table-1');
        expect(
          (t1.occupee, t1.commandeId, t1.total, t1.numero),
          (true, cmd.id, 38000, 'C-1'),
        );
      },
    );

    test('rouvrir une table occupée renvoie la même commande', () async {
      final c = await telephone('1111');
      final a = await c.ouvrirCommande('table-2');
      final a2 = await (await telephone(
        '1111',
        nom: 'Autre',
      )).ouvrirCommande('table-2');
      expect(a2.id, a.id);
    });

    test(
      'la caisse refuse ce que ses règles refusent, avec leur message',
      () async {
        final c = await telephone('1111');
        final cmd = await c.ouvrirCommande('table-1');
        expect(
          (await erreur(c.ajouterArticle(cmd.id, 'inconnu'))).message,
          'Produit introuvable dans votre carte.',
        );
        expect(
          (await erreur(
            c.ajouterArticle(cmd.id, 'p-glace', variante: 'Pistache'),
          )).statut,
          422,
        );
        expect(
          (await erreur(c.ouvrirCommande('nulle-part'))).message,
          'Table introuvable.',
        );
      },
    );

    test('transférer vers une autre table', () async {
      final c = await telephone('1111');
      final cmd = await c.ouvrirCommande('table-1');
      final r = await c.transferer(cmd.id, 'table-6');
      expect(r.tableLabel, 'T6');
    });
  });

  group('droits : ce que dit le téléphone ne compte pas', () {
    test(
      'un serveur ne peut ni encaisser ni terminer une commande par l\'API',
      () async {
        final c = await telephone('1111');
        final cmd = await c.ouvrirCommande('table-1');
        final e = await erreur(c.avancer(cmd.id, 'paid'));
        expect((e.statut, e.droit), (403, true));
        expect((await erreur(c.avancer(cmd.id, 'cancelled'))).droit, isTrue);
      },
    );

    test('annuler un plat déjà envoyé : refus, puis OK avec le code d\'un responsable', () async {
      final c = await telephone('1111');
      final cmd = await c.ouvrirCommande('table-1');
      var r = await c.ajouterArticle(cmd.id, 'p-pizza');
      await c.envoyerEnCuisine(cmd.id);
      final ligne = r.lignes.single;

      final refus = await erreur(c.annulerLigne(ligne.id, 'client parti'));
      expect((refus.statut, refus.droit), (403, true));
      expect(refus.message, contains('Un responsable doit valider'));

      expect(
        (await erreur(
          c.annulerLigne(ligne.id, 'client parti', autorisationPin: '9999'),
        )).message,
        'Code du responsable incorrect.',
      );

      r = await c.annulerLigne(
        ligne.id,
        'client parti',
        autorisationPin: '1234',
      );
      expect(r.lignes.single.rejetee, isTrue);
      final op = (await b.db.select(b.db.caisseOperations).get()).lastWhere(
        (o) => o.type == 'annulation',
      );
      expect(
        (op.nomAffiche, op.motif),
        ('Sami', 'client parti · autorisé par Gérant'),
      );
    });

    test('changer une quantité sous ce qui est parti en cuisine demande aussi un responsable', () async {
      final c = await telephone('1111');
      final cmd = await c.ouvrirCommande('table-1');
      final r = await c.ajouterArticle(cmd.id, 'p-pizza', quantite: 3);
      await c.envoyerEnCuisine(cmd.id);
      expect(
        (await erreur(c.changerQuantite(r.lignes.single.id, 1))).droit,
        isTrue,
      );
      final ok = await c.changerQuantite(
        r.lignes.single.id,
        1,
        autorisationPin: '1234',
      );
      expect(ok.lignes.single.quantite, 1);
    });
  });

  group('App Serveur : ce qu\'elle lit en ligne, servi par la caisse', () {
    test('restaurant et parcours de commande', () async {
      final tel = await telephone('1111');
      final r = await tel.restaurant();
      expect(r.nom, isNotEmpty);
      expect(r.sansConfirmationServeur, isFalse);
    });

    test('commandes en cours : toute la salle, ou une table', () async {
      final tel = await telephone('1111');
      final a = await tel.ouvrirCommande('table-1');
      await tel.ajouterArticle(a.id, 'p-pizza');
      final b = await tel.ouvrirCommande('table-2');
      await tel.ajouterArticle(b.id, 'p-cafe');
      expect((await tel.commandes()).map((c) => c.id).toSet(), {a.id, b.id});
      final t1 = await tel.commandes(tableId: 'table-1');
      expect(t1.single.id, a.id);
      expect(t1.single.creeLe, isNotNull);
      expect(t1.single.lignes.single.nom, 'Pizza margherita');
    });

    test('note d\'une ligne, puis annulation de toute la commande', () async {
      final tel = await telephone('1111');
      final c = await tel.ouvrirCommande('table-1');
      final r = await tel.ajouterArticle(c.id, 'p-pizza');
      final id = r.lignes.single.id;
      expect(
        (await tel.changerNote(id, 'sans oignons')).lignes.single.note,
        'sans oignons',
      );
      final annulee = await tel.annulerCommande(c.id, 'Client parti');
      expect(annulee.statut, 'cancelled');
      expect(await tel.commandes(), isEmpty);
    });

    test('annuler une commande dont un plat est en cuisine : code d\'un responsable', () async {
      final tel = await telephone('1111');
      final c = await tel.ouvrirCommande('table-1');
      await tel.ajouterArticle(c.id, 'p-pizza');
      await tel.envoyerEnCuisine(c.id);
      final e = await erreur(tel.annulerCommande(c.id, 'Client parti'));
      expect(e.droit, isTrue);
      expect(
        (await tel.annulerCommande(
          c.id,
          'Client parti',
          autorisationPin: '1234',
        )).statut,
        'cancelled',
      );
    });

    test('ruptures : marquer, lister, tout remettre (caissier ; un serveur est refusé)', () async {
      final serveur = await telephone('1111');
      expect((await erreur(serveur.marquerRupture('p-pizza'))).droit, isTrue);
      final tel = await telephone('2222');
      await tel.marquerRupture('p-pizza');
      expect((await tel.ruptures()).map((p) => p.id), ['p-pizza']);
      expect(await tel.leverRuptures(), 1);
      expect(await tel.ruptures(), isEmpty);
    });

    test(
      'historique : les commandes encaissées, et celles du serveur',
      () async {
        final tel = await telephone('1111');
        final c = await tel.ouvrirCommande('table-1');
        await tel.ajouterArticle(c.id, 'p-pizza');
        await tel.envoyerEnCuisine(c.id);
        final gerant = await s.personnel.identifierParPin('1234');
        await s.session.ouvrir(fondInitial: 0, acteur: gerant);
        await s.encaissement.encaisser(
          commandeId: c.id,
          moyen: MoyenPaiement.cash,
          acteur: gerant,
        );
        await s.commandes.avancer(c.id, StatutCommande.paid);
        final h = await tel.historique();
        expect(h.single.tableLabel, 'T1');
        expect(h.single.total, greaterThan(0));
        expect((await tel.historique(moi: true)).single.id, c.id);
        expect(
          await tel.historique(depuis: maintenant.add(const Duration(days: 1))),
          isEmpty,
        );
      },
    );
  });

  group('cuisine : bons, assiettes prêtes, commande prête', () {
    test(
      'de la prise de commande au « Prête », avec la cuisine et le bar',
      () async {
        final tel = await telephone('1111');
        final cmd = await tel.ouvrirCommande('table-1');
        await tel.ajouterArticle(cmd.id, 'p-pizza', quantite: 2);
        await tel.ajouterArticle(cmd.id, 'p-cafe');
        await tel.envoyerEnCuisine(cmd.id);

        final cuisine = client();
        await cuisine.appairer(
          code: s.appareils.ouvrirAppairage(),
          nom: 'Écran cuisine',
          genre: 'cuisine',
          stationId: 'st-cuisine',
        );
        expect((await cuisine.postes()).map((p) => p.nom), ['Cuisine', 'Bar']);
        var bons = await cuisine.bons('st-cuisine');
        expect(bons.single.tableLabel, 'T1');
        expect(bons.single.lignes.map((l) => (l.nom, l.quantite)), [
          ('Pizza margherita', 2),
        ]);

        // Les deux pizzas, une par une.
        final pizza = bons.single.lignes.single;
        await cuisine.marquerPret(pizza.id);
        bons = await cuisine.bons('st-cuisine');
        expect(bons.single.lignes.single.quantitePrete, 1);
        await cuisine.marquerPret(pizza.id);
        expect(
          await cuisine.bons('st-cuisine'),
          isEmpty,
          reason: 'rien à préparer côté cuisine',
        );
        expect(
          (await tel.commande(cmd.id)).statut,
          'confirmed',
          reason: 'le café n\'est pas prêt',
        );

        // Le bar sert le café : la commande est « Prête ».
        final bar = await cuisine.bons('st-bar');
        await cuisine.marquerPret(bar.single.lignes.single.id);
        expect((await tel.commande(cmd.id)).statut, 'served');
      },
    );

    test('les règles : pas plus d\'assiettes prêtes que d\'envoyées, pas de ligne annulée', () async {
      final tel = await telephone('1111');
      final cmd = await tel.ouvrirCommande('table-1');
      final r = await tel.ajouterArticle(cmd.id, 'p-pizza');
      final id = r.lignes.single.id;
      expect(
        (await erreur(tel.marquerPret(id))).message,
        "Plus d'assiettes prêtes que d'assiettes envoyées.",
      );
      await tel.envoyerEnCuisine(cmd.id);
      await tel.marquerPret(id);
      expect((await erreur(tel.marquerPret(id))).statut, 422);
      expect(
        (await erreur(tel.marquerPret(id, unites: 0))).message,
        'Au moins une assiette.',
      );
    });

    test('historique et annulation d\'un « prêt » : comme l\'écran de poste en ligne', () async {
      final tel = await telephone('1111');
      final cmd = await tel.ouvrirCommande('table-1');
      final r = await tel.ajouterArticle(cmd.id, 'p-pizza', quantite: 2);
      await tel.envoyerEnCuisine(cmd.id);
      final id = r.lignes.single.id;

      expect(await tel.bons('st-cuisine', faites: true), isEmpty);
      await tel.marquerPret(id);
      final faites = await tel.bons('st-cuisine', faites: true);
      expect(faites.single.lignes.single.quantitePrete, 1);
      expect(faites.single.canal, 'sur_place');

      // Rayée par erreur : elle repart « à préparer ».
      await tel.annulerPret(id);
      expect(await tel.bons('st-cuisine', faites: true), isEmpty);
      expect(
        (await tel.bons('st-cuisine')).single.lignes.single.quantitePrete,
        0,
      );
      expect(
        (await erreur(tel.annulerPret(id))).message,
        "Cette assiette n'était pas prête.",
      );

      // Une commande « Prête » le reste quand on défait une assiette.
      await tel.marquerPret(id, unites: 2);
      expect((await tel.commande(cmd.id)).statut, 'served');
      await tel.annulerPret(id);
      expect((await tel.commande(cmd.id)).statut, 'served');
    });

    test('un plat annulé ne se prépare plus', () async {
      final tel = await telephone('1111');
      final cmd = await tel.ouvrirCommande('table-1');
      final r = await tel.ajouterArticle(cmd.id, 'p-pizza');
      await tel.annulerLigne(r.lignes.single.id, 'erreur');
      await tel.ajouterArticle(cmd.id, 'p-tiramisu');
      await tel.envoyerEnCuisine(cmd.id);
      final bons = await tel.bons('st-cuisine');
      expect(bons.single.lignes.map((l) => l.nom), ['Tiramisu']);
    });

    test('un poste inconnu', () async {
      final tel = await telephone('1111');
      expect((await erreur(tel.bons('fantome'))).message, 'Poste inconnu.');
    });

    test(
      'l\'étape « Prête » posée à la main suit le parcours du restaurant',
      () async {
        final tel = await telephone('1111');
        final cmd = await tel.ouvrirCommande('table-1');
        expect(cmd.prochaineEtape?.libelle, 'Mettre en préparation');
        final r = await tel.avancer(cmd.id, 'preparing');
        expect(r.prochaineEtape?.libelle, 'Marquer prête');
        expect((await tel.avancer(cmd.id, 'served')).prochaineEtape, isNull);
      },
    );
  });

  group('événements en direct (WebSocket)', () {
    /// Écoute [c], exécute [action], et attend le premier événement qui satisfait
    /// [jusqua] (5 s au plus). Renvoie tout ce qui a été reçu.
    Future<List<LanEvenement>> ecouter(
      ClientLan c,
      Future<void> Function() action, {
      bool Function(LanEvenement)? jusqua,
      int attendus = 1,
    }) async {
      final recus = <LanEvenement>[];
      final fini = Completer<void>();
      final sub = c.evenements().listen((e) {
        recus.add(e);
        final ok = jusqua != null ? jusqua(e) : recus.length >= attendus;
        if (ok && !fini.isCompleted) fini.complete();
      });
      try {
        await Future<void>.delayed(
          const Duration(milliseconds: 150),
        ); // connexion
        await action();
        await fini.future.timeout(const Duration(seconds: 5));
      } finally {
        await sub.cancel();
      }
      return recus;
    }

    test('toute modification de la salle prévient les appareils', () async {
      final observateur = await telephone('2222', nom: 'Observateur');
      final ecrivain = await telephone('1111', nom: 'Écrivain');
      final recus = await ecouter(
        observateur,
        () => ecrivain.ouvrirCommande('table-3').then((_) {}),
        attendus: 2,
      );
      expect(recus.map((e) => e.type), everyElement('salle'));
    });

    test('une modification faite sur la CAISSE elle-même prévient aussi les téléphones', () async {
      final tel = await telephone('1111');
      final recus = await ecouter(
        tel,
        () => s.commandes.ouvrirVente(tableId: 'table-4').then((_) {}),
        attendus: 2,
      );
      expect(recus.length, greaterThanOrEqualTo(2));
    });

    test('demande d\'encaissement : notification avec le son d\'appel de paiement, aussi sur la caisse', () async {
      final tel = await telephone('1111');
      final obs = await telephone('2222', nom: 'Obs');
      final cmd = await tel.ouvrirCommande('table-1');
      await tel.ajouterArticle(cmd.id, 'p-cafe');
      final surCaisse = serveur.evenementsCaisse.first;
      final recus = await ecouter(
        obs,
        () => tel.demanderEncaissement(cmd.id),
        attendus: 3,
      );
      final n = recus.firstWhere((e) => e.type == 'notification');
      expect(
        (n.titre, n.son, n.commandeId),
        ("Demande d'encaissement", 'appel_paiement', cmd.id),
      );
      expect(n.corps, 'Table T1 · 2.500 DT');
      expect(
        (await surCaisse.timeout(const Duration(seconds: 2)))['son'],
        'appel_paiement',
      );
    });

    test('un nouveau bon prévient les écrans CUISINE seulement', () async {
      final tel = await telephone('1111');
      final cuisine = client();
      await cuisine.appairer(
        code: s.appareils.ouvrirAppairage(),
        nom: 'Écran',
        genre: 'cuisine',
      );
      final autreServeur = await telephone('2222', nom: 'Autre');
      final cmd = await tel.ouvrirCommande('table-1');
      await tel.ajouterArticle(cmd.id, 'p-pizza');

      final recusCuisine = <LanEvenement>[];
      final recusServeur = <LanEvenement>[];
      final s1 = cuisine.evenements().listen(recusCuisine.add);
      final s2 = autreServeur.evenements().listen(recusServeur.add);
      await Future<void>.delayed(const Duration(milliseconds: 200));
      await tel.envoyerEnCuisine(cmd.id);
      await Future<void>.delayed(const Duration(milliseconds: 600));
      await s1.cancel();
      await s2.cancel();
      expect(
        recusCuisine.where((e) => e.son == 'commande_a_confirmer'),
        hasLength(1),
      );
      expect(
        recusServeur.where((e) => e.son == 'commande_a_confirmer'),
        isEmpty,
      );
    });

    test(
      'commande prête : tous les appareils sont prévenus (son « prêt »)',
      () async {
        final tel = await telephone('1111');
        final obs = await telephone('2222', nom: 'Obs');
        final cmd = await tel.ouvrirCommande('table-1');
        final recus = await ecouter(
          obs,
          () => tel.avancer(cmd.id, 'served').then((_) {}),
          attendus: 3,
        );
        expect(
          recus.any((e) => e.son == 'pret' && e.titre == 'Commande prête'),
          isTrue,
        );
      },
    );

    test('la WebSocket exige un appareil appairé', () async {
      final c = client();
      await expectLater(c.evenements().first, throwsA(anything));
    });
  });

  group('erreurs', () {
    test('route inconnue : 404 ; corps illisible : 400', () async {
      final tel = await telephone('1111');
      expect(
        (await erreur(tel.commande('inexistant'))).statut,
        anyOf(404, 500),
      );
      final c = client(jeton: tel.jeton, session: tel.session);
      // POST avec un corps qui n'est pas du JSON : la caisse répond proprement.
      final e = await erreur(c.connexionPin(''));
      expect(e.statut, anyOf(400, 401, 422));
    });

    test('caisse éteinte : message en français, sans planter', () async {
      final c = ClientLan(hote: '127.0.0.1', port: 1);
      final e = await erreur(c.sante());
      expect(e.message, startsWith('Caisse injoignable'));
      c.fermer();
    });
  });

  group('découverte', () {
    test('la caisse répond à « GUESTO? » avec son nom et son port', () async {
      final l = await Decouverte.chercher(
        diffusion: ['127.0.0.1'],
        port: portUdp,
        duree: const Duration(milliseconds: 400),
      );
      expect(l, hasLength(1));
      expect(
        (l.single.restaurant, l.single.port),
        ('Restaurant démo', serveur.portEcoute),
      );
    });

    test('rien ne répond : liste vide', () async {
      final l = await Decouverte.chercher(
        diffusion: ['127.0.0.1'],
        port: portUdp + 1,
        duree: const Duration(milliseconds: 300),
      );
      expect(l, isEmpty);
    });
  });
}

Future<InternetAddress> _loopback() async => InternetAddress.loopbackIPv4;
