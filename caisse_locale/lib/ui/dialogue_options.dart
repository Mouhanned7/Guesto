import 'package:flutter/material.dart';

import '../data/base.dart';
import '../data/catalogue.dart';
import '../theme/caisse_tokens.dart';
import 'outils.dart';

/// Ce que le serveur a choisi pour un produit à options.
class ChoixOptions {
  const ChoixOptions({this.variante, this.supplements = const {}, this.note});
  final String? variante;
  final Map<String, int> supplements;
  final String? note;
}

/// Types au choix (un seul), suppléments (cumulables, jusqu'à 9) et note libre.
/// Renvoie `null` si on annule.
Future<ChoixOptions?> demanderOptions(BuildContext context, Produit produit) {
  return showDialog<ChoixOptions>(
    context: context,
    builder: (_) => _DialogueOptions(produit: produit),
  );
}

class _DialogueOptions extends StatefulWidget {
  const _DialogueOptions({required this.produit});
  final Produit produit;

  @override
  State<_DialogueOptions> createState() => _EtatDialogueOptions();
}

class _EtatDialogueOptions extends State<_DialogueOptions> {
  String? _variante;
  final Map<String, int> _supp = {};
  final _note = TextEditingController();

  @override
  Widget build(BuildContext context) {
    final variantes = variantesDe(widget.produit);
    final supplements = supplementsDe(widget.produit);
    var extra = 0;
    for (final s in supplements) {
      extra += s.prix * (_supp[s.nom] ?? 0);
    }
    return AlertDialog(
      title: Text(widget.produit.nom),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (variantes.isNotEmpty) ...[
                Text('Choix', style: Theme.of(context).textTheme.titleMedium),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final v in variantes)
                      ChoiceChip(
                        key: Key('variante-$v'),
                        label: Text(v),
                        selected: _variante == v,
                        onSelected: (_) => setState(() => _variante = _variante == v ? null : v),
                      ),
                  ],
                ),
                const SizedBox(height: CaisseTokens.espace),
              ],
              if (supplements.isNotEmpty) ...[
                Text('Suppléments', style: Theme.of(context).textTheme.titleMedium),
                for (final s in supplements)
                  Row(
                    children: [
                      Expanded(child: Text('${s.nom}${s.prix > 0 ? '  + ${dt(s.prix)}' : '  (offert)'}')),
                      IconButton(
                        key: Key('supp-moins-${s.nom}'),
                        icon: const Icon(Icons.remove_circle_outline),
                        onPressed: (_supp[s.nom] ?? 0) > 0 ? () => setState(() => _supp[s.nom] = _supp[s.nom]! - 1) : null,
                      ),
                      SizedBox(width: 24, child: Text('${_supp[s.nom] ?? 0}', textAlign: TextAlign.center)),
                      IconButton(
                        key: Key('supp-plus-${s.nom}'),
                        icon: const Icon(Icons.add_circle_outline),
                        onPressed: (_supp[s.nom] ?? 0) < 9 ? () => setState(() => _supp[s.nom] = (_supp[s.nom] ?? 0) + 1) : null,
                      ),
                    ],
                  ),
              ],
              TextField(
                key: const Key('options-note'),
                controller: _note,
                decoration: const InputDecoration(labelText: 'Note (sans oignon, bien cuit…)'),
              ),
              const SizedBox(height: CaisseTokens.espace),
              Text('Prix : ${dt(widget.produit.prix + extra)}', key: const Key('options-prix')),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annuler')),
        FilledButton(
          key: const Key('options-valider'),
          onPressed: () => Navigator.pop(
            context,
            ChoixOptions(
              variante: _variante,
              supplements: {for (final e in _supp.entries) if (e.value > 0) e.key: e.value},
              note: _note.text,
            ),
          ),
          child: const Text('Ajouter'),
        ),
      ],
    );
  }
}
