import 'package:guesto_core/guesto_core.dart';

import '../data/base.dart';

/// Millimes → texte décimal du cloud (`numeric(10,3)`) : `16500` → `16.500`.
/// Jamais de `double` : le texte part tel quel dans le JSON.
String montantCloud(int millimes) => formaterMillimes(millimes);

/// Centièmes de pour cent → `numeric(5,2)` : `1900` → `19.00`.
String tauxCloud(int centiemes) =>
    '${centiemes ~/ 100}.${(centiemes % 100).toString().padLeft(2, '0')}';

String? _iso(DateTime? d) => d?.toUtc().toIso8601String();

/// Une commande COMPLÈTE (commande + lignes + règlements) : c'est l'unité
/// d'envoi. Envoyer la commande entière à chaque fois rend l'envoi idempotent
/// et indépendant de l'ordre des changements locaux.
Map<String, Object?> commandeVersCloud(
  Commande o,
  List<LigneCommandeLocale> lignes,
  List<Reglement> reglements,
) => {
  'order': {
    'id': o.id,
    'table_id': o.tableId,
    'server_id': o.serveurId,
    'status': o.statut,
    'payment_status': o.statutPaiement,
    'guest_count': o.couverts,
    'canal': o.canal,
    'remise_montant': montantCloud(o.remiseMontant),
    'remise_motif': o.remiseMotif,
    'frais_livraison': montantCloud(o.fraisLivraison),
    'adresse_livraison': o.adresseLivraison,
    'numero_caisse': o.numero,
    'created_at': _iso(o.creeLe),
    'submitted_at': _iso(o.soumisLe),
    'confirmed_at': _iso(o.confirmeLe),
    'preparing_at': _iso(o.preparationLe),
    'served_at': _iso(o.serviLe),
    'paid_at': _iso(o.payeLe),
    'cancelled_at': _iso(o.annuleLe),
  },
  'items': [
    for (final l in lignes)
      {
        'id': l.id,
        'product_id': l.produitId,
        'product_name': l.nom,
        'unit_price': montantCloud(l.prixUnitaire),
        'qty': l.quantite,
        'note': l.note,
        'remise_montant': montantCloud(l.remise),
        'offert': l.offert,
        'item_status': l.rejetee ? 'rejected' : 'accepted',
        'annule_motif': l.motifAnnulation,
        'tva_taux': tauxCloud(l.tauxTva),
        'convive': l.convive,
        'created_at': _iso(l.creeLe),
      },
  ],
  'payments': [
    for (final p in reglements)
      {
        'id': p.id,
        'provider': p.moyen,
        'state': p.etat,
        'amount': montantCloud(p.montant),
        'pourboire': montantCloud(p.pourboire),
        'encaisse_par': p.encaisseParId,
        'nom_encaisseur': p.nomEncaisseur,
        'note': p.note,
        'created_at': _iso(p.creeLe),
      },
  ],
};

Map<String, Object?> sessionVersCloud(
  SessionCaisse s,
  Map<String, Object?>? rapportFige,
) => {
  'numero_z': s.numeroZ,
  'ouverte_le': _iso(s.ouverteLe),
  'ouverte_par': s.ouvertePar,
  'fond_initial': montantCloud(s.fondInitial),
  'fermee_le': _iso(s.fermeeLe),
  'fermee_par': s.fermeePar,
  'especes_comptees': s.especesComptees == null
      ? null
      : montantCloud(s.especesComptees!),
  'note': s.note,
  // Les totaux du Z figé, en millimes → texte décimal.
  'rapport': rapportFige == null ? null : rapportCloud(rapportFige),
};

/// Le Z figé local (millimes entiers) → forme du cloud (montants décimaux).
Map<String, Object?> rapportCloud(Map<String, Object?> r) => {
  'total_ventes': montantCloud(r['totalVentes']! as int),
  'total_especes': montantCloud(r['especes']! as int),
  'total_autres': montantCloud(r['autres']! as int),
  'nb_commandes': r['nbCommandes'],
  'pourboires_especes': montantCloud(r['pourboiresEspeces']! as int),
  'pourboires_autres': montantCloud(r['pourboiresAutres']! as int),
  'remboursements_especes': montantCloud((r['remboursementsEspeces'] as int?) ?? 0),
  'remboursements_autres': montantCloud((r['remboursementsAutres'] as int?) ?? 0),
  'entrees': montantCloud(r['entrees']! as int),
  'sorties': montantCloud(r['sorties']! as int),
  'fond_initial': montantCloud(r['fondInitial']! as int),
  'especes_comptees': r['especesComptees'] == null
      ? null
      : montantCloud(r['especesComptees']! as int),
  'numero_z': r['numeroZ'],
  'ventilation_tva': [
    for (final v in (r['tva']! as List<Object?>).cast<Map<String, Object?>>())
      {
        'taux': tauxCloud(v['taux']! as int),
        'base_ht': montantCloud(v['base']! as int),
        'tva': montantCloud(v['tva']! as int),
        'ttc': montantCloud(v['ttc']! as int),
      },
  ],
};

Map<String, Object?> mouvementVersCloud(MouvementCaisse m) => {
  'session_id': m.sessionId,
  'sens': m.sens,
  'montant': montantCloud(m.montant),
  'motif': m.motif,
  'created_at': _iso(m.creeLe),
};

Map<String, Object?> operationVersCloud(OperationCaisse o) => {
  'session_id': o.sessionId,
  'type': o.type,
  'server_id': o.serveurId,
  'nom_affiche': o.nomAffiche,
  'order_id': o.commandeId,
  'montant': o.montant == null ? null : montantCloud(o.montant!),
  'motif': o.motif,
  'created_at': _iso(o.creeLe),
};

Map<String, Object?> remboursementVersCloud(RemboursementLocal r) => {
      'commande_id': r.commandeId,
      'montant': montantCloud(r.montant),
      'moyen': r.moyen,
      'motif': r.motif,
      'acteur_id': r.acteurId,
      'nom_acteur': r.nomActeur,
      'session_id': r.sessionId,
      'created_at': _iso(r.creeLe),
    };
