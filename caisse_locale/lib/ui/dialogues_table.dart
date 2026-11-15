import 'package:drift/drift.dart' show BooleanExpressionOperators;
import 'package:flutter/material.dart';

import '../data/base.dart';
import '../data/depot_base.dart';
import '../data/services.dart';
import 'outils.dart';

/// Déplacer la commande vers une autre table.
Future<bool> ouvrirTransfert(BuildContext context, Commande commande) async {
  final s = ServicesScope.of(context);
  final tables = await (s.db.select(s.db.salleTables)
        ..where((t) => t.actif.equals(true) & t.id.isNotValue(commande.tableId)))
      .get();
  if (!context.mounted) return false;
  final choix = await showDialog<TableSalle>(
    context: context,
    builder: (ctx) => SimpleDialog(
      title: const Text('Déplacer vers la table…'),
      children: [
        for (final t in tables)
          SimpleDialogOption(
            key: Key('vers-${t.id}'),
            onPressed: () => Navigator.pop(ctx, t),
            child: Text(t.label),
          ),
      ],
    ),
  );
  if (choix == null || !context.mounted) return false;
  return tenter(context, () => s.commandes.transferer(commande.id, choix.id, acteur: s.acteur.value));
}

/// Regrouper d'autres commandes ouvertes dans celle-ci.
Future<bool> ouvrirRegroupement(BuildContext context, Commande commande) async {
  final s = ServicesScope.of(context);
  final autres = await (s.db.select(s.db.orders)
        ..where((o) => o.statut.isNotIn(['paid', 'cancelled']) & o.id.isNotValue(commande.id)))
      .get();
  final tables = {for (final t in await s.db.select(s.db.salleTables).get()) t.id: t.label};
  if (!context.mounted) return false;
  if (autres.isEmpty) {
    message(context, "Aucune autre commande ouverte à regrouper.");
    return false;
  }
  final choisies = <String>{};
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) => AlertDialog(
        title: const Text('Regrouper avec…'),
        content: SizedBox(
          width: 400,
          child: ListView(
            shrinkWrap: true,
            children: [
              for (final o in autres)
                CheckboxListTile(
                  key: Key('regrouper-${o.id}'),
                  value: choisies.contains(o.id),
                  onChanged: (v) => setState(() => v == true ? choisies.add(o.id) : choisies.remove(o.id)),
                  title: Text('${tables[o.tableId] ?? '?'} · n° ${numeroAffiche(o)}'),
                  subtitle: Text(dt(o.total)),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),
          FilledButton(
            key: const Key('regrouper-valider'),
            onPressed: choisies.isEmpty ? null : () => Navigator.pop(ctx, true),
            child: const Text('Regrouper'),
          ),
        ],
      ),
    ),
  );
  if (ok != true || !context.mounted) return false;
  return tenter(context, () async {
    await s.commandes.regrouper(commande.id, choisies.toList(), acteur: s.acteur.value);
  });
}
