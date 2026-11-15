// Rejoue la section `calculs` de caisse_reference/cas-de-test.json : le MÊME
// fichier que vérifie le modèle Python (verifier_cas.py). Si Dart et Python
// donnent les mêmes valeurs, le portage et la lecture du SQL concordent.
import 'dart:convert';
import 'dart:io';

import 'package:guesto_core/guesto_core.dart';
import 'package:test/test.dart';

/// Décalage UTC des fuseaux utilisés par les cas. Africa/Tunis : UTC+1 toute
/// l'année depuis 2008 (pas d'heure d'été).
const _decalages = {'Africa/Tunis': Duration(hours: 1)};

int _centiemes(num taux) => (taux * 100).round();

LigneCommande _ligne(Map<String, dynamic> l) => LigneCommande(
      prixUnitaire: l['pu'] as int,
      quantite: l['qty'] as int,
      remise: (l['remise'] ?? 0) as int,
      offerte: (l['offert'] ?? false) as bool,
      rejetee: (l['rejete'] ?? false) as bool,
      tauxTvaCentiemes:
          l.containsKey('taux') ? _centiemes(l['taux'] as num) : 1900,
      convive: l['convive'] as String?,
    );

List<LigneCommande> _lignes(Map<String, dynamic> e) => [
      for (final l in e['lignes'] as List<dynamic>)
        _ligne(l as Map<String, dynamic>)
    ];

Object? _calculer(String fn, Map<String, dynamic> e) {
  switch (fn) {
    case 'total':
      return {
        'total': totalCommande(
          _lignes(e),
          remiseCommande: (e['remise_commande'] ?? 0) as int,
          fraisLivraison: (e['frais'] ?? 0) as int,
        ),
      };
    case 'tva':
      return [
        for (final v in ventilationTva(_lignes(e),
            remiseCommande: (e['remise_commande'] ?? 0) as int,
            fraisLivraison: (e['frais'] ?? 0) as int))
          {
            'taux': v.tauxCentiemes / 100,
            'base_ht': v.baseHt,
            'tva': v.montantTva,
            'ttc': v.ttc,
          },
      ];
    case 'repartition':
      return [
        for (final p in repartitionNote(
          _lignes(e),
          remiseCommande: (e['remise_commande'] ?? 0) as int,
          fraisLivraison: (e['frais'] ?? 0) as int,
          reglements: [
            for (final r in (e['paiements'] as List<dynamic>))
              ReglementConvive(
                convive: (r as Map<String, dynamic>)['convive'] as String?,
                montant: r['montant'] as int,
              ),
          ],
        ))
          {
            'convive': p.convive,
            'du': p.du,
            'regle': p.regle,
            'restant': p.restant
          },
      ];
    case 'rapport':
      final r = RapportCaisse(
        fondInitial: e['fond'] as int,
        especes: e['especes'] as int,
        autres: e['autres'] as int,
        pourboiresEspeces: e['pb_especes'] as int,
        pourboiresAutres: e['pb_autres'] as int,
        entrees: e['entrees'] as int,
        sorties: e['sorties'] as int,
        especesComptees: e['comptees'] as int?,
      );
      return {
        'especes_attendues': r.especesAttendues,
        'ecart': r.ecart,
        'pourboires_total': r.pourboiresTotal,
      };
    case 'prix':
      return {
        'prix': prixEffectif(
          prix: e['prix'] as int,
          promo: e['promo'] as int?,
          happyHourCentiemes: _centiemes(e['hh'] as num),
        ),
      };
    case 'parts':
      return {'parts': partsEgales(e['total'] as int, e['n'] as int)};
    case 'remise_qte':
      return {
        'remise': remiseApresChangementQuantite(
            e['remise'] as int, e['ancienne'] as int, e['nouvelle'] as int),
      };
    case 'remboursement_tva':
      final note = ventilationTva(_lignes({'lignes': e['note']}));
      return [
        for (final v in ventilationRemboursement(note, e['montant'] as int))
          {
            'taux': v.tauxCentiemes / 100,
            'base_ht': v.baseHt,
            'tva': v.montantTva,
            'ttc': v.ttc
          },
      ];
    case 'droits':
      return {
        'autorisation_requise': remiseDemandeAutorisation(
            RoleCaisse.depuis(e['role'] as String),
            (e['pourcent'] as num).toInt()),
      };
    case 'remise_hh':
      final instant = DateTime.parse(e['instant_utc'] as String);
      final locale = instant.add(_decalages[e['fuseau']]!);
      final plages = [
        for (final p in e['plages'] as List<dynamic>)
          PlageHappyHour.depuisTexte(
            debut: (p as Map<String, dynamic>)['debut'] as String,
            fin: p['fin'] as String,
            pourcentCentiemes: _centiemes(p['pct'] as num),
            jours: {...(p['jours'] as List<dynamic>).cast<int>()},
            categories: {...(p['categories'] as List<dynamic>).cast<String>()},
            actif: (p['actif'] ?? true) as bool,
          ),
      ];
      final centiemes = remiseHappyHour(plages,
          categorie: e['categorie'] as String, heureLocale: locale);
      return {'remise': centiemes / 100};
  }
  throw StateError('fonction de cas inconnue : $fn');
}

/// Normalise 19.0 → 19 pour comparer avec le JSON (qui écrit des entiers).
Object? _normaliser(Object? v) {
  if (v is double && v == v.truncateToDouble()) return v.toInt();
  if (v is List) return v.map(_normaliser).toList();
  if (v is Map) return v.map((k, x) => MapEntry(k, _normaliser(x)));
  return v;
}

void main() {
  final fichier = File('../../caisse_reference/cas-de-test.json');
  if (!fichier.existsSync()) {
    throw StateError(
        'cas-de-test.json introuvable : lancez `dart test` depuis packages/guesto_core.');
  }
  final cas = jsonDecode(fichier.readAsStringSync()) as Map<String, dynamic>;

  group('cas de référence (caisse_reference/cas-de-test.json)', () {
    for (final c in cas['calculs'] as List<dynamic>) {
      final m = c as Map<String, dynamic>;
      final suffixe = m['divergence'] == true ? ' [divergence documentée]' : '';
      test('${m['id']}$suffixe', () {
        final obtenu = _normaliser(
            _calculer(m['fn'] as String, m['entree'] as Map<String, dynamic>));
        expect(obtenu, equals(_normaliser(m['attendu'])),
            reason: m['titre'] as String);
      });
    }
  });

  test(
      'la ventilation de TVA et la répartition somment EXACTEMENT le total de la commande',
      () {
    for (final c
        in (cas['calculs'] as List<dynamic>).cast<Map<String, dynamic>>()) {
      if (!c.containsKey('total_commande_pour_comparaison')) continue;
      final e = c['entree'] as Map<String, dynamic>;
      final lignes = _lignes(e);
      final remise = (e['remise_commande'] ?? 0) as int;
      final frais = (e['frais'] ?? 0) as int;
      final total =
          totalCommande(lignes, remiseCommande: remise, fraisLivraison: frais);
      expect(total, c['total_commande_pour_comparaison'],
          reason: c['id'] as String);
      final somme = c['fn'] == 'tva'
          ? ventilationTva(lignes,
                  remiseCommande: remise, fraisLivraison: frais)
              .fold<int>(0, (s, v) => s + v.ttc)
          : repartitionNote(lignes,
                  remiseCommande: remise, fraisLivraison: frais)
              .fold<int>(0, (s, p) => s + p.du);
      expect(somme, total, reason: c['id'] as String);
    }
  });
}
