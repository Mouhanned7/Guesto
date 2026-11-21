import 'erreurs.dart';

/// Rôles de la caisse. Le cloud ne connaît que `owner` et `serveur` (profils) :
/// `caissier` et `manager` se définissent sur la caisse.
enum RoleCaisse {
  serveur('serveur', 'Serveur'),
  caissier('caissier', 'Caissier'),
  manager('manager', 'Responsable de salle'),
  owner('owner', 'Propriétaire');

  const RoleCaisse(this.valeur, this.libelle);
  final String valeur;
  final String libelle;

  /// Un rôle inconnu n'a que les droits les plus faibles.
  static RoleCaisse depuis(String? v) => RoleCaisse.values
      .firstWhere((r) => r.valeur == v, orElse: () => RoleCaisse.serveur);

  bool get estResponsable => this == manager || this == owner;
}

/// Les actes qui demandent un droit.
enum ActionCaisse {
  prendreCommande('prendre une commande'),
  envoyerEnCuisine('envoyer en cuisine'),
  imprimerAddition('imprimer l\'addition'),
  transfererTable('déplacer une commande'),
  regrouperTables('regrouper des tables'),
  encaisser('encaisser'),
  partagerNote('partager la note'),
  remiseLigne('accorder une remise'),
  offrirLigne('offrir un plat'),
  annulerLigneAvantEnvoi('annuler une ligne'),
  annulerLigneApresEnvoi('annuler un plat déjà envoyé en cuisine'),
  annulerReglement('annuler un règlement'),
  rembourser('rembourser une note payée'),
  ouvrirTiroir('ouvrir le tiroir sans vente'),
  rapportX('lire le rapport X'),
  mouvementEspeces('saisir un mouvement d\'espèces'),
  cloturerZ('clôturer la caisse'),
  marquerRupture('marquer un plat en rupture'),
  gererStock('gérer le stock'),
  gererMenu('modifier la carte'),
  gererPersonnel('gérer le personnel'),
  configurer('configurer la caisse'),
  consulterRapports('consulter les rapports'),
  reimprimerTicket('réimprimer un ticket');

  const ActionCaisse(this.libelle);
  final String libelle;
}

/// Grille des droits par rôle. Plus un acte est sensible (argent, trace, perte),
/// plus il monte dans la hiérarchie : c'est ce qui rend le journal nominatif
/// utile (« qui a remisé ? »).
const _grille = <ActionCaisse, RoleCaisse>{
  ActionCaisse.prendreCommande: RoleCaisse.serveur,
  ActionCaisse.envoyerEnCuisine: RoleCaisse.serveur,
  ActionCaisse.imprimerAddition: RoleCaisse.serveur,
  ActionCaisse.transfererTable: RoleCaisse.serveur,
  ActionCaisse.annulerLigneAvantEnvoi: RoleCaisse.serveur,
  ActionCaisse.regrouperTables: RoleCaisse.caissier,
  ActionCaisse.encaisser: RoleCaisse.caissier,
  ActionCaisse.partagerNote: RoleCaisse.caissier,
  ActionCaisse.remiseLigne:
      RoleCaisse.caissier, // jusqu'à [seuilRemiseCaissier]
  ActionCaisse.rapportX: RoleCaisse.caissier,
  ActionCaisse.mouvementEspeces: RoleCaisse.caissier,
  ActionCaisse.reimprimerTicket: RoleCaisse.caissier,
  // Comme dans la plupart des caisses (« 86 » d'un plat) et comme l'App
  // Serveur en ligne : c'est le serveur qui apprend la rupture au passe.
  ActionCaisse.marquerRupture: RoleCaisse.serveur,
  ActionCaisse.offrirLigne: RoleCaisse.manager,
  ActionCaisse.annulerLigneApresEnvoi: RoleCaisse.manager,
  ActionCaisse.annulerReglement: RoleCaisse.manager,
  ActionCaisse.rembourser: RoleCaisse.manager,
  ActionCaisse.ouvrirTiroir: RoleCaisse.manager,
  ActionCaisse.cloturerZ: RoleCaisse.manager,
  ActionCaisse.gererStock: RoleCaisse.manager,
  ActionCaisse.gererMenu: RoleCaisse.manager,
  ActionCaisse.consulterRapports: RoleCaisse.manager,
  ActionCaisse.configurer: RoleCaisse.owner,
  ActionCaisse.gererPersonnel: RoleCaisse.owner,
};

/// Un caissier peut accorder jusqu'à 10 % sans autorisation (en centièmes de
/// pour cent). Au-delà, un responsable doit valider avec son PIN.
const seuilRemiseCaissierCentiemes = 1000;

RoleCaisse roleMinimum(ActionCaisse a) => _grille[a]!;

bool peut(RoleCaisse role, ActionCaisse action) =>
    role.index >= roleMinimum(action).index;

/// Vérifie qu'un acte est permis. [autorisePar] est le responsable qui a saisi
/// son PIN pour couvrir cet acte précis (autorisation ponctuelle, jamais
/// durable). Un acteur `null` est le « compte du restaurant » (aucun PIN) : il
/// garde tous les droits, comme dans le SQL d'origine.
void exigerDroit(RoleCaisse? role, ActionCaisse action,
    {RoleCaisse? autorisePar}) {
  if (role == null) return;
  if (peut(role, action)) return;
  if (autorisePar != null && peut(autorisePar, action)) return;
  throw DroitInsuffisant(action);
}

/// Refus de droit : l'interface propose alors la saisie du PIN d'un
/// responsable.
class DroitInsuffisant extends RegleCaisseException {
  DroitInsuffisant(this.action)
      : super(
            'Droit insuffisant : ${action.libelle}. Un responsable doit valider avec son code.');
  final ActionCaisse action;
}

/// Une remise de ligne ou de note demande-t-elle l'autorisation d'un
/// responsable ? (caissier au-delà du seuil ; serveur toujours.)
bool remiseDemandeAutorisation(RoleCaisse? role, int pourcentCentiemes) {
  if (role == null) return false;
  if (!peut(role, ActionCaisse.remiseLigne)) return true;
  if (role.estResponsable) return false;
  return pourcentCentiemes > seuilRemiseCaissierCentiemes;
}
