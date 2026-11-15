/// Cycle de vie d'une commande.
///
/// Port de `enforce_order_transition` (`supabase/schema.sql:287`) et du helper
/// web `app_client_backoffice/src/lib/order-workflow.ts`.
///
///     selection → pending_confirmation → confirmed → preparing → served → paid
///                 (+ cancelled depuis tout état non terminal)
///
/// Version retenue : celle de `order-cancellation.sql` (annulation à toutes les
/// étapes, `served` compris), qui REMPLACE celle de `schema.sql` où `served`
/// ne menait qu'à `paid`. À confirmer en production (inventaire, §3).
///
/// `served` s'affiche « Prête » partout. La valeur reste `served` : c'est un
/// libellé, pas une migration.
library;

enum StatutCommande {
  selection('selection', 'Sélection'),
  pendingConfirmation('pending_confirmation', 'À confirmer'),
  confirmed('confirmed', 'Confirmée'),
  preparing('preparing', 'En préparation'),
  served('served', 'Prête'),
  paid('paid', 'Payée'),
  cancelled('cancelled', 'Annulée');

  const StatutCommande(this.valeurSql, this.libelle);

  /// Valeur de l'enum Postgres `order_status`.
  final String valeurSql;
  final String libelle;

  static StatutCommande depuisSql(String valeur) =>
      StatutCommande.values.firstWhere((s) => s.valeurSql == valeur,
          orElse: () =>
              throw ArgumentError.value(valeur, 'valeur', 'statut inconnu'));

  /// Statuts qu'une commande peut atteindre depuis celui-ci (le trigger SQL
  /// refuse tout le reste ; `paid` et `cancelled` sont terminaux).
  Set<StatutCommande> get transitionsLegales => switch (this) {
        selection => {pendingConfirmation, cancelled},
        pendingConfirmation => {confirmed, cancelled},
        confirmed => {preparing, cancelled},
        preparing => {served, cancelled},
        served => {paid, cancelled},
        paid || cancelled => const {},
      };

  bool get estTerminal => this == paid || this == cancelled;

  /// Une note close ne se modifie plus (remise, ajout, annulation de ligne…).
  bool get estClose => estTerminal;

  /// Étape suivante du cycle nominal, ou `null` si terminal.
  StatutCommande? get suivant => switch (this) {
        selection => pendingConfirmation,
        pendingConfirmation => confirmed,
        confirmed => preparing,
        preparing => served,
        served => paid,
        paid || cancelled => null,
      };

  /// Rang dans le cycle nominal (`cancelled` n'en a pas).
  int? get rang => this == cancelled ? null : index;
}

/// `Transition de statut invalide : X -> Y` du trigger SQL.
bool transitionLegale(StatutCommande de, StatutCommande vers) =>
    de == vers || de.transitionsLegales.contains(vers);

/// Étapes à franchir, dans l'ordre, pour aller de [de] à [vers] en restant
/// dans des transitions légales (« l'application ENCHAÎNE l'étape sautée » de
/// `parcours-commande.sql`). Vide si [de] == [vers].
///
/// Lève [ArgumentError] si [vers] n'est pas atteignable.
List<StatutCommande> cheminVers(StatutCommande de, StatutCommande vers) {
  if (de == vers) return const [];
  if (vers == StatutCommande.cancelled) {
    if (!de.transitionsLegales.contains(vers)) {
      throw ArgumentError(
          'Transition de statut invalide : ${de.valeurSql} -> ${vers.valeurSql}');
    }
    return const [StatutCommande.cancelled];
  }
  final chemin = <StatutCommande>[];
  var courant = de;
  while (courant != vers) {
    final suite = courant.suivant;
    if (suite == null || (suite.rang ?? 0) > (vers.rang ?? 0)) {
      throw ArgumentError(
          'Transition de statut invalide : ${de.valeurSql} -> ${vers.valeurSql}');
    }
    chemin.add(suite);
    courant = suite;
  }
  return chemin;
}

/// Parcours de commande réglable par restaurant (`parcours-commande.sql`).
/// Les trois interrupteurs sont indépendants : huit parcours possibles. Le
/// cycle en base ne change JAMAIS, seule l'interface enchaîne l'étape retirée.
class ParcoursCommande {
  const ParcoursCommande({
    this.sansConfirmationServeur = false,
    this.sansPreparation = false,
    this.sansPrete = false,
  });

  /// Les trois à `false` par défaut : le cycle complet.
  static const complet = ParcoursCommande();

  /// `restaurants.skip_server_confirmation`.
  final bool sansConfirmationServeur;

  /// `restaurants.skip_preparing_step`.
  final bool sansPreparation;

  /// `restaurants.skip_ready_step`.
  final bool sansPrete;

  /// L'étape suivante que ce restaurant fait poser À LA MAIN, ou `null` s'il
  /// n'en reste aucune avant l'encaissement. `vers` est l'état FINAL à
  /// atteindre : les étapes retirées sont franchies avec [cheminVers].
  ///
  /// Reprend `nextManualStep` du web. Une commande déjà `preparing` garde sa
  /// suite même si l'étape vient d'être retirée.
  ({StatutCommande vers, String libelle})? prochaineEtapeManuelle(
      StatutCommande statut) {
    final prete = sansPrete
        ? null
        : (vers: StatutCommande.served, libelle: 'Marquer prête');
    switch (statut) {
      case StatutCommande.confirmed:
        return sansPreparation
            ? prete
            : (
                vers: StatutCommande.preparing,
                libelle: 'Mettre en préparation'
              );
      case StatutCommande.preparing:
        return prete;
      default:
        return null;
    }
  }

  /// Reste-t-il seulement à encaisser ? Vrai dès qu'aucune étape manuelle ne
  /// précède plus le paiement, quel que soit le parcours.
  bool pretAEncaisser(StatutCommande statut) =>
      (statut == StatutCommande.confirmed ||
          statut == StatutCommande.preparing ||
          statut == StatutCommande.served) &&
      prochaineEtapeManuelle(statut) == null;
}
