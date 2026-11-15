import 'dart:io';

import 'package:flutter/material.dart';
import 'package:guesto_core/guesto_core.dart';
import 'package:path_provider/path_provider.dart';

import '../data/rapports_depot.dart';
import '../data/services.dart';
import '../theme/caisse_tokens.dart';
import 'outils.dart';

/// Rapports de gestion : synthèse, par jour, produit, catégorie, serveur, moyen
/// de paiement et heure. Réservé aux responsables.
class EcranRapports extends StatefulWidget {
  const EcranRapports({super.key});

  @override
  State<EcranRapports> createState() => _EtatRapports();
}

class _Donnees {
  const _Donnees(this.synthese, this.jours, this.produits, this.categories, this.serveurs, this.moyens, this.heures);
  final SyntheseVentes synthese;
  final List<LigneJour> jours;
  final List<LigneProduit> produits;
  final List<LigneSimple> categories;
  final List<LigneSimple> serveurs;
  final List<LigneSimple> moyens;
  final List<LigneSimple> heures;
}

class _EtatRapports extends State<EcranRapports> {
  String _periode = 'aujourdhui';
  Future<_Donnees>? _futur;

  (DateTime, DateTime) _bornes(Services s) {
    final r = s.rapports;
    final (debut, fin) = r.jourLocal(s.horloge());
    switch (_periode) {
      case 'hier':
        return (debut.subtract(const Duration(days: 1)), debut);
      case '7j':
        return (debut.subtract(const Duration(days: 6)), fin);
      case 'mois':
        return (debut.subtract(const Duration(days: 29)), fin);
      default:
        return (debut, fin);
    }
  }

  Future<_Donnees> _charger(Services s) async {
    final (du, au) = _bornes(s);
    final a = s.acteur.value;
    final r = s.rapports;
    return _Donnees(
      await r.synthese(du, au, acteur: a),
      await r.parJour(du, au, acteur: a),
      await r.parProduit(du, au, acteur: a),
      await r.parCategorie(du, au, acteur: a),
      await r.parServeur(du, au, acteur: a),
      await r.parMoyen(du, au, acteur: a),
      await r.parHeure(du, au, acteur: a),
    );
  }

  void _recharger() {
    final s = ServicesScope.of(context);
    setState(() => _futur = _charger(s));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _futur ??= _charger(ServicesScope.of(context));
  }

  Future<void> _exporter(Services s) async {
    final (du, au) = _bornes(s);
    await tenter(context, () async {
      final base = await getApplicationDocumentsDirectory();
      final fichiers = await s.rapports.exporter(
        Directory('${base.path}${Platform.pathSeparator}GuestoCaisse${Platform.pathSeparator}exports'),
        du,
        au,
        acteur: s.acteur.value,
      );
      if (mounted) message(context, 'Exporté : ${fichiers.map((f) => f.path).join('  ·  ')}');
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = ServicesScope.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Rapports'),
        actions: [
          DropdownButton<String>(
            key: const Key('rapport-periode'),
            value: _periode,
            underline: const SizedBox.shrink(),
            items: const [
              DropdownMenuItem(value: 'aujourdhui', child: Text("Aujourd'hui")),
              DropdownMenuItem(value: 'hier', child: Text('Hier')),
              DropdownMenuItem(value: '7j', child: Text('7 jours')),
              DropdownMenuItem(value: 'mois', child: Text('30 jours')),
            ],
            onChanged: (v) {
              _periode = v!;
              _recharger();
            },
          ),
          TextButton(key: const Key('rapport-export'), onPressed: () => _exporter(s), child: const Text('Exporter CSV')),
        ],
      ),
      body: FutureBuilder<_Donnees>(
        future: _futur,
        builder: (context, snap) {
          if (snap.hasError) {
            final e = snap.error;
            return Center(child: Text(e is RegleCaisseException ? e.message : 'Erreur : $e', key: const Key('rapport-erreur')));
          }
          final d = snap.data;
          if (d == null) return const Center(child: CircularProgressIndicator());
          final y = d.synthese;
          Widget bloc(String titre, List<(String, String)> lignes) => Card(
                child: Padding(
                  padding: const EdgeInsets.all(CaisseTokens.espace),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(titre, style: Theme.of(context).textTheme.titleMedium),
                      const Divider(),
                      if (lignes.isEmpty) const Text('—'),
                      for (final l in lignes)
                        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Expanded(child: Text(l.$1)), Text(l.$2)]),
                    ],
                  ),
                ),
              );
          return ListView(
            padding: const EdgeInsets.all(CaisseTokens.espace),
            children: [
              bloc('Synthèse', [
                ("Chiffre d'affaires (remboursements déduits)", dt(y.ca)),
                ('Tickets', '${y.tickets}'),
                ('Panier moyen', dt(y.panierMoyen)),
                ('Couverts', '${y.couverts}'),
                ('Remises accordées', dt(y.remises)),
                ('Plats offerts', dt(y.offerts)),
                ('Lignes annulées', '${y.annulationsNombre} · ${dt(y.annulationsValeur)}'),
                ('Remboursements', dt(y.remboursements)),
                ('Pourboires', dt(y.pourboires)),
              ]),
              bloc('Par jour', [for (final j in d.jours) (j.jour, '${j.tickets} tickets · ${dt(j.total)}')]),
              bloc('Par produit', [for (final p in d.produits) ('${p.nom} × ${p.quantite}', dt(p.ca))]),
              bloc('Par catégorie', [for (final c in d.categories) ('${c.libelle} × ${c.nombre}', dt(c.total))]),
              bloc('Par serveur', [for (final c in d.serveurs) ('${c.libelle} · ${c.nombre} tickets', dt(c.total))]),
              bloc('Par moyen de paiement', [for (final c in d.moyens) (c.libelle, dt(c.total))]),
              bloc('Par heure', [for (final c in d.heures) (c.libelle, '${c.nombre} tickets · ${dt(c.total)}')]),
            ],
          );
        },
      ),
    );
  }
}
