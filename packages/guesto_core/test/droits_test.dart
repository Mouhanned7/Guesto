import 'package:guesto_core/guesto_core.dart';
import 'package:test/test.dart';

void main() {
  test('la hiérarchie : serveur < caissier < manager < owner', () {
    expect(peut(RoleCaisse.serveur, ActionCaisse.prendreCommande), isTrue);
    expect(peut(RoleCaisse.serveur, ActionCaisse.encaisser), isFalse);
    expect(peut(RoleCaisse.caissier, ActionCaisse.encaisser), isTrue);
    expect(peut(RoleCaisse.caissier, ActionCaisse.cloturerZ), isFalse);
    expect(peut(RoleCaisse.manager, ActionCaisse.cloturerZ), isTrue);
    expect(peut(RoleCaisse.manager, ActionCaisse.gererPersonnel), isFalse);
    expect(peut(RoleCaisse.owner, ActionCaisse.gererPersonnel), isTrue);
    for (final a in ActionCaisse.values) {
      expect(peut(RoleCaisse.owner, a), isTrue, reason: a.name);
    }
  });

  test(
      'actes sensibles : offrir, annuler après envoi, rembourser, tiroir réservés aux responsables',
      () {
    for (final a in [
      ActionCaisse.offrirLigne,
      ActionCaisse.annulerLigneApresEnvoi,
      ActionCaisse.rembourser,
      ActionCaisse.annulerReglement,
      ActionCaisse.ouvrirTiroir,
    ]) {
      expect(peut(RoleCaisse.caissier, a), isFalse, reason: a.name);
      expect(peut(RoleCaisse.manager, a), isTrue, reason: a.name);
    }
  });

  test(
      'exigerDroit : refus, autorisation ponctuelle d\'un responsable, compte restaurant',
      () {
    expect(
        () => exigerDroit(RoleCaisse.serveur, ActionCaisse.encaisser),
        throwsA(isA<DroitInsuffisant>()
            .having((e) => e.action, 'action', ActionCaisse.encaisser)));
    exigerDroit(RoleCaisse.serveur, ActionCaisse.encaisser,
        autorisePar: RoleCaisse.manager);
    expect(
        () => exigerDroit(RoleCaisse.serveur, ActionCaisse.offrirLigne,
            autorisePar: RoleCaisse.caissier),
        throwsA(isA<DroitInsuffisant>()));
    exigerDroit(null,
        ActionCaisse.cloturerZ); // « compte du restaurant » : tous les droits
  });

  test('le message de refus invite à demander un responsable', () {
    try {
      exigerDroit(RoleCaisse.serveur, ActionCaisse.offrirLigne);
      fail('doit refuser');
    } on RegleCaisseException catch (e) {
      expect(e.message,
          'Droit insuffisant : offrir un plat. Un responsable doit valider avec son code.');
    }
  });

  test('remises : seuil de 10 % pour un caissier', () {
    expect(remiseDemandeAutorisation(RoleCaisse.caissier, 1000), isFalse);
    expect(remiseDemandeAutorisation(RoleCaisse.caissier, 1001), isTrue);
    expect(remiseDemandeAutorisation(RoleCaisse.serveur, 1), isTrue);
    expect(remiseDemandeAutorisation(RoleCaisse.manager, 9000), isFalse);
    expect(remiseDemandeAutorisation(null, 9000), isFalse);
  });

  test('rôle inconnu = serveur', () {
    expect(RoleCaisse.depuis('chef'), RoleCaisse.serveur);
    expect(RoleCaisse.depuis(null), RoleCaisse.serveur);
    expect(RoleCaisse.depuis('manager'), RoleCaisse.manager);
  });

  group('répartition exacte', () {
    test('la somme des parts vaut toujours le total', () {
      for (final total in [0, 1, 2, 999, 1000, 2999, 10000, 12345]) {
        for (final poids in [
          [1],
          [1, 1],
          [1, 1, 1],
          [3, 5, 7],
          [10000, 6000],
          [0, 5],
        ]) {
          final parts = repartirProportionnellement(total, poids);
          expect(parts.fold<int>(0, (a, b) => a + b), total,
              reason: '$total / $poids');
          expect(parts.every((p) => p >= 0), isTrue);
        }
      }
    });
    test('tous les poids nuls : tout à la première part', () {
      expect(repartirProportionnellement(500, [0, 0]), [500, 0]);
    });
    test('partsEgales', () {
      expect(partsEgales(10000, 3), [3334, 3333, 3333]);
      expect(() => partsEgales(100, 0), throwsArgumentError);
    });
  });

  test('remboursement : la TVA remboursée somme exactement le montant', () {
    final note = ventilationTva([
      const LigneCommande(
          prixUnitaire: 10700, quantite: 1, tauxTvaCentiemes: 700),
      const LigneCommande(prixUnitaire: 11900, quantite: 1),
    ]);
    for (final m in [1, 333, 5000, 22600]) {
      final r = ventilationRemboursement(note, m);
      expect(r.fold<int>(0, (a, v) => a + v.ttc), m, reason: '$m');
      for (final v in r) {
        expect(v.baseHt + v.montantTva, v.ttc);
      }
    }
  });

  test('la TVA des frais de livraison se cumule avec le taux de la note', () {
    final v = ventilationTva(
      const [LigneCommande(prixUnitaire: 10000, quantite: 1)],
      fraisLivraison: 3000,
    );
    expect(v.single.ttc, 13000);
    // Frais à un autre taux : deux lignes.
    final w = ventilationTva(
      const [LigneCommande(prixUnitaire: 10000, quantite: 1)],
      fraisLivraison: 3000,
      tauxFraisCentiemes: 700,
    );
    expect(
        w.map((x) => (x.tauxCentiemes, x.ttc)), [(700, 3000), (1900, 10000)]);
  });
}
