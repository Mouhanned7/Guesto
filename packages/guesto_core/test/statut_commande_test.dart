import 'package:guesto_core/guesto_core.dart';
import 'package:test/test.dart';

typedef S = StatutCommande;

void main() {
  group('transitions légales (enforce_order_transition)', () {
    test('le cycle nominal', () {
      expect(transitionLegale(S.selection, S.pendingConfirmation), isTrue);
      expect(transitionLegale(S.pendingConfirmation, S.confirmed), isTrue);
      expect(transitionLegale(S.confirmed, S.preparing), isTrue);
      expect(transitionLegale(S.preparing, S.served), isTrue);
      expect(transitionLegale(S.served, S.paid), isTrue);
    });
    test('aucun saut d\'étape', () {
      expect(transitionLegale(S.selection, S.confirmed), isFalse);
      expect(transitionLegale(S.pendingConfirmation, S.preparing), isFalse);
      expect(transitionLegale(S.confirmed, S.served), isFalse);
      expect(transitionLegale(S.preparing, S.paid), isFalse);
    });
    test(
        'l\'annulation, à toutes les étapes non terminales (order-cancellation.sql)',
        () {
      for (final s in [
        S.selection,
        S.pendingConfirmation,
        S.confirmed,
        S.preparing,
        S.served
      ]) {
        expect(transitionLegale(s, S.cancelled), isTrue, reason: s.valeurSql);
      }
      expect(transitionLegale(S.paid, S.cancelled), isFalse);
    });
    test('paid et cancelled sont terminaux', () {
      for (final t in S.values) {
        if (t == S.paid) continue;
        expect(transitionLegale(S.paid, t), isFalse);
      }
      for (final t in S.values) {
        if (t == S.cancelled) continue;
        expect(transitionLegale(S.cancelled, t), isFalse);
      }
      expect(S.paid.estClose && S.cancelled.estClose, isTrue);
    });
    test('pas de retour en arrière', () {
      expect(transitionLegale(S.preparing, S.confirmed), isFalse);
      expect(transitionLegale(S.served, S.preparing), isFalse);
    });
    test('même statut : sans effet', () {
      expect(transitionLegale(S.confirmed, S.confirmed), isTrue);
    });
  });

  test('« served » s\'affiche « Prête » mais reste served en base', () {
    expect(S.served.libelle, 'Prête');
    expect(S.served.valeurSql, 'served');
  });

  test('depuisSql / valeurSql font l\'aller-retour', () {
    for (final s in S.values) {
      expect(StatutCommande.depuisSql(s.valeurSql), s);
    }
    expect(() => StatutCommande.depuisSql('inconnu'), throwsArgumentError);
  });

  group('cheminVers : l\'étape retirée est enchaînée, jamais sautée', () {
    test('de confirmed à served : preparing puis served', () {
      expect(cheminVers(S.confirmed, S.served), [S.preparing, S.served]);
    });
    test('de confirmed à paid', () {
      expect(cheminVers(S.confirmed, S.paid), [S.preparing, S.served, S.paid]);
    });
    test('même statut : rien', () {
      expect(cheminVers(S.served, S.served), isEmpty);
    });
    test('annulation directe, sinon refus', () {
      expect(cheminVers(S.preparing, S.cancelled), [S.cancelled]);
      expect(cheminVers(S.served, S.cancelled), [S.cancelled]);
      expect(() => cheminVers(S.paid, S.cancelled), throwsArgumentError);
    });
    test('pas de retour en arrière', () {
      expect(() => cheminVers(S.served, S.confirmed), throwsArgumentError);
      expect(() => cheminVers(S.paid, S.served), throwsArgumentError);
    });
  });

  group('ParcoursCommande (nextManualStep du web)', () {
    test('parcours complet : une étape à la main chacune', () {
      const p = ParcoursCommande.complet;
      expect(p.prochaineEtapeManuelle(S.confirmed)!.vers, S.preparing);
      expect(p.prochaineEtapeManuelle(S.confirmed)!.libelle,
          'Mettre en préparation');
      expect(p.prochaineEtapeManuelle(S.preparing)!.vers, S.served);
      expect(p.prochaineEtapeManuelle(S.preparing)!.libelle, 'Marquer prête');
      expect(p.prochaineEtapeManuelle(S.served), isNull);
      expect(p.pretAEncaisser(S.confirmed), isFalse);
      expect(p.pretAEncaisser(S.preparing), isFalse);
      expect(p.pretAEncaisser(S.served), isTrue);
    });
    test('sans préparation : confirmed va droit à « Prête »', () {
      const p = ParcoursCommande(sansPreparation: true);
      expect(p.prochaineEtapeManuelle(S.confirmed)!.vers, S.served);
    });
    test('sans « Prête » : après la préparation, on encaisse', () {
      const p = ParcoursCommande(sansPrete: true);
      expect(p.prochaineEtapeManuelle(S.preparing), isNull);
      expect(p.pretAEncaisser(S.preparing), isTrue);
      expect(p.pretAEncaisser(S.confirmed), isFalse);
    });
    test('parcours minimal : tout de suite prêt à encaisser', () {
      const p = ParcoursCommande(sansPreparation: true, sansPrete: true);
      expect(p.prochaineEtapeManuelle(S.confirmed), isNull);
      expect(p.pretAEncaisser(S.confirmed), isTrue);
    });
    test('hors cycle de production : jamais prêt à encaisser', () {
      const p = ParcoursCommande(sansPreparation: true, sansPrete: true);
      for (final s in [
        S.selection,
        S.pendingConfirmation,
        S.paid,
        S.cancelled
      ]) {
        expect(p.pretAEncaisser(s), isFalse, reason: s.valeurSql);
      }
    });
    test(
        'les huit parcours : l\'étape manuelle mène toujours à un statut légal',
        () {
      for (final conf in [false, true]) {
        for (final prep in [false, true]) {
          for (final prete in [false, true]) {
            final p = ParcoursCommande(
                sansConfirmationServeur: conf,
                sansPreparation: prep,
                sansPrete: prete);
            for (final s in [S.confirmed, S.preparing]) {
              final e = p.prochaineEtapeManuelle(s);
              if (e != null) {
                expect(() => cheminVers(s, e.vers), returnsNormally);
              }
            }
          }
        }
      }
    });
  });
}
