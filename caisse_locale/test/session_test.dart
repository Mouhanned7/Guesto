import 'package:flutter_test/flutter_test.dart';
import 'package:guesto_caisse/data/base.dart';
import 'package:guesto_caisse/data/depot_base.dart';
import 'package:guesto_caisse/data/encaissement_depot.dart';
import 'package:guesto_caisse/data/session_depot.dart';
import 'package:guesto_core/guesto_core.dart';

import 'support.dart';

Matcher refus(String message) => throwsA(
  isA<RegleCaisseException>().having((e) => e.message, 'message', message),
);

void main() {
  late Banc b;
  late Acteur gerant;
  late Acteur sami;
  late Acteur ines;

  setUp(() async {
    b = await Banc.creer();
    gerant = (await b.personnel.identifierParPin('1234'))!;
    sami = (await b.personnel.identifierParPin('1111'))!;
    ines = (await b.personnel.identifierParPin('2222'))!;
  });
  tearDown(() => b.fermer());

  /// Vend, fait passer « Prête » et encaisse en une fois.
  Future<String> vendre(
    String table,
    Map<String, int> produits,
    MoyenPaiement moyen, {
    int pourboire = 0,
  }) async {
    final id = await b.commandes.ouvrirVente(tableId: table, acteur: sami);
    for (final e in produits.entries) {
      await b.commandes.ajouterArticle(
        commandeId: id,
        produitId: e.key,
        quantite: e.value,
      );
    }
    await b.commandes.avancer(id, StatutCommande.served);
    await b.encaissement.encaisser(
      commandeId: id,
      moyen: moyen,
      pourboire: pourboire,
      acteur: ines,
    );
    return id;
  }

  /// Une session avec deux ventes et deux mouvements (valeurs du test ci-dessous).
  Future<SessionCaisse> serviceType() async {
    final s = await b.session.ouvrir(fondInitial: 50000, acteur: gerant);
    b.avancerDe(const Duration(minutes: 10));
    await vendre(
      'table-1',
      {'p-pizza': 1, 'p-cafe': 1},
      MoyenPaiement.cash,
      pourboire: 500,
    ); // 16500
    b.avancerDe(const Duration(minutes: 10));
    await vendre(
      'table-2',
      {'p-tiramisu': 1},
      MoyenPaiement.card,
      pourboire: 1000,
    ); // 8000
    await b.session.ajouterMouvement(
      sens: 'sortie',
      montant: 2000,
      motif: 'pain',
      acteur: gerant,
    );
    await b.session.ajouterMouvement(
      sens: 'entree',
      montant: 1000,
      motif: 'appoint',
      acteur: gerant,
    );
    return s;
  }

  group('rapport X (session ouverte)', () {
    test('totaux, espèces attendues, pourboires, TVA', () async {
      final s = await serviceType();
      final r = await b.session.rapport(s.id);
      expect(r.estCloture, isFalse);
      expect(r.numeroZ, isNull);
      expect((r.totalVentes, r.nbCommandes), (24500, 2));
      expect((r.caisse.especes, r.caisse.autres), (16500, 8000));
      expect(
        (r.caisse.pourboiresEspeces, r.caisse.pourboiresAutres),
        (500, 1000),
      );
      expect((r.caisse.entrees, r.caisse.sorties), (1000, 2000));
      // 50000 + 16500 + 500 (pourboire espèces) + 1000 − 2000
      expect(r.caisse.especesAttendues, 66000);
      expect(
        r.caisse.ecart,
        isNull,
        reason: 'rien de compté : l\'écart est nul, pas 0',
      );
      expect(r.caisse.estX, isTrue);
      // TVA : somme des ventilations PAR COMMANDE (comme le SQL).
      expect(
        r.tva.map((v) => (v.tauxCentiemes, v.baseHt, v.montantTva, v.ttc)),
        [(700, 2336, 164, 2500), (1900, 18488, 3512, 22000)],
      );
    });

    test('rejouable à volonté, sans rien changer', () async {
      final s = await serviceType();
      final a = await b.session.rapport(s.id);
      final c = await b.session.rapport(s.id);
      expect(c.toJson(), a.toJson());
      expect(
        (await b.db.select(b.db.caisseSessions).get()).single.fermeeLe,
        isNull,
      );
    });

    test(
      'une vente payée AVANT l\'ouverture de la session n\'y figure pas',
      () async {
        await vendre('table-3', {'p-cafe': 1}, MoyenPaiement.cash);
        b.avancerDe(const Duration(minutes: 5));
        final s = await b.session.ouvrir(fondInitial: 10000);
        final r = await b.session.rapport(s.id);
        expect((r.totalVentes, r.nbCommandes, r.caisse.especes), (0, 0, 0));
      },
    );

    test('un règlement annulé ne compte plus', () async {
      final s = await b.session.ouvrir(fondInitial: 0);
      // Règlement partiel d'une note PAS ENCORE payée, corrigé par un responsable.
      final id = await b.commandes.ouvrirVente(tableId: 'table-1');
      await b.commandes.ajouterArticle(commandeId: id, produitId: 'p-pizza');
      await b.commandes.avancer(id, StatutCommande.served);
      await b.encaissement.encaisser(
        commandeId: id,
        moyen: MoyenPaiement.cash,
        montant: 5000,
        acteur: ines,
      );
      expect((await b.session.rapport(s.id)).caisse.especes, 5000);
      final p = (await b.db.select(b.db.payments).get()).single;
      await b.encaissement.annulerReglement(p.id, 'erreur', acteur: gerant);
      expect((await b.session.rapport(s.id)).caisse.especes, 0);
    });
  });

  group('mouvements d\'espèces', () {
    test('sans session ouverte', () async {
      await expectLater(
        b.session.ajouterMouvement(sens: 'sortie', montant: 100, motif: 'x'),
        refus('Aucune session de caisse ouverte.'),
      );
    });

    test('montant > 0, motif obligatoire, sens connu', () async {
      await b.session.ouvrir(fondInitial: 0);
      await expectLater(
        b.session.ajouterMouvement(sens: 'sortie', montant: 0, motif: 'x'),
        refus('Le montant doit être supérieur à zéro.'),
      );
      await expectLater(
        b.session.ajouterMouvement(sens: 'sortie', montant: 100, motif: '  '),
        refus('Le motif est obligatoire.'),
      );
      await expectLater(
        b.session.ajouterMouvement(sens: 'vol', montant: 100, motif: 'x'),
        refus('Sens inconnu : vol'),
      );
      expect(await b.compter('caisse_mouvements'), 0);
    });

    test('journalisé avec son auteur', () async {
      await b.session.ouvrir(fondInitial: 0);
      await b.session.ajouterMouvement(
        sens: 'sortie',
        montant: 2000,
        motif: 'pain',
        acteur: ines,
      );
      final op = (await b.db.select(b.db.caisseOperations).get())
          .where((o) => o.type == 'mouvement')
          .single;
      expect(
        (op.nomAffiche, op.montant, op.motif),
        ('Inès', 2000, 'sortie : pain'),
      );
    });
  });

  group('clôture Z', () {
    test('SCN-SES-04 : réservée au responsable', () async {
      final s = await serviceType();
      for (final a in [sami, null]) {
        await expectLater(
          b.session.cloturer(
            sessionId: s.id,
            especesComptees: 66000,
            acteur: a,
          ),
          refus('Clôture réservée au responsable du restaurant.'),
        );
      }
      expect(
        (await b.db.select(b.db.caisseSessions).get()).single.fermeeLe,
        isNull,
      );
    });

    test('SCN-SES-01 : numérote, fige, calcule l\'écart', () async {
      final s = await serviceType();
      b.avancerDe(const Duration(hours: 1));
      final z = await b.session.cloturer(
        sessionId: s.id,
        especesComptees: 65000,
        note: ' caisse un peu juste ',
        acteur: gerant,
      );
      expect(z.numeroZ, 1);
      expect(z.estCloture, isTrue);
      expect(z.caisse.especesAttendues, 66000);
      expect(z.caisse.ecart, -1000);
      final ligne = (await b.db.select(b.db.caisseSessions).get()).single;
      expect(
        (ligne.numeroZ, ligne.fermeePar, ligne.especesComptees),
        (1, 'srv-gerant', 65000),
      );
      expect(ligne.note, 'caisse un peu juste');
      expect(ligne.rapportFige, isNotNull);
    });

    test('le Z est FIGÉ : une écriture ultérieure ne le modifie pas', () async {
      final s = await serviceType();
      final z = await b.session.cloturer(
        sessionId: s.id,
        especesComptees: 66000,
        acteur: gerant,
      );
      // Un remboursement fait après coup (même instant) changerait un rapport
      // recalculé…
      final id = (await b.db.select(b.db.orders).get()).first.id;
      await b.encaissement.rembourser(
        commandeId: id,
        montant: 1000,
        moyen: MoyenPaiement.card,
        motif: 'après la clôture',
        acteur: gerant,
      );
      // …mais pas le Z, relu tel qu'il a été écrit.
      final relu = await b.session.rapport(s.id);
      expect(relu.toJson(), z.toJson());
      expect(relu.caisse.ecart, 0);
    });

    test('SCN-SES-02 : on ne clôture pas deux fois', () async {
      final s = await serviceType();
      await b.session.cloturer(
        sessionId: s.id,
        especesComptees: 0,
        acteur: gerant,
      );
      await expectLater(
        b.session.cloturer(sessionId: s.id, especesComptees: 0, acteur: gerant),
        refus('Cette session est déjà clôturée (Z n°1).'),
      );
    });

    test('numéro Z suivant, et une nouvelle session peut s\'ouvrir', () async {
      final s1 = await b.session.ouvrir(fondInitial: 0);
      await b.session.cloturer(
        sessionId: s1.id,
        especesComptees: 0,
        acteur: gerant,
      );
      final s2 = await b.session.ouvrir(fondInitial: 20000);
      final z2 = await b.session.cloturer(
        sessionId: s2.id,
        especesComptees: 20000,
        acteur: gerant,
      );
      expect(z2.numeroZ, 2);
      expect(z2.caisse.ecart, 0);
    });

    test('espèces comptées négatives refusées', () async {
      final s = await b.session.ouvrir(fondInitial: 0);
      await expectLater(
        b.session.cloturer(
          sessionId: s.id,
          especesComptees: -1,
          acteur: gerant,
        ),
        refus('Les espèces comptées ne peuvent pas être négatives.'),
      );
    });

    test('la clôture est journalisée avec l\'écart', () async {
      final s = await serviceType();
      await b.session.cloturer(
        sessionId: s.id,
        especesComptees: 65000,
        acteur: gerant,
      );
      final op = (await b.db.select(b.db.caisseOperations).get())
          .where((o) => o.type == 'cloture')
          .single;
      expect(
        (op.nomAffiche, op.montant, op.motif),
        ('Gérant', 65000, 'Z n°1 · écart -1000'),
      );
    });

    test('notesNonSoldees : avertit sans bloquer', () async {
      final s = await b.session.ouvrir(fondInitial: 0);
      await b.commandes.ouvrirVente(tableId: 'table-1');
      expect(await b.session.notesNonSoldees(), 1);
      final z = await b.session.cloturer(
        sessionId: s.id,
        especesComptees: 0,
        acteur: gerant,
      );
      expect(
        z.estCloture,
        isTrue,
        reason: 'comme le SQL (trouvaille n° 16) : pas de blocage',
      );
    });
  });

  test('le rapport survit à un aller-retour JSON', () async {
    final s = await serviceType();
    final r = await b.session.rapport(s.id);
    expect(RapportSession.fromJson(r.toJson()).toJson(), r.toJson());
  });
}
