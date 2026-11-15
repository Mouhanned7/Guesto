import 'package:flutter/material.dart';
import 'package:guesto_core/guesto_core.dart';

import '../data/base.dart';
import '../data/encaissement_depot.dart';
import '../data/services.dart';
import '../theme/caisse_tokens.dart';
import 'outils.dart';

/// Partage de la note : par CONVIVE (chacun paie ce qu'il a pris) ou en PARTS
/// ÉGALES. La somme des parts vaut toujours exactement le total.
Future<void> ouvrirPartage(BuildContext context, Commande commande) => showDialog<void>(
      context: context,
      builder: (_) => _DialoguePartage(commandeId: commande.id),
    );

class _DialoguePartage extends StatefulWidget {
  const _DialoguePartage({required this.commandeId});
  final String commandeId;

  @override
  State<_DialoguePartage> createState() => _EtatPartage();
}

class _EtatPartage extends State<_DialoguePartage> {
  int _n = 2;
  int _version = 0;

  Future<void> _payer(String libelle, int montant) async {
    final s = ServicesScope.of(context);
    final moyen = await showDialog<MoyenPaiement>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text('$libelle — ${dt(montant)}'),
        children: [
          for (final m in [MoyenPaiement.cash, MoyenPaiement.card, MoyenPaiement.chequeResto])
            SimpleDialogOption(
              key: Key('moyen-${m.valeurSql}'),
              onPressed: () => Navigator.pop(ctx, m),
              child: Text(m.libelle),
            ),
        ],
      ),
    );
    if (moyen == null || !mounted) return;
    final ok = await tenterAvecAutorisation(
      context,
      (aut) => s.encaissement.encaisserPart(
        commandeId: widget.commandeId,
        convive: libelle,
        montant: montant,
        moyen: moyen,
        acteur: s.acteur.value,
        autorisePar: aut,
      ),
    );
    if (ok && mounted) setState(() => _version++);
  }

  @override
  Widget build(BuildContext context) {
    final s = ServicesScope.of(context);
    return AlertDialog(
      title: const Text('Partager la note'),
      content: SizedBox(
        width: 520,
        height: 420,
        child: DefaultTabController(
          length: 2,
          child: Column(
            children: [
              const TabBar(tabs: [Tab(text: 'Par convive'), Tab(text: 'Parts égales')]),
              Expanded(
                child: TabBarView(
                  children: [
                    FutureBuilder<List<PartConvive>>(
                      key: ValueKey('convives-$_version'),
                      future: s.encaissement.partsParConvive(widget.commandeId),
                      builder: (context, snap) {
                        final parts = snap.data ?? const <PartConvive>[];
                        if (parts.isEmpty) return const Center(child: Text('Aucun article'));
                        return ListView(
                          children: [
                            const Padding(
                              padding: EdgeInsets.all(CaisseTokens.espace),
                              child: Text('Donnez un convive à chaque ligne du ticket (menu ⋮ → Convive).'),
                            ),
                            for (final p in parts)
                              ListTile(
                                key: Key('part-${p.convive}'),
                                title: Text(p.convive),
                                subtitle: Text('Dû ${dt(p.du)} · réglé ${dt(p.regle)}'),
                                trailing: p.restant == 0
                                    ? const Icon(Icons.check_circle_outline)
                                    : FilledButton(
                                        key: Key('payer-${p.convive}'),
                                        onPressed: () => _payer(p.convive, p.restant),
                                        child: Text(dt(p.restant)),
                                      ),
                              ),
                          ],
                        );
                      },
                    ),
                    Column(
                      children: [
                        Row(
                          children: [
                            const Padding(padding: EdgeInsets.all(CaisseTokens.espace), child: Text('Nombre de parts')),
                            IconButton(
                              key: const Key('parts-moins'),
                              icon: const Icon(Icons.remove_circle_outline),
                              onPressed: _n > 2 ? () => setState(() => _n--) : null,
                            ),
                            Text('$_n', key: const Key('parts-n')),
                            IconButton(
                              key: const Key('parts-plus'),
                              icon: const Icon(Icons.add_circle_outline),
                              onPressed: _n < 20 ? () => setState(() => _n++) : null,
                            ),
                          ],
                        ),
                        Expanded(
                          child: FutureBuilder<List<PartEgale>>(
                            key: ValueKey('egales-$_n-$_version'),
                            future: s.encaissement.partsEgalesDe(widget.commandeId, _n),
                            builder: (context, snap) => ListView(
                              children: [
                                for (final p in snap.data ?? const <PartEgale>[])
                                  ListTile(
                                    key: Key('egale-${p.libelle}'),
                                    title: Text(p.libelle),
                                    subtitle: Text('Dû ${dt(p.du)} · réglé ${dt(p.regle)}'),
                                    trailing: p.restant == 0
                                        ? const Icon(Icons.check_circle_outline)
                                        : FilledButton(onPressed: () => _payer(p.libelle, p.restant), child: Text(dt(p.restant))),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Fermer'))],
    );
  }
}
