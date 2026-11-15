/// Gardes et décisions des gestes de caisse.
///
/// Chaque fonction reprend la LOGIQUE d'une fonction SQL (ce qu'elle accepte,
/// ce qu'elle refuse, avec quel message) sans toucher à la base : c'est la
/// couche de stockage (étape 2) qui lit l'état, appelle ces fonctions, puis
/// écrit le résultat dans UNE transaction.
///
/// Les droits (`_peut_geste_caisse` : owner OU serveur actif OU admin) ne sont
/// pas ici : ils dépendent de l'identité, pas du montant (trouvaille n° 13).
library;

import 'erreurs.dart';
import 'money.dart';
import 'statut_commande.dart';

// ── Note close ──────────────────────────────────────────────────────────────

/// `v_statut in ('paid', 'cancelled')` des gestes sur les lignes.
void exigerNoteOuverte(
  StatutCommande statut, {
  String message = 'Cette note est close : ses lignes ne changent plus.',
}) {
  if (statut.estClose) throw RegleCaisseException(message);
}

// ── Remises ─────────────────────────────────────────────────────────────────

/// Valeur d'une remise (`remise_ligne` et `remise_commande`).
///
/// [base] = brut de la ligne (`remise_ligne`) ou somme des lignes après
/// remises de ligne et offerts (`remise_commande`). Le POURCENTAGE
/// ([pourcentCentiemes], 10,00 % = 1000) l'emporte sur [montant]. La remise
/// est plafonnée à [base] SANS erreur.
int calculerRemise({required int base, int? montant, int? pourcentCentiemes}) {
  int remise;
  if (pourcentCentiemes != null) {
    if (pourcentCentiemes < 0 || pourcentCentiemes > 10000) {
      throw const RegleCaisseException(
          'Le pourcentage doit être compris entre 0 et 100.');
    }
    remise = pourcentDe(base, pourcentCentiemes);
  } else {
    remise = montant ?? 0;
  }
  if (remise < 0) {
    throw const RegleCaisseException('Une remise ne peut pas être négative.');
  }
  return remise > base ? base : remise;
}

/// Motif d'annulation d'une ligne (`annuler_ligne`) : obligatoire, nettoyé.
String exigerMotifAnnulationLigne(String? motif) {
  final m = motif?.trim() ?? '';
  if (m.isEmpty) {
    throw const RegleCaisseException("Le motif d'annulation est obligatoire.");
  }
  return m;
}

/// Motif d'annulation d'un règlement (`annuler_encaissement`).
String exigerMotifAnnulationReglement(String? motif) {
  final m = motif?.trim() ?? '';
  if (m.isEmpty) {
    throw const RegleCaisseException(
        'Le motif est obligatoire pour annuler un règlement.');
  }
  return m;
}

// ── Lignes ──────────────────────────────────────────────────────────────────

/// Quantité d'un ajout (`caisse_ajouter_article`) : `greatest(qté, 1)`.
int quantiteAjout(int? quantite) => (quantite ?? 1) < 1 ? 1 : (quantite ?? 1);

/// Nouvelle quantité d'une ligne (`caisse_changer_quantite`) : au moins 1 ; pour
/// retirer un plat il faut l'annuler, avec un motif.
int exigerQuantiteValide(int? quantite) {
  if (quantite == null || quantite < 1) {
    throw const RegleCaisseException(
        'Pour retirer un plat, utilisez « Annuler la ligne » — un motif est obligatoire.');
  }
  return quantite;
}

/// Note d'une ligne, normalisée comme `nullif(btrim(note), '')`.
String? normaliserNote(String? note) {
  final n = note?.trim() ?? '';
  return n.isEmpty ? null : n;
}

/// Deux ajouts fusionnent s'ils ont même produit, même note normalisée et même
/// prix unitaire (deux cafés à deux tarifs ne fusionnent pas), et que la ligne
/// existante n'est pas rejetée.
bool lignesFusionnables({
  required String produitA,
  required String? noteA,
  required int prixA,
  required String produitB,
  required String? noteB,
  required int prixB,
}) =>
    produitA == produitB &&
    normaliserNote(noteA) == normaliserNote(noteB) &&
    prixA == prixB;

// ── Encaissement ────────────────────────────────────────────────────────────

enum StatutPaiement {
  unpaid('unpaid'),
  partial('partial'),
  paid('paid');

  const StatutPaiement(this.valeurSql);
  final String valeurSql;
}

/// `montant_restant` : `max(total − Σ règlements succeeded, 0)`. Ne passer que
/// les règlements `succeeded` (ni `refunded`, ni `failed`).
int montantRestant(int total, Iterable<int> reglementsReussis) {
  final r = total - reglementsReussis.fold<int>(0, (s, m) => s + m);
  return r < 0 ? 0 : r;
}

/// Ce que doit écrire un encaissement accepté.
class DecisionEncaissement {
  const DecisionEncaissement({
    required this.montant,
    required this.pourboire,
    required this.restantApres,
    required this.statutPaiement,
    this.nouveauStatut,
  });

  /// Montant enregistré dans `payments.amount` (hors pourboire).
  final int montant;
  final int pourboire;
  final int restantApres;
  final StatutPaiement statutPaiement;

  /// `paid` si la note est soldée ET la commande déjà servie ; sinon `null`.
  final StatutCommande? nouveauStatut;
}

/// `encaisser` (version à 8 paramètres, `pourboires.sql:48`).
///
/// Ordre des contrôles, identique au SQL : commande annulée → note déjà
/// réglée → montant > 0 → montant ≤ restant. Le montant par défaut est le
/// restant. Le pourboire (jamais négatif) ne réduit pas le restant : un
/// surplus se saisit en pourboire. Une note soldée sur une commande `served`
/// la fait passer `paid` ; sur une autre, seul `payment_status` change.
DecisionEncaissement decideEncaissement({
  required StatutCommande statut,
  required int restantAvant,
  int? montantDemande,
  int pourboire = 0,
}) {
  if (statut == StatutCommande.cancelled) {
    throw const RegleCaisseException('Cette commande est annulée.');
  }
  if (restantAvant <= 0) {
    throw const RegleCaisseException('Cette note est déjà réglée.');
  }
  final montant = montantDemande ?? restantAvant;
  final pb = pourboire < 0 ? 0 : pourboire;
  if (montant <= 0) {
    throw const RegleCaisseException('Le montant doit être supérieur à zéro.');
  }
  if (montant > restantAvant) {
    throw RegleCaisseException(
        'Le montant dépasse ce qui reste dû (${formaterMillimes(restantAvant)} DT). '
        'Un surplus se saisit en pourboire.');
  }
  final restant = restantAvant - montant;
  if (restant <= 0) {
    return DecisionEncaissement(
      montant: montant,
      pourboire: pb,
      restantApres: 0,
      statutPaiement: StatutPaiement.paid,
      nouveauStatut:
          statut == StatutCommande.served ? StatutCommande.paid : null,
    );
  }
  return DecisionEncaissement(
    montant: montant,
    pourboire: pb,
    restantApres: restant,
    statutPaiement: StatutPaiement.partial,
  );
}

/// `payment_status` après l'annulation d'un règlement
/// (`annuler_encaissement`) : soldé, partiel ou impayé.
///
/// ⚠️ Comme le SQL, ne touche pas au statut de la commande : une commande déjà
/// `paid` le reste (trouvaille n° 4).
StatutPaiement statutPaiementApresAnnulation(
    {required int restant, required int total}) {
  if (restant <= 0) return StatutPaiement.paid;
  if (restant < total) return StatutPaiement.partial;
  return StatutPaiement.unpaid;
}

// ── Canal de vente ──────────────────────────────────────────────────────────

enum CanalVente {
  surPlace('sur_place'),
  aEmporter('a_emporter'),
  livraison('livraison');

  const CanalVente(this.valeurSql);
  final String valeurSql;

  static CanalVente depuisSql(String valeur) => CanalVente.values.firstWhere(
        (c) => c.valeurSql == valeur,
        orElse: () => throw RegleCaisseException('Canal inconnu : $valeur'),
      );
}

class ReglageCanal {
  const ReglageCanal(
      {required this.canal, required this.adresse, required this.frais});
  final CanalVente canal;

  /// Adresse nettoyée ; `null` hors livraison.
  final String? adresse;

  /// Frais facturés ; 0 hors livraison.
  final int frais;
}

/// `definir_canal` (`canaux-de-vente.sql:123`). Une livraison exige une
/// adresse. Frais : le paramètre s'il est fourni (un 0 explicite gagne), sinon
/// le défaut du restaurant ; toujours 0 hors livraison.
ReglageCanal reglerCanal({
  required String canal,
  String? adresse,
  int? frais,
  int fraisParDefaut = 0,
}) {
  final c = CanalVente.depuisSql(canal);
  final adr = adresse?.trim() ?? '';
  if (c == CanalVente.livraison && adr.isEmpty) {
    throw const RegleCaisseException('Une livraison demande une adresse.');
  }
  final livraison = c == CanalVente.livraison;
  return ReglageCanal(
    canal: c,
    adresse: livraison ? adr : null,
    frais: livraison ? (frais ?? fraisParDefaut) : 0,
  );
}

// ── PIN ─────────────────────────────────────────────────────────────────────

/// `definir_pin_serveur` : exactement quatre chiffres.
void exigerFormatPin(String pin) {
  if (!RegExp(r'^[0-9]{4}$').hasMatch(pin)) {
    throw const RegleCaisseException(
        'Le code doit contenir exactement quatre chiffres.');
  }
}

// ── Session de caisse ───────────────────────────────────────────────────────

/// `caisse_cloturer` : une session déjà fermée ne se referme pas.
void exigerSessionOuverte({required bool fermee, int? numeroZ}) {
  if (fermee) {
    throw RegleCaisseException(
        'Cette session est déjà clôturée (Z n°$numeroZ).');
  }
}
