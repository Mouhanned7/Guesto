// Objets échangés entre la caisse et ses appareils. Montants en MILLIMES
// entiers (jamais de décimaux), dates en ISO 8601 UTC.

int _i(Object? v, [int d = 0]) => v is int ? v : (v is num ? v.toInt() : d);
String _s(Object? v, [String d = '']) => v == null ? d : '$v';
bool _b(Object? v, [bool d = false]) => v is bool ? v : d;

class LanActeur {
  const LanActeur({required this.id, required this.nom, required this.role});
  final String id;
  final String nom;
  final String role;

  factory LanActeur.depuis(Map<String, Object?> j) => LanActeur(
      id: _s(j['id']), nom: _s(j['nom']), role: _s(j['role'], 'serveur'));
  Map<String, Object?> toJson() => {'id': id, 'nom': nom, 'role': role};
}

class LanCategorie {
  const LanCategorie({required this.id, required this.nom, this.couleur});
  final String id;
  final String nom;
  final int? couleur;

  factory LanCategorie.depuis(Map<String, Object?> j) => LanCategorie(
      id: _s(j['id']),
      nom: _s(j['nom']),
      couleur: j['couleur'] == null ? null : _i(j['couleur']));
}

class LanSupplement {
  const LanSupplement({required this.nom, required this.prix});
  final String nom;
  final int prix;
}

class LanProduit {
  const LanProduit({
    required this.id,
    required this.nom,
    required this.prix,
    this.categorieId,
    this.variantes = const [],
    this.supplements = const [],
  });
  final String id;
  final String nom;

  /// Prix effectif à cet instant (offre, happy hour), millimes.
  final int prix;
  final String? categorieId;
  final List<String> variantes;
  final List<LanSupplement> supplements;

  bool get aDesOptions => variantes.isNotEmpty || supplements.isNotEmpty;

  factory LanProduit.depuis(Map<String, Object?> j) => LanProduit(
        id: _s(j['id']),
        nom: _s(j['nom']),
        prix: _i(j['prix']),
        categorieId: j['categorieId'] as String?,
        variantes: [
          for (final v in (j['variantes'] as List<Object?>? ?? const [])) '$v'
        ],
        supplements: [
          for (final e in (j['supplements'] as List<Object?>? ?? const [])
              .cast<Map<String, Object?>>())
            LanSupplement(nom: _s(e['nom']), prix: _i(e['prix'])),
        ],
      );
}

class LanCarte {
  const LanCarte({required this.categories, required this.produits});
  final List<LanCategorie> categories;
  final List<LanProduit> produits;

  factory LanCarte.depuis(Map<String, Object?> j) => LanCarte(
        categories: [
          for (final c in (j['categories'] as List<Object?>)
              .cast<Map<String, Object?>>())
            LanCategorie.depuis(c)
        ],
        produits: [
          for (final p
              in (j['produits'] as List<Object?>).cast<Map<String, Object?>>())
            LanProduit.depuis(p)
        ],
      );
}

class LanTable {
  const LanTable(
      {required this.id,
      required this.label,
      required this.places,
      this.commandeId,
      this.numero,
      this.total,
      this.statut});
  final String id;
  final String label;
  final int places;

  /// Commande ouverte sur la table, s'il y en a une.
  final String? commandeId;
  final String? numero;
  final int? total;
  final String? statut;

  bool get occupee => commandeId != null;

  factory LanTable.depuis(Map<String, Object?> j) => LanTable(
        id: _s(j['id']),
        label: _s(j['label']),
        places: _i(j['places'], 2),
        commandeId: j['commandeId'] as String?,
        numero: j['numero'] as String?,
        total: j['total'] == null ? null : _i(j['total']),
        statut: j['statut'] as String?,
      );
}

class LanLigne {
  const LanLigne({
    required this.id,
    required this.nom,
    required this.quantite,
    required this.prixUnitaire,
    this.note,
    this.remise = 0,
    this.offert = false,
    this.rejetee = false,
    this.quantiteEnvoyee = 0,
    this.quantitePrete = 0,
    this.produitId,
    this.convive,
  });
  final String id;
  final String nom;
  final int quantite;
  final int prixUnitaire;
  final String? note;
  final int remise;
  final bool offert;
  final bool rejetee;
  final int quantiteEnvoyee;
  final int quantitePrete;
  final String? produitId;

  /// Nom du convive (instantané), ou null.
  final String? convive;

  int get total =>
      offert ? 0 : (prixUnitaire * quantite - remise).clamp(0, 1 << 40);

  factory LanLigne.depuis(Map<String, Object?> j) => LanLigne(
        id: _s(j['id']),
        nom: _s(j['nom']),
        quantite: _i(j['quantite'], 1),
        prixUnitaire: _i(j['prixUnitaire']),
        note: j['note'] as String?,
        remise: _i(j['remise']),
        offert: _b(j['offert']),
        rejetee: _b(j['rejetee']),
        quantiteEnvoyee: _i(j['quantiteEnvoyee']),
        quantitePrete: _i(j['quantitePrete']),
        produitId: j['produitId'] as String?,
        convive: j['convive'] as String?,
      );
}

class LanCommande {
  const LanCommande({
    required this.id,
    required this.numero,
    required this.tableId,
    required this.tableLabel,
    required this.statut,
    required this.total,
    required this.lignes,
    this.statutPaiement = 'unpaid',
    this.canal = 'sur_place',
    this.couverts = 1,
    this.prochaineEtape,
    this.serveurId,
    this.creeLe,
    this.soumisLe,
    this.confirmeLe,
  });
  final String id;
  final String numero;
  final String tableId;
  final String tableLabel;
  final String statut;
  final String statutPaiement;
  final String canal;
  final int couverts;
  final int total;
  final List<LanLigne> lignes;

  /// L'étape que ce restaurant fait poser à la main (selon son parcours), ou null.
  final LanEtape? prochaineEtape;

  /// Qui a pris la commande (id du personnel de la caisse), et quand.
  final String? serveurId;
  final DateTime? creeLe;
  final DateTime? soumisLe;
  final DateTime? confirmeLe;

  /// Numéro de ticket sans préfixe (`C-12` → 12), pour les écrans qui
  /// affichent « n° 12 ».
  int get numeroEntier =>
      int.tryParse(numero.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;

  factory LanCommande.depuis(Map<String, Object?> j) => LanCommande(
        id: _s(j['id']),
        numero: _s(j['numero']),
        tableId: _s(j['tableId']),
        tableLabel: _s(j['tableLabel']),
        statut: _s(j['statut']),
        statutPaiement: _s(j['statutPaiement'], 'unpaid'),
        canal: _s(j['canal'], 'sur_place'),
        couverts: _i(j['couverts'], 1),
        total: _i(j['total']),
        lignes: [
          for (final l in (j['lignes'] as List<Object?>? ?? const [])
              .cast<Map<String, Object?>>())
            LanLigne.depuis(l)
        ],
        prochaineEtape: j['prochaineEtape'] == null
            ? null
            : LanEtape.depuis(j['prochaineEtape']! as Map<String, Object?>),
        serveurId: j['serveurId'] as String?,
        creeLe: _date(j['creeLe']),
        soumisLe: _date(j['soumisLe']),
        confirmeLe: _date(j['confirmeLe']),
      );
}

class LanEtape {
  const LanEtape({required this.vers, required this.libelle});
  final String vers;
  final String libelle;
  factory LanEtape.depuis(Map<String, Object?> j) =>
      LanEtape(vers: _s(j['vers']), libelle: _s(j['libelle']));
}

/// Une ligne à préparer sur l'écran d'un poste (cuisine, bar…).
class LanBon {
  const LanBon({
    required this.commandeId,
    required this.numero,
    required this.tableLabel,
    required this.envoyeLe,
    required this.lignes,
    this.canal = 'sur_place',
  });
  final String commandeId;
  final String numero;
  final String tableLabel;
  final DateTime? envoyeLe;
  final List<LanLigne> lignes;

  /// `sur_place` · `a_emporter` · `livraison`.
  final String canal;

  factory LanBon.depuis(Map<String, Object?> j) => LanBon(
        commandeId: _s(j['commandeId']),
        numero: _s(j['numero']),
        tableLabel: _s(j['tableLabel']),
        envoyeLe: j['envoyeLe'] == null
            ? null
            : DateTime.tryParse('${j['envoyeLe']}'),
        lignes: [
          for (final l
              in (j['lignes'] as List<Object?>).cast<Map<String, Object?>>())
            LanLigne.depuis(l)
        ],
        canal: (j['canal'] as String?) ?? 'sur_place',
      );
}

class LanPoste {
  const LanPoste({required this.id, required this.nom});
  final String id;
  final String nom;
  factory LanPoste.depuis(Map<String, Object?> j) =>
      LanPoste(id: _s(j['id']), nom: _s(j['nom']));
}

/// Événement poussé par la caisse (WebSocket).
class LanEvenement {
  const LanEvenement(
      {required this.type, this.titre, this.corps, this.commandeId, this.son});

  /// `salle` (quelque chose a changé : recharger), `notification`.
  final String type;
  final String? titre;
  final String? corps;
  final String? commandeId;

  /// Son à jouer : `commande_a_confirmer`, `pret`, `appel_paiement`, `message`.
  final String? son;

  factory LanEvenement.depuis(Map<String, Object?> j) => LanEvenement(
        type: _s(j['type']),
        titre: j['titre'] as String?,
        corps: j['corps'] as String?,
        commandeId: j['commandeId'] as String?,
        son: j['son'] as String?,
      );
}

/// Erreur renvoyée par la caisse. [droit] : un responsable doit valider (PIN).
class ErreurLan implements Exception {
  const ErreurLan(this.message, {this.statut = 0, this.droit = false});
  final String message;
  final int statut;
  final bool droit;

  bool get nonAutorise => statut == 401;

  @override
  String toString() => message;
}

DateTime? _date(Object? v) => v == null ? null : DateTime.tryParse('$v');

/// Restaurant de la caisse et son PARCOURS de commande (étapes retirées).
class LanRestaurant {
  const LanRestaurant({
    required this.nom,
    this.sansConfirmationServeur = false,
    this.sansPreparation = false,
    this.sansPrete = false,
  });
  final String nom;
  final bool sansConfirmationServeur;
  final bool sansPreparation;
  final bool sansPrete;
  factory LanRestaurant.depuis(Map<String, Object?> j) => LanRestaurant(
        nom: _s(j['nom'], 'Restaurant'),
        sansConfirmationServeur: _b(j['sansConfirmationServeur']),
        sansPreparation: _b(j['sansPreparation']),
        sansPrete: _b(j['sansPrete']),
      );
}

/// Une commande ENCAISSÉE (historique des tables, chiffre du serveur).
class LanEncaissee {
  const LanEncaissee({
    required this.id,
    required this.tableId,
    required this.tableLabel,
    required this.total,
    required this.payeLe,
  });
  final String id;
  final String tableId;
  final String tableLabel;
  final int total;
  final DateTime payeLe;
  factory LanEncaissee.depuis(Map<String, Object?> j) => LanEncaissee(
        id: _s(j['id']),
        tableId: _s(j['tableId']),
        tableLabel: _s(j['tableLabel']),
        total: _i(j['total']),
        payeLe: _date(j['payeLe']) ?? DateTime.now(),
      );
}

/// Un plat en rupture.
class LanRupture {
  const LanRupture(
      {required this.id, required this.nom, required this.categorie});
  final String id;
  final String nom;
  final String categorie;
  factory LanRupture.depuis(Map<String, Object?> j) => LanRupture(
        id: _s(j['id']),
        nom: _s(j['nom']),
        categorie: _s(j['categorie']),
      );
}
