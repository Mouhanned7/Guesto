import 'package:guesto_core/guesto_core.dart';
import 'package:test/test.dart';

typedef S = StatutCommande;

Matcher refus(String message) => throwsA(
    isA<RegleCaisseException>().having((e) => e.message, 'message', message));

void main() {
  group('remises (remise_ligne / remise_commande)', () {
    test('SCN-REM-01 : 10 % de 13000', () {
      expect(calculerRemise(base: 13000, pourcentCentiemes: 1000), 1300);
    });
    test('SCN-REM-02 : 33,33 % de 10000', () {
      expect(calculerRemise(base: 10000, pourcentCentiemes: 3333), 3333);
    });
    test('SCN-REM-03 : plafonnée au brut, sans erreur', () {
      expect(calculerRemise(base: 13000, montant: 20000), 13000);
    });
    test('SCN-REM-04 : pourcentage hors 0-100', () {
      const m = 'Le pourcentage doit être compris entre 0 et 100.';
      expect(
          () => calculerRemise(base: 100, pourcentCentiemes: 10001), refus(m));
      expect(() => calculerRemise(base: 100, pourcentCentiemes: -1), refus(m));
      expect(calculerRemise(base: 100, pourcentCentiemes: 10000), 100);
      expect(calculerRemise(base: 100, pourcentCentiemes: 0), 0);
    });
    test('SCN-REM-06 : le pourcentage l\'emporte sur le montant', () {
      expect(
          calculerRemise(base: 10000, montant: 9999, pourcentCentiemes: 1000),
          1000);
    });
    test('une remise négative est refusée', () {
      expect(() => calculerRemise(base: 100, montant: -1),
          refus('Une remise ne peut pas être négative.'));
    });
    test('ni montant ni pourcentage : 0', () {
      expect(calculerRemise(base: 100), 0);
    });
    test(
        'SCN-REM-10 : la base d\'une remise de note déduit remises de ligne et offerts',
        () {
      final lignes = [
        const LigneCommande(prixUnitaire: 6500, quantite: 2, remise: 1500),
        const LigneCommande(prixUnitaire: 4000, quantite: 1, offerte: true),
      ];
      final base = sommeLignes(lignes);
      expect(base, 11500);
      final remise = calculerRemise(base: base, pourcentCentiemes: 1000);
      expect(remise, 1150);
      expect(totalCommande(lignes, remiseCommande: remise), 10350);
    });
    test('SCN-REM-05 : note close', () {
      const m = 'Cette note est close : ses lignes ne changent plus.';
      expect(() => exigerNoteOuverte(S.paid), refus(m));
      expect(() => exigerNoteOuverte(S.cancelled), refus(m));
      exigerNoteOuverte(S.served);
      exigerNoteOuverte(S.confirmed);
    });
    test('SCN-REM-08 : motif d\'annulation obligatoire et nettoyé', () {
      expect(() => exigerMotifAnnulationLigne('   '),
          refus("Le motif d'annulation est obligatoire."));
      expect(() => exigerMotifAnnulationLigne(null),
          refus("Le motif d'annulation est obligatoire."));
      expect(exigerMotifAnnulationLigne('  plat renvoyé '), 'plat renvoyé');
    });
  });

  group('encaisser (version 8 paramètres)', () {
    test('SCN-PAY-01 : sans montant = le restant ; servie → paid', () {
      final d = decideEncaissement(statut: S.served, restantAvant: 17000);
      expect(d.montant, 17000);
      expect(d.restantApres, 0);
      expect(d.statutPaiement, StatutPaiement.paid);
      expect(d.nouveauStatut, S.paid);
    });
    test('SCN-PAY-02 : règlement partiel', () {
      final d = decideEncaissement(
          statut: S.served, restantAvant: 17000, montantDemande: 10000);
      expect(d.restantApres, 7000);
      expect(d.statutPaiement, StatutPaiement.partial);
      expect(d.nouveauStatut, isNull);
    });
    test('SCN-PAY-03 : dépassement, avec le restant formaté', () {
      expect(
        () => decideEncaissement(
            statut: S.served, restantAvant: 7000, montantDemande: 8000),
        refus(
            'Le montant dépasse ce qui reste dû (7.000 DT). Un surplus se saisit en pourboire.'),
      );
    });
    test('SCN-PAY-04 : déjà réglée', () {
      expect(() => decideEncaissement(statut: S.served, restantAvant: 0),
          refus('Cette note est déjà réglée.'));
    });
    test('SCN-PAY-05 : annulée, testé AVANT le restant', () {
      expect(() => decideEncaissement(statut: S.cancelled, restantAvant: 0),
          refus('Cette commande est annulée.'));
    });
    test('SCN-PAY-06 : le pourboire ne réduit pas le restant', () {
      final d = decideEncaissement(
          statut: S.served, restantAvant: 17000, pourboire: 2000);
      expect(d.montant, 17000);
      expect(d.pourboire, 2000);
      expect(d.restantApres, 0);
    });
    test('SCN-PAY-07 : pourboire négatif ramené à 0', () {
      expect(
          decideEncaissement(
                  statut: S.served, restantAvant: 100, pourboire: -500)
              .pourboire,
          0);
    });
    test('SCN-PAY-08 : payée d\'avance (confirmed) : payment_status seul', () {
      final d = decideEncaissement(statut: S.confirmed, restantAvant: 17000);
      expect(d.statutPaiement, StatutPaiement.paid);
      expect(d.nouveauStatut, isNull);
    });
    test('montant nul ou négatif', () {
      const m = 'Le montant doit être supérieur à zéro.';
      expect(
          () => decideEncaissement(
              statut: S.served, restantAvant: 100, montantDemande: 0),
          refus(m));
      expect(
          () => decideEncaissement(
              statut: S.served, restantAvant: 100, montantDemande: -5),
          refus(m));
    });
    test('SCN-PAY-12 : seuls les règlements réussis comptent, plancher à 0',
        () {
      expect(montantRestant(17000, [10000]), 7000);
      expect(montantRestant(17000, const []), 17000);
      expect(montantRestant(1000, [1500]), 0);
    });
    test('SCN-PAY-09/10 : statut de paiement après annulation d\'un règlement',
        () {
      expect(statutPaiementApresAnnulation(restant: 10000, total: 17000),
          StatutPaiement.partial);
      expect(statutPaiementApresAnnulation(restant: 17000, total: 17000),
          StatutPaiement.unpaid);
      expect(statutPaiementApresAnnulation(restant: 0, total: 17000),
          StatutPaiement.paid);
    });
    test('SCN-PAY-11 : motif d\'annulation d\'un règlement', () {
      expect(() => exigerMotifAnnulationReglement(' '),
          refus('Le motif est obligatoire pour annuler un règlement.'));
    });
  });

  group('lignes', () {
    test('SCN-ART-06 : quantité d\'ajout plancher à 1', () {
      expect(quantiteAjout(0), 1);
      expect(quantiteAjout(-3), 1);
      expect(quantiteAjout(null), 1);
      expect(quantiteAjout(4), 4);
    });
    test('SCN-ART-07 : retirer un plat passe par l\'annulation', () {
      expect(
          () => exigerQuantiteValide(0),
          refus(
              'Pour retirer un plat, utilisez « Annuler la ligne » — un motif est obligatoire.'));
      expect(exigerQuantiteValide(3), 3);
    });
    test('SCN-ART-01/02/03 : fusion = produit, note normalisée, prix', () {
      expect(
          lignesFusionnables(
              produitA: 'p',
              noteA: null,
              prixA: 10000,
              produitB: 'p',
              noteB: '   ',
              prixB: 10000),
          isTrue);
      expect(
          lignesFusionnables(
              produitA: 'p',
              noteA: null,
              prixA: 10000,
              produitB: 'p',
              noteB: null,
              prixB: 7000),
          isFalse);
      expect(
          lignesFusionnables(
              produitA: 'p',
              noteA: 'sans glace',
              prixA: 1,
              produitB: 'p',
              noteB: null,
              prixB: 1),
          isFalse);
      expect(
          lignesFusionnables(
              produitA: 'p',
              noteA: 'x',
              prixA: 1,
              produitB: 'q',
              noteB: 'x',
              prixB: 1),
          isFalse);
    });
    test('le total ignore une ligne rejetée (SCN-REM-09)', () {
      final lignes = [
        const LigneCommande(prixUnitaire: 6500, quantite: 2, rejetee: true),
        const LigneCommande(prixUnitaire: 4000, quantite: 1),
      ];
      expect(totalCommande(lignes), 4000);
    });
  });

  group('canal (definir_canal)', () {
    test('SCN-CAN-01 : livraison sans adresse', () {
      expect(() => reglerCanal(canal: 'livraison'),
          refus('Une livraison demande une adresse.'));
      expect(() => reglerCanal(canal: 'livraison', adresse: '  '),
          refus('Une livraison demande une adresse.'));
    });
    test('SCN-CAN-02 : frais par défaut du restaurant', () {
      final r = reglerCanal(
          canal: 'livraison', adresse: ' Rue X ', fraisParDefaut: 3000);
      expect(r.frais, 3000);
      expect(r.adresse, 'Rue X');
      expect(r.canal, CanalVente.livraison);
    });
    test('SCN-CAN-03 : un 0 explicite gagne sur le défaut', () {
      expect(
          reglerCanal(
                  canal: 'livraison',
                  adresse: 'Rue X',
                  frais: 0,
                  fraisParDefaut: 3000)
              .frais,
          0);
    });
    test('SCN-CAN-04 : à emporter efface adresse et frais', () {
      final r = reglerCanal(
          canal: 'a_emporter',
          adresse: 'Rue X',
          frais: 3000,
          fraisParDefaut: 3000);
      expect(r.frais, 0);
      expect(r.adresse, isNull);
    });
    test('SCN-CAN-05 : canal inconnu', () {
      expect(() => reglerCanal(canal: 'pizza'), refus('Canal inconnu : pizza'));
    });
    test('SCN-CAN-02 : le total intègre les frais', () {
      final lignes = [const LigneCommande(prixUnitaire: 17000, quantite: 1)];
      expect(totalCommande(lignes, fraisLivraison: 3000), 20000);
    });
  });

  group('PIN et session', () {
    test('SCN-PIN-01 : exactement quatre chiffres', () {
      const m = 'Le code doit contenir exactement quatre chiffres.';
      for (final mauvais in ['123', '12a4', '12345', '', ' 123', '١٢٣٤']) {
        expect(() => exigerFormatPin(mauvais), refus(m), reason: '"$mauvais"');
      }
      exigerFormatPin('0000');
      exigerFormatPin('4821');
    });
    test('SCN-SES-01 : numéro Z = max + 1, par restaurant', () {
      expect(prochainNumeroZ(const []), 1);
      expect(prochainNumeroZ([1, 2, null]), 3);
      expect(prochainNumeroZ([null]), 1);
    });
    test('SCN-SES-02 : session déjà clôturée', () {
      expect(() => exigerSessionOuverte(fermee: true, numeroZ: 3),
          refus('Cette session est déjà clôturée (Z n°3).'));
      exigerSessionOuverte(fermee: false);
    });
    test('rapport X : rien de compté, écart nul', () {
      const r = RapportCaisse(
          fondInitial: 30000,
          especes: 0,
          autres: 0,
          pourboiresEspeces: 0,
          pourboiresAutres: 0,
          entrees: 0,
          sorties: 0);
      expect(r.estX, isTrue);
      expect(r.ecart, isNull);
      expect(r.especesAttendues, 30000);
    });
  });

  group('prix effectif : bornes', () {
    test('happy hour 0 : le prix de carte ou l\'offre', () {
      expect(prixEffectif(prix: 10000), 10000);
      expect(prixEffectif(prix: 10000, promo: 8000), 8000);
    });
    test('happy hour plus fort que l\'offre', () {
      expect(prixEffectif(prix: 10000, promo: 8000, happyHourCentiemes: 3000),
          7000);
    });
    test('happy hour à 90 % (borne du schéma)', () {
      expect(prixEffectif(prix: 10000, happyHourCentiemes: 9000), 1000);
    });
  });
}
