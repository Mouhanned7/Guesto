import 'package:flutter/material.dart';
import 'package:guesto_core/guesto_core.dart';

import '../data/depot_base.dart';
import '../data/encaissement_depot.dart';
import '../data/rapports_depot.dart';
import '../data/services.dart';
import 'apercu.dart';
import 'outils.dart';

/// Historique des tickets : recherche par numéro ou table, réimpression
/// (DUPLICATA) et remboursement d'une note payée.
class EcranHistorique extends StatefulWidget {
  const EcranHistorique({super.key});

  @override
  State<EcranHistorique> createState() => _EtatHistorique();
}

class _EtatHistorique extends State<EcranHistorique> {
  final _recherche = TextEditingController();
  Future<List<TicketResume>>? _futur;

  void _charger() {
    final s = ServicesScope.of(context);
    final futur = s.rapports.tickets(recherche: _recherche.text, acteur: s.acteur.value);
    setState(() {
      _futur = futur;
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_futur == null) {
      final s = ServicesScope.of(context);
      _futur = s.rapports.tickets(acteur: s.acteur.value);
    }
  }

  Future<void> _detail(TicketResume t) async {
    final s = ServicesScope.of(context);
    final lignes = await s.commandes.lignes(t.commande.id);
    final rembs = await s.encaissement.remboursements(t.commande.id);
    final remboursable = t.commande.statut == 'paid' ? await s.encaissement.remboursable(t.commande.id) : 0;
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Ticket ${numeroAffiche(t.commande)} · ${t.tableLabel}'),
        content: SizedBox(
          width: 460,
          child: ListView(
            shrinkWrap: true,
            children: [
              Text(StatutCommande.depuisSql(t.commande.statut).libelle),
              const Divider(),
              for (final l in lignes.where((l) => !l.rejetee))
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  Expanded(child: Text('${l.quantite} × ${l.nom}')),
                  Text(dt(l.offert ? 0 : l.prixUnitaire * l.quantite - l.remise)),
                ]),
              const Divider(),
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [const Text('Total'), Text(dt(t.commande.total))]),
              for (final r in rembs) Text('Remboursé ${dt(r.montant)} (${r.moyen}) — ${r.motif}'),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Fermer')),
          TextButton(
            key: const Key('historique-duplicata'),
            onPressed: () async {
              String? texte;
              final ok = await tenterAvecAutorisation(
                context,
                (aut) async {
                  texte = await s.tickets.imprimerAddition(t.commande.id, acteur: aut ?? s.acteur.value, duplicata: true);
                },
              );
              final imprime = texte;
              if (!ok || imprime == null) return;
              if (!mounted) return;
              await afficherApercu(context, titre: 'Duplicata', texte: imprime);
            },
            child: const Text('Duplicata'),
          ),
          if (t.commande.statut == 'paid' && remboursable > 0)
            FilledButton(
              key: const Key('historique-rembourser'),
              onPressed: () async {
                Navigator.pop(ctx);
                await _rembourser(t, remboursable);
              },
              child: const Text('Rembourser'),
            ),
        ],
      ),
    );
  }

  Future<void> _rembourser(TicketResume t, int plafond) async {
    final s = ServicesScope.of(context);
    final montant = TextEditingController(text: formaterMillimes(plafond));
    final motif = TextEditingController();
    var moyen = MoyenPaiement.cash;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text('Rembourser — ${numeroAffiche(t.commande)}'),
          content: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Remboursable : ${dt(plafond)}'),
                TextField(key: const Key('remb-montant'), controller: montant, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Montant (DT)')),
                SegmentedButton<MoyenPaiement>(
                  segments: const [
                    ButtonSegment(value: MoyenPaiement.cash, label: Text('Espèces')),
                    ButtonSegment(value: MoyenPaiement.card, label: Text('Carte')),
                  ],
                  selected: {moyen},
                  onSelectionChanged: (v) => setState(() => moyen = v.first),
                ),
                TextField(key: const Key('remb-motif'), controller: motif, decoration: const InputDecoration(labelText: 'Motif (obligatoire)')),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),
            FilledButton(key: const Key('remb-valider'), onPressed: () => Navigator.pop(ctx, true), child: const Text('Rembourser')),
          ],
        ),
      ),
    );
    if (ok != true || !mounted) return;
    final m = lireMillimes(montant.text);
    if (m == null) return message(context, 'Montant invalide.');
    final reussi = await tenterAvecAutorisation(
      context,
      (aut) => s.encaissement.rembourser(
        commandeId: t.commande.id,
        montant: m,
        moyen: moyen,
        motif: motif.text,
        acteur: s.acteur.value,
        autorisePar: aut,
      ),
    );
    if (reussi && mounted) {
      message(context, 'Remboursement enregistré.');
      _charger();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Historique des tickets'),
        actions: [
          SizedBox(
            width: 220,
            child: TextField(
              key: const Key('historique-recherche'),
              controller: _recherche,
              decoration: const InputDecoration(hintText: 'N° ou table', prefixIcon: Icon(Icons.search)),
              onSubmitted: (_) => _charger(),
            ),
          ),
          IconButton(icon: const Icon(Icons.refresh), onPressed: _charger),
        ],
      ),
      body: FutureBuilder<List<TicketResume>>(
        future: _futur,
        builder: (context, snap) {
          if (snap.hasError) {
            final e = snap.error;
            return Center(child: Text(e is RegleCaisseException ? e.message : 'Erreur : $e'));
          }
          final l = snap.data;
          if (l == null) return const Center(child: CircularProgressIndicator());
          if (l.isEmpty) return const Center(child: Text('Aucun ticket'));
          return ListView.separated(
            itemCount: l.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (_, i) {
              final t = l[i];
              return ListTile(
                key: Key('ticket-${t.commande.id}'),
                title: Text('Ticket ${numeroAffiche(t.commande)} · ${t.tableLabel}'),
                subtitle: Text('${StatutCommande.depuisSql(t.commande.statut).libelle}${t.serveur.isEmpty ? '' : ' · ${t.serveur}'}'),
                trailing: Text(dt(t.commande.total), style: const TextStyle(fontSize: 18)),
                onTap: () => _detail(t),
              );
            },
          );
        },
      ),
    );
  }
}
