/// Résultat chiffré d'une session de caisse (rapport X ou Z).
///
/// Port du calcul de `caisse_rapport` (version `pourboires.sql:189`). La
/// SÉLECTION des commandes et des règlements de la fenêtre [ouverture ;
/// fermeture] se fait dans la couche base de données (étape 2) ; ce fichier ne
/// porte que l'arithmétique.
class RapportCaisse {
  const RapportCaisse({
    required this.fondInitial,
    required this.especes,
    required this.autres,
    required this.pourboiresEspeces,
    required this.pourboiresAutres,
    required this.entrees,
    required this.sorties,
    this.especesComptees,
    this.remboursementsEspeces = 0,
    this.remboursementsAutres = 0,
  });

  final int fondInitial;

  /// Règlements `succeeded` en espèces / autres moyens, pourboires exclus.
  final int especes;
  final int autres;
  final int pourboiresEspeces;
  final int pourboiresAutres;

  /// Mouvements d'espèces hors vente (`caisse_mouvements`).
  final int entrees;
  final int sorties;

  /// Remboursements de notes déjà payées, sortis du tiroir (espèces) ou rendus
  /// par un autre moyen. Ils DIMINUENT le chiffre d'affaires du jour.
  final int remboursementsEspeces;
  final int remboursementsAutres;

  int get remboursementsTotal => remboursementsEspeces + remboursementsAutres;

  /// Saisie à la clôture ; `null` tant que rien n'est compté (rapport X).
  final int? especesComptees;

  int get pourboiresTotal => pourboiresEspeces + pourboiresAutres;

  /// Ce que le tiroir doit contenir : fond + espèces + pourboires espèces +
  /// entrées − sorties − remboursements en espèces. Les moyens non espèces n'y entrent pas.
  int get especesAttendues =>
      fondInitial +
      especes +
      pourboiresEspeces +
      entrees -
      sorties -
      remboursementsEspeces;

  /// Compté − attendu ; `null` (et non 0) tant que rien n'est compté.
  int? get ecart =>
      especesComptees == null ? null : especesComptees! - especesAttendues;

  /// Rapport X (photographie en cours de service) : rien n'est compté.
  bool get estX => especesComptees == null;
}

/// Numéro du prochain Z : `max(numero_z) + 1` PAR restaurant
/// (`caisse_cloturer`, `caisse-sessions.sql:238`).
int prochainNumeroZ(Iterable<int?> numerosExistants) =>
    numerosExistants.fold<int>(0, (m, n) => (n ?? 0) > m ? (n ?? 0) : m) + 1;
