import 'package:guesto_core/guesto_core.dart';

import '../data/base.dart';
import '../data/catalogue.dart';
import '../data/depot_base.dart';
import '../data/session_depot.dart';
import 'document.dart';

/// `15/11/2026 11:05`, à l'heure MURALE du restaurant.
String formaterDateHeure(DateTime utc, String fuseau) {
  final l = utc.toUtc().add(decalageFuseau(fuseau));
  String d2(int n) => n.toString().padLeft(2, '0');
  return '${d2(l.day)}/${d2(l.month)}/${l.year} ${d2(l.hour)}:${d2(l.minute)}';
}

String _taux(int centiemes) {
  final entier = centiemes ~/ 100;
  final frac = centiemes % 100;
  return frac == 0 ? '$entier' : '$entier,${frac.toString().padLeft(2, '0')}';
}

/// BON DE CUISINE / BAR : ce que le poste doit préparer, en gros. Une ligne par
/// plat, quantité en tête, la note du client dessous. Imprimé en un seul
/// bloc : l'imprimante coupe après.
DocumentImp bonDeStation({
  required String station,
  required Commande commande,
  required String tableLabel,
  required List<({String nom, int quantite, String? note})> lignes,
  required String fuseau,
  required DateTime maintenant,
  String? serveur,
  bool reimpression = false,
}) {
  final d = DocumentImp()
    ..centre(station.toUpperCase(), gras: true, grand: true)
    ..separateur()
    ..colonnes('Table $tableLabel', 'N° ${numeroAffiche(commande)}', gras: true)
    ..texte(formaterDateHeure(maintenant, fuseau));
  if (commande.canal != 'sur_place') {
    d.texte(
      commande.canal == 'livraison' ? 'LIVRAISON' : 'A EMPORTER',
      gras: true,
    );
  }
  if (serveur != null) d.texte('Serveur : $serveur');
  if (reimpression) d.texte('*** DUPLICATA ***', gras: true);
  d.separateur();
  for (final l in lignes) {
    d.texte('${l.quantite} x ${l.nom}', gras: true, grand: true);
    final n = l.note;
    if (n != null && n.isNotEmpty) d.texte('   >> $n', gras: true);
  }
  return d..separateur();
}

/// ADDITION PROFORMA. Voie B du plan : ce ticket n'est PAS fiscal. Le ticket
/// fiscal sort de la caisse homologuée du restaurant ; ici, la mention est
/// imprimée en toutes lettres pour qu'aucun client ne le prenne pour une
/// facture.
DocumentImp additionProforma({
  required RestaurantLocal? restaurant,
  required Commande commande,
  required String tableLabel,
  required List<LigneCommandeLocale> lignes,
  required List<VentilationTva> tva,
  required int dejaRegle,
  required String fuseau,
  required DateTime maintenant,
  String? serveur,
  bool duplicata = false,
}) {
  final d = DocumentImp()
    ..centre(restaurant?.nom ?? 'Restaurant', gras: true, grand: true)
    ..centre('ADDITION', gras: true)
    ..centre('TICKET NON FISCAL', gras: true)
    ..separateur()
    ..colonnes('Table $tableLabel', 'N° ${numeroAffiche(commande)}')
    ..texte(formaterDateHeure(maintenant, fuseau));
  if (serveur != null) d.texte('Serveur : $serveur');
  if (duplicata) d.centre('*** DUPLICATA ***', gras: true);
  d.separateur();

  for (final l in lignes.where((l) => !l.rejetee)) {
    final net = LigneCommande(
      prixUnitaire: l.prixUnitaire,
      quantite: l.quantite,
      remise: l.remise,
      offerte: l.offert,
    ).net;
    d.colonnes('${l.quantite} x ${l.nom}', formaterMillimes(net));
    if (l.offert) {
      d.texte('   (offert)');
    } else if (l.remise > 0) {
      d.texte('   remise -${formaterMillimes(l.remise)}');
    }
    final n = l.note;
    if (n != null && n.isNotEmpty) d.texte('   $n');
  }

  d.separateur();
  if (commande.remiseMontant > 0) {
    d.colonnes('Remise', '-${formaterMillimes(commande.remiseMontant)}');
  }
  if (commande.fraisLivraison > 0) {
    d.colonnes('Livraison', formaterMillimes(commande.fraisLivraison));
  }
  d.colonnes(
    'TOTAL TTC',
    '${formaterMillimes(commande.total)} DT',
    gras: true,
    grand: true,
  );
  if (dejaRegle > 0) {
    d.colonnes('Déjà réglé', formaterMillimes(dejaRegle));
    d.colonnes(
      'Reste à payer',
      formaterMillimes(
        commande.total - dejaRegle < 0 ? 0 : commande.total - dejaRegle,
      ),
      gras: true,
    );
  }

  if (tva.isNotEmpty) {
    d.separateur();
    d.texte('TVA', gras: true);
    for (final v in tva) {
      d.colonnes(
        '${_taux(v.tauxCentiemes)} %  HT ${formaterMillimes(v.baseHt)}',
        'TVA ${formaterMillimes(v.montantTva)}',
      );
    }
  }

  return d
    ..separateur()
    ..centre("Ce ticket n'est pas une facture")
    ..centre("et n'a aucune valeur fiscale.")
    ..centre('Merci de votre visite !');
}

/// Rapport X (en cours, rien n'est clôturé) ou Z (clôture, figé).
DocumentImp rapportDeCaisse({
  required String restaurant,
  required RapportSession rapport,
  required String fuseau,
  String? imprimePar,
  DateTime? maintenant,
}) {
  final c = rapport.caisse;
  final titre = rapport.estCloture
      ? 'RAPPORT Z N°${rapport.numeroZ}'
      : 'RAPPORT X';
  final d = DocumentImp()
    ..centre(restaurant, gras: true)
    ..centre(titre, gras: true, grand: true)
    ..centre(
      rapport.estCloture
          ? 'CLÔTURE DE CAISSE'
          : 'En cours de service — non clôturé',
    )
    ..separateur()
    ..colonnes('Ouverte', formaterDateHeure(rapport.ouverteLe, fuseau))
    ..colonnes(
      rapport.estCloture ? 'Fermée' : 'Édité',
      formaterDateHeure(
        rapport.fermeeLe ?? maintenant ?? rapport.ouverteLe,
        fuseau,
      ),
    )
    ..separateur()
    ..colonnes('Commandes payées', '${rapport.nbCommandes}')
    ..colonnes(
      'Chiffre d\'affaires',
      formaterMillimes(rapport.totalVentes),
      gras: true,
    )
    ..saut()
    ..texte('Règlements', gras: true)
    ..colonnes('  Espèces', formaterMillimes(c.especes))
    ..colonnes('  Autres moyens', formaterMillimes(c.autres))
    ..colonnes('Pourboires espèces', formaterMillimes(c.pourboiresEspeces))
    ..colonnes('Pourboires autres', formaterMillimes(c.pourboiresAutres))
    ..saut()
    ..texte('Tiroir', gras: true)
    ..colonnes('  Fond de caisse', formaterMillimes(c.fondInitial))
    ..colonnes('  Entrées hors vente', formaterMillimes(c.entrees))
    ..colonnes('  Sorties hors vente', '-${formaterMillimes(c.sorties)}')
    ..colonnes(
      '  Espèces attendues',
      formaterMillimes(c.especesAttendues),
      gras: true,
    );
  if (c.especesComptees != null) {
    d
      ..colonnes('  Espèces comptées', formaterMillimes(c.especesComptees!))
      ..colonnes('  ÉCART', formaterMillimes(c.ecart!), gras: true);
  }
  if (rapport.tva.isNotEmpty) {
    d
      ..separateur()
      ..texte('Ventilation TVA', gras: true);
    for (final v in rapport.tva) {
      d.colonnes(
        '${_taux(v.tauxCentiemes)} %  HT ${formaterMillimes(v.baseHt)}',
        'TVA ${formaterMillimes(v.montantTva)}',
      );
    }
  }
  d.separateur();
  if (imprimePar != null) d.texte('Édité par : $imprimePar');
  return d..centre('Rapport de gestion — non fiscal');
}

DocumentImp ticketDeTest(
  String cible, {
  required String fuseau,
  required DateTime maintenant,
}) => DocumentImp()
  ..centre('TEST D\'IMPRESSION', gras: true, grand: true)
  ..separateur()
  ..texte('Imprimante : $cible')
  ..texte(formaterDateHeure(maintenant, fuseau))
  ..texte('Accents : é è ê à ç ù û ô î — € « »')
  ..separateur()
  ..centre('Si vous lisez ceci, ça marche.');

/// BON D'ANNULATION : la cuisine avait reçu ce plat, il ne faut plus le faire
/// (ou le jeter s'il est déjà parti). Gros, sans ambiguïté.
DocumentImp bonAnnulation({
  required String station,
  required Commande commande,
  required String tableLabel,
  required List<({String nom, int quantite, String? note})> plats,
  required String motif,
  required String fuseau,
  required DateTime maintenant,
  String? par,
}) {
  final d = DocumentImp()
    ..centre('*** ANNULATION ***', gras: true, grand: true)
    ..centre(station.toUpperCase(), gras: true)
    ..separateur()
    ..colonnes('Table $tableLabel', 'N° ${numeroAffiche(commande)}', gras: true)
    ..texte(formaterDateHeure(maintenant, fuseau));
  if (par != null) d.texte('Par : $par');
  d.separateur();
  for (final p in plats) {
    d.texte('ANNULER ${p.quantite} x ${p.nom}', gras: true, grand: true);
    final n = p.note;
    if (n != null && n.isNotEmpty) d.texte('   >> $n', gras: true);
  }
  return d
    ..separateur()
    ..texte('Motif : $motif')
    ..separateur();
}
