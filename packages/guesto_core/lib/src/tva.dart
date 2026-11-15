import 'lignes.dart';
import 'money.dart';

/// Une ligne de la ventilation TVA d'une commande.
class VentilationTva {
  const VentilationTva({
    required this.tauxCentiemes,
    required this.baseHt,
    required this.montantTva,
    required this.ttc,
  });

  /// 19,00 % = 1900.
  final int tauxCentiemes;
  final int baseHt;
  final int montantTva;
  final int ttc;

  @override
  bool operator ==(Object other) =>
      other is VentilationTva &&
      other.tauxCentiemes == tauxCentiemes &&
      other.baseHt == baseHt &&
      other.montantTva == montantTva &&
      other.ttc == ttc;

  @override
  int get hashCode => Object.hash(tauxCentiemes, baseHt, montantTva, ttc);

  @override
  String toString() =>
      'VentilationTva($tauxCentiemes: ht $baseHt, tva $montantTva, ttc $ttc)';
}

/// `order_tva` (version prorata de `remises-et-annulations.sql:455`).
///
/// Les prix sont TTC. Pour chaque taux : TTC = Σ lignes (remises de ligne et
/// offerts déduits). La remise de note est répartie AU PRORATA des taux, puis
/// le résidu d'arrondi est retiré à la ligne de rang 1 (TTC le plus fort,
/// puis taux le plus bas, mesurés AVANT le prorata). Base HT =
/// `round(TTC / (1 + taux))`, TVA = TTC − base. Un taux dont le TTC final est
/// nul disparaît. Résultat trié par taux croissant.
///
/// DÉCISION (trouvaille n° 1) : les frais de livraison sont des TTC comme les
/// autres. Ils sont ajoutés APRÈS la remise (la remise ne porte que sur les
/// lignes, comme dans [totalCommande]) au taux [tauxFraisCentiemes] (19 % par
/// défaut : une prestation de service). La ventilation somme donc exactement
/// le total de la commande — ce que le SQL d'origine ne garantissait pas.
List<VentilationTva> ventilationTva(
  Iterable<LigneCommande> lignes, {
  int remiseCommande = 0,
  int fraisLivraison = 0,
  int tauxFraisCentiemes = 1900,
}) {
  final parTaux = <int, int>{};
  for (final l in lignes.where((l) => !l.rejetee)) {
    parTaux[l.tauxTvaCentiemes] = (parTaux[l.tauxTvaCentiemes] ?? 0) + l.net;
  }
  final somme = parTaux.values.fold<int>(0, (s, v) => s + v);

  final ordre = parTaux.entries.toList()
    ..sort((a, b) {
      final c = b.value.compareTo(a.value);
      return c != 0 ? c : a.key.compareTo(b.key);
    });
  final rang1 = ordre.isEmpty ? null : ordre.first.key;

  final proratise = <int, int>{
    for (final e in parTaux.entries)
      e.key: partApresRemise(e.value, somme, remiseCommande),
  };
  final du = somme - remiseCommande < 0 ? 0 : somme - remiseCommande;
  final reste = du - proratise.values.fold<int>(0, (s, v) => s + v);

  final ttcFinal = <int, int>{
    for (final t in parTaux.keys) t: proratise[t]! + (t == rang1 ? reste : 0),
  };
  if (fraisLivraison > 0) {
    ttcFinal[tauxFraisCentiemes] =
        (ttcFinal[tauxFraisCentiemes] ?? 0) + fraisLivraison;
  }

  final taux = ttcFinal.keys.toList()..sort();
  final sortie = <VentilationTva>[];
  for (final t in taux) {
    final ttc = ttcFinal[t]!;
    if (ttc <= 0) continue;
    final base = divRound(ttc * 10000, 10000 + t);
    sortie.add(VentilationTva(
        tauxCentiemes: t, baseHt: base, montantTva: ttc - base, ttc: ttc));
  }
  return sortie;
}

/// TVA d'un REMBOURSEMENT partiel ou total d'une note payée : le montant
/// remboursé est réparti entre les taux de la note au prorata de leur TTC
/// (plus fort reste : la somme vaut exactement [montantRembourse]), puis
/// chaque TTC est ramené en HT / TVA avec le même arrondi que la vente.
List<VentilationTva> ventilationRemboursement(
  List<VentilationTva> ventilationNote,
  int montantRembourse,
) {
  final parts = repartirProportionnellement(
      montantRembourse, [for (final v in ventilationNote) v.ttc]);
  return [
    for (var i = 0; i < ventilationNote.length; i++)
      if (parts[i] > 0)
        () {
          final base = divRound(
              parts[i] * 10000, 10000 + ventilationNote[i].tauxCentiemes);
          return VentilationTva(
            tauxCentiemes: ventilationNote[i].tauxCentiemes,
            baseHt: base,
            montantTva: parts[i] - base,
            ttc: parts[i],
          );
        }(),
  ];
}
