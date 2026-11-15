import 'lignes.dart';
import 'money.dart';

/// Part d'un convive dans une note partagée.
class PartConvive {
  const PartConvive({
    required this.convive,
    required this.du,
    required this.regle,
    required this.restant,
  });

  /// `Sans convive` pour les lignes sans participant.
  final String convive;
  final int du;
  final int regle;
  final int restant;

  @override
  bool operator ==(Object other) =>
      other is PartConvive &&
      other.convive == convive &&
      other.du == du &&
      other.regle == regle &&
      other.restant == restant;

  @override
  int get hashCode => Object.hash(convive, du, regle, restant);

  @override
  String toString() =>
      'PartConvive($convive: dû $du, réglé $regle, reste $restant)';
}

/// Un règlement réussi rattaché à un convive (`payments.participant_id`).
/// Ne passer ici que les règlements `succeeded`.
class ReglementConvive {
  const ReglementConvive({required this.convive, required this.montant});
  final String? convive;
  final int montant;
}

const _sansConvive = 'Sans convive';

/// `note_repartition`, CORRIGÉE (trouvaille n° 2).
///
/// Le total à régler (lignes − remise de note + frais de livraison) est réparti
/// entre les convives proportionnellement à leurs lignes, par la méthode du
/// plus fort reste : **la somme des parts vaut exactement le total**, frais
/// compris. Le SQL d'origine arrondissait chaque part séparément : trois
/// convives à 1,000 avec 1 millime de remise devaient 3,000 pour un total de
/// 2,999.
///
/// Restant = max(part − réglé, 0). Tri par nom, les lignes sans convive EN
/// DERNIER.
List<PartConvive> repartitionNote(
  Iterable<LigneCommande> lignes, {
  int remiseCommande = 0,
  int fraisLivraison = 0,
  Iterable<ReglementConvive> reglements = const [],
}) {
  final retenues = lignes.where((l) => !l.rejetee).toList();
  final somme = sommeLignes(retenues);
  final total = (somme - remiseCommande < 0 ? 0 : somme - remiseCommande) +
      fraisLivraison;

  final parConvive = <String?, int>{};
  for (final l in retenues) {
    parConvive[l.convive] = (parConvive[l.convive] ?? 0) + l.net;
  }
  final regle = <String?, int>{};
  for (final r in reglements) {
    regle[r.convive] = (regle[r.convive] ?? 0) + r.montant;
  }

  final entrees = parConvive.entries.toList()
    ..sort((a, b) {
      if ((a.key == null) != (b.key == null)) return a.key == null ? 1 : -1;
      return (a.key ?? '').compareTo(b.key ?? '');
    });
  final dus =
      repartirProportionnellement(total, [for (final e in entrees) e.value]);

  return [
    for (var i = 0; i < entrees.length; i++)
      () {
        final rg = regle[entrees[i].key] ?? 0;
        final reste = dus[i] - rg;
        return PartConvive(
          convive: entrees[i].key ?? _sansConvive,
          du: dus[i],
          regle: rg,
          restant: reste < 0 ? 0 : reste,
        );
      }(),
  ];
}
