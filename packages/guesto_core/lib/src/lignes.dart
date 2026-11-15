import 'money.dart';

/// Une ligne de commande, telle que les fonctions SQL la lisent.
///
/// `remise` est la remise en VALEUR sur cette ligne, déjà multipliée par la
/// quantité (`order_items.remise_montant`). `rejetee` correspond à
/// `item_status = 'rejected'`.
class LigneCommande {
  const LigneCommande({
    required this.prixUnitaire,
    required this.quantite,
    this.remise = 0,
    this.offerte = false,
    this.rejetee = false,
    this.tauxTvaCentiemes = 1900,
    this.convive,
  });

  final int prixUnitaire;
  final int quantite;
  final int remise;
  final bool offerte;
  final bool rejetee;

  /// Taux figé à l'ajout (`order_items.tva_taux`), en centièmes de pour cent.
  final int tauxTvaCentiemes;

  /// Nom du convive (`order_participants.display_name`) ; `null` = sans convive.
  final String? convive;

  int get brut => prixUnitaire * quantite;

  /// Ce que vaut la ligne après remise et « offert » :
  /// `greatest(pu × qté − remise, 0)`, ou 0 si offerte.
  int get net => offerte ? 0 : _max0(brut - remise);
}

int _max0(int v) => v < 0 ? 0 : v;

/// `recalculer_total_commande` (version `canaux-de-vente.sql:82`) :
///
///     max(Σ lignes − remise de note, 0) + frais de livraison
///
/// Les lignes rejetées sont ignorées ; le plancher à 0 s'applique AVANT
/// l'ajout des frais.
int totalCommande(
  Iterable<LigneCommande> lignes, {
  int remiseCommande = 0,
  int fraisLivraison = 0,
}) {
  final somme =
      lignes.where((l) => !l.rejetee).fold<int>(0, (s, l) => s + l.net);
  return _max0(somme - remiseCommande) + fraisLivraison;
}

/// Somme des lignes retenues, avant remise de note (la base des remises de
/// note et des répartitions).
int sommeLignes(Iterable<LigneCommande> lignes) =>
    lignes.where((l) => !l.rejetee).fold<int>(0, (s, l) => s + l.net);

/// Part de la remise de note qui revient à un sous-total [part] sur
/// [sommeTotale] : `part − remise × part / somme`, arrondi au millime.
/// Facteur commun de la TVA et de la répartition par convive.
int partApresRemise(int part, int sommeTotale, int remiseCommande) =>
    sommeTotale > 0
        ? divRound(part * (sommeTotale - remiseCommande), sommeTotale)
        : 0;

/// Remise d'une ligne après un changement de quantité : elle suit la
/// quantité (une remise de 2,500 sur 3 articles devient 1,667 sur 2), au lieu
/// de rester fixe et de pouvoir dépasser le brut.
int remiseApresChangementQuantite(
    int remise, int ancienneQuantite, int nouvelleQuantite) {
  if (ancienneQuantite <= 0 || remise <= 0) return 0;
  return divRound(remise * nouvelleQuantite, ancienneQuantite);
}
