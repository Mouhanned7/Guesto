import 'package:drift/drift.dart' show OrderingTerm;
import 'package:flutter/material.dart';
import 'package:guesto_core/guesto_core.dart';

import '../data/base.dart';
import '../data/services.dart';
import '../data/stock_depot.dart';
import '../theme/caisse_tokens.dart';
import 'outils.dart';

String _qte(int milliemes) => formaterMillimes(milliemes);

/// Stock : ingrédients, réceptions, inventaire, pertes, fiches techniques.
/// Quantités en millièmes d'unité (1,250 kg), coûts en dinars par unité.
class EcranStock extends StatelessWidget {
  const EcranStock({super.key});

  @override
  Widget build(BuildContext context) {
    final s = ServicesScope.of(context);
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Stock'),
          bottom: const TabBar(
            tabs: [Tab(text: 'Ingrédients'), Tab(text: 'Fiches techniques'), Tab(text: 'Mouvements')],
          ),
          actions: [
            TextButton(key: const Key('stock-reception'), onPressed: () => _reception(context), child: const Text('Réception')),
            TextButton(key: const Key('stock-inventaire'), onPressed: () => _inventaire(context), child: const Text('Inventaire')),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          key: const Key('stock-nouveau'),
          onPressed: () => _nouvelIngredient(context),
          label: const Text('Ingrédient'),
          icon: const Icon(Icons.add),
        ),
        body: TabBarView(
          children: [
            StreamBuilder<List<Ingredient>>(
              stream: s.stock.suivreIngredients(),
              builder: (context, snap) {
                final l = snap.data ?? const <Ingredient>[];
                if (l.isEmpty) return const Center(child: Text("Aucun ingrédient : ajoutez-en avec le bouton « Ingrédient »."));
                return ListView(
                  children: [
                    FutureBuilder<int>(
                      future: s.stock.valeurTotale(),
                      builder: (_, v) => ListTile(
                        title: const Text('Valeur du stock'),
                        trailing: Text(dt(v.data ?? 0), key: const Key('stock-valeur')),
                      ),
                    ),
                    const Divider(height: 1),
                    for (final i in l)
                      ListTile(
                        key: Key('ingredient-${i.id}'),
                        leading: i.stock <= i.seuil
                            ? Icon(Icons.warning_amber, color: Theme.of(context).colorScheme.error)
                            : const Icon(Icons.inventory_2_outlined),
                        title: Text(i.nom),
                        subtitle: Text('Seuil ${_qte(i.seuil)} ${i.unite} · coût ${dt(i.coutMoyen)} / ${i.unite}'),
                        trailing: Text('${_qte(i.stock)} ${i.unite}', key: Key('stock-${i.id}')),
                        onTap: () => _actions(context, i),
                      ),
                  ],
                );
              },
            ),
            const _Recettes(),
            const _Mouvements(),
          ],
        ),
      ),
    );
  }

  static Future<void> _actions(BuildContext context, Ingredient i) async {
    final s = ServicesScope.of(context);
    final choix = await showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(i.nom),
        children: [
          SimpleDialogOption(key: const Key('action-perte'), onPressed: () => Navigator.pop(ctx, 'perte'), child: const Text('Déclarer une perte')),
          SimpleDialogOption(key: const Key('action-seuil'), onPressed: () => Navigator.pop(ctx, 'seuil'), child: const Text("Modifier le seuil d'alerte")),
          SimpleDialogOption(onPressed: () => Navigator.pop(ctx, 'archiver'), child: const Text('Retirer de la liste')),
        ],
      ),
    );
    if (choix == null || !context.mounted) return;
    switch (choix) {
      case 'perte':
        final q = await demanderTexte(context, titre: 'Perte de ${i.nom} (${i.unite})', indication: 'Quantité', clavier: TextInputType.number);
        if (q == null || !context.mounted) return;
        final m = await demanderTexte(context, titre: 'Motif de la perte', indication: 'Obligatoire');
        if (m == null || !context.mounted) return;
        final n = lireMillimes(q);
        if (n == null) return message(context, 'Quantité invalide.');
        await tenterAvecAutorisation(context, (aut) => s.stock.declarerPerte(i.id, n, m, acteur: aut ?? s.acteur.value));
      case 'seuil':
        final v = await demanderTexte(context, titre: "Seuil d'alerte (${i.unite})", valeur: _qte(i.seuil), clavier: TextInputType.number);
        final n = v == null ? null : lireMillimes(v);
        if (n != null && context.mounted) {
          await tenterAvecAutorisation(context, (aut) => s.stock.modifierIngredient(i.id, seuil: n, acteur: aut ?? s.acteur.value));
        }
      case 'archiver':
        await tenterAvecAutorisation(context, (aut) => s.stock.modifierIngredient(i.id, actif: false, acteur: aut ?? s.acteur.value));
    }
  }

  static Future<void> _nouvelIngredient(BuildContext context) async {
    final s = ServicesScope.of(context);
    final nom = TextEditingController();
    final unite = TextEditingController(text: 'kg');
    final seuil = TextEditingController(text: '0');
    final cout = TextEditingController(text: '0');
    final initial = TextEditingController(text: '0');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Nouvel ingrédient'),
        content: SizedBox(
          width: 420,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(key: const Key('ing-nom'), controller: nom, decoration: const InputDecoration(labelText: 'Nom')),
                TextField(key: const Key('ing-unite'), controller: unite, decoration: const InputDecoration(labelText: 'Unité (kg, L, pièce…)')),
                TextField(key: const Key('ing-seuil'), controller: seuil, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: "Seuil d'alerte")),
                TextField(key: const Key('ing-cout'), controller: cout, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: "Coût d'achat (DT par unité)")),
                TextField(key: const Key('ing-initial'), controller: initial, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Stock actuel')),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),
          FilledButton(key: const Key('ing-creer'), onPressed: () => Navigator.pop(ctx, true), child: const Text('Créer')),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    final sv = lireMillimes(seuil.text), cv = lireMillimes(cout.text), iv = lireMillimes(initial.text);
    if (sv == null || cv == null || iv == null) return message(context, 'Une quantité ou un coût est invalide.');
    await tenterAvecAutorisation(
      context,
      (aut) async {
        await s.stock.creerIngredient(
          nom: nom.text,
          unite: unite.text.trim().isEmpty ? 'pièce' : unite.text.trim(),
          seuil: sv,
          coutMoyen: cv,
          stockInitial: iv,
          acteur: aut ?? s.acteur.value,
        );
      },
    );
  }

  static Future<void> _reception(BuildContext context) async {
    final s = ServicesScope.of(context);
    final ingredients = await s.stock.ingredients();
    final fournisseurs = await s.stock.fournisseurs();
    if (!context.mounted) return;
    if (ingredients.isEmpty) return message(context, "Créez d'abord des ingrédients.");
    String? fournisseur;
    final ref = TextEditingController();
    final lignes = <({String ingredientId, TextEditingController qte, TextEditingController cout})>[];
    void ajouter() => lignes.add((ingredientId: ingredients.first.id, qte: TextEditingController(), cout: TextEditingController()));
    ajouter();
    final selections = <int, String>{0: ingredients.first.id};
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Réception de marchandises'),
          content: SizedBox(
            width: 560,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<String?>(
                    key: const Key('rec-fournisseur'),
                    initialValue: fournisseur,
                    decoration: const InputDecoration(labelText: 'Fournisseur'),
                    items: [
                      const DropdownMenuItem(value: null, child: Text('— aucun —')),
                      for (final f in fournisseurs) DropdownMenuItem(value: f.id, child: Text(f.nom)),
                    ],
                    onChanged: (v) => setState(() => fournisseur = v),
                  ),
                  TextField(key: const Key('rec-ref'), controller: ref, decoration: const InputDecoration(labelText: 'N° de bon de livraison')),
                  const SizedBox(height: CaisseTokens.espace),
                  for (var i = 0; i < lignes.length; i++)
                    Row(
                      children: [
                        Expanded(
                          flex: 3,
                          child: DropdownButtonFormField<String>(
                            initialValue: selections[i] ?? lignes[i].ingredientId,
                            items: [for (final g in ingredients) DropdownMenuItem(value: g.id, child: Text(g.nom))],
                            onChanged: (v) => setState(() => selections[i] = v!),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(child: TextField(key: Key('rec-qte-$i'), controller: lignes[i].qte, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Quantité'))),
                        const SizedBox(width: 8),
                        Expanded(child: TextField(key: Key('rec-cout-$i'), controller: lignes[i].cout, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Coût / unité'))),
                      ],
                    ),
                  TextButton(onPressed: () => setState(ajouter), child: const Text('+ une ligne')),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),
            FilledButton(key: const Key('rec-valider'), onPressed: () => Navigator.pop(ctx, true), child: const Text('Enregistrer')),
          ],
        ),
      ),
    );
    if (ok != true || !context.mounted) return;
    final recues = <LigneReception>[];
    for (var i = 0; i < lignes.length; i++) {
      if (lignes[i].qte.text.trim().isEmpty) continue;
      final q = lireMillimes(lignes[i].qte.text), c = lireMillimes(lignes[i].cout.text);
      if (q == null || c == null) return message(context, 'Une quantité ou un coût est invalide.');
      recues.add(LigneReception(ingredientId: selections[i] ?? lignes[i].ingredientId, quantite: q, coutUnitaire: c));
    }
    await tenterAvecAutorisation(
      context,
      (aut) async {
        await s.stock.recevoir(fournisseurId: fournisseur, reference: ref.text, lignes: recues, acteur: aut ?? s.acteur.value);
      },
    );
  }

  static Future<void> _inventaire(BuildContext context) async {
    final s = ServicesScope.of(context);
    final ingredients = await s.stock.ingredients();
    if (!context.mounted) return;
    final champs = {for (final i in ingredients) i.id: TextEditingController(text: _qte(i.stock))};
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Inventaire physique'),
        content: SizedBox(
          width: 460,
          child: ListView(
            shrinkWrap: true,
            children: [
              const Text('Saisissez ce que vous COMPTEZ ; les écarts sont enregistrés.'),
              for (final i in ingredients)
                Row(
                  children: [
                    Expanded(child: Text('${i.nom} (${i.unite})')),
                    SizedBox(width: 120, child: TextField(key: Key('inv-${i.id}'), controller: champs[i.id], keyboardType: TextInputType.number)),
                  ],
                ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),
          FilledButton(key: const Key('inv-valider'), onPressed: () => Navigator.pop(ctx, true), child: const Text('Valider')),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    final comptes = <String, int>{};
    for (final e in champs.entries) {
      final q = lireMillimes(e.value.text);
      if (q == null) return message(context, 'Une quantité comptée est invalide.');
      comptes[e.key] = q;
    }
    Map<String, int> ecarts = const {};
    final reussi = await tenterAvecAutorisation(
      context,
      (aut) async {
        ecarts = await s.stock.inventaire(comptes, acteur: aut ?? s.acteur.value);
      },
    );
    if (reussi && context.mounted) message(context, ecarts.isEmpty ? 'Aucun écart.' : '${ecarts.length} écart(s) enregistré(s).');
  }
}

class _Mouvements extends StatelessWidget {
  const _Mouvements();

  @override
  Widget build(BuildContext context) {
    final s = ServicesScope.of(context);
    return FutureBuilder<List<MouvementStock>>(
      future: (s.db.select(s.db.mouvementsStock)..orderBy([(m) => OrderingTerm.desc(m.creeLe)])..limit(100)).get(),
      builder: (context, snap) {
        final l = snap.data ?? const <MouvementStock>[];
        if (l.isEmpty) return const Center(child: Text('Aucun mouvement'));
        return ListView(
          children: [
            for (final m in l)
              ListTile(
                dense: true,
                title: Text('${m.type} · ${m.quantite > 0 ? '+' : ''}${_qte(m.quantite)}'),
                subtitle: Text([if (m.note != null) m.note!, m.acteurNom].join(' · ')),
                trailing: Text(m.creeLe.toLocal().toString().substring(0, 16)),
              ),
          ],
        );
      },
    );
  }
}

class _Recettes extends StatefulWidget {
  const _Recettes();

  @override
  State<_Recettes> createState() => _EtatRecettes();
}

class _EtatRecettes extends State<_Recettes> {
  int _version = 0;

  Future<void> _editer(Produit p) async {
    final s = ServicesScope.of(context);
    final ingredients = await s.stock.ingredients();
    final actuelle = await s.stock.recetteDe(p.id);
    if (!mounted) return;
    if (ingredients.isEmpty) return message(context, "Créez d'abord des ingrédients.");
    final champs = {
      for (final r in actuelle) r.ingredient.id: TextEditingController(text: _qte(r.ligne.quantite)),
    };
    String? ajout;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text('Fiche technique — ${p.nom}'),
          content: SizedBox(
            width: 460,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Ce que consomme UNE portion.'),
                  for (final e in champs.entries)
                    Row(
                      children: [
                        Expanded(child: Text(ingredients.firstWhere((i) => i.id == e.key).nom)),
                        SizedBox(width: 110, child: TextField(key: Key('rec-q-${e.key}'), controller: e.value, keyboardType: TextInputType.number)),
                        IconButton(icon: const Icon(Icons.delete_outline), onPressed: () => setState(() => champs.remove(e.key))),
                      ],
                    ),
                  DropdownButtonFormField<String>(
                    key: const Key('rec-ajout'),
                    initialValue: ajout,
                    decoration: const InputDecoration(labelText: 'Ajouter un ingrédient'),
                    items: [for (final i in ingredients) if (!champs.containsKey(i.id)) DropdownMenuItem(value: i.id, child: Text(i.nom))],
                    onChanged: (v) => setState(() {
                      if (v != null) champs[v] = TextEditingController(text: '0');
                      ajout = null;
                    }),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),
            FilledButton(key: const Key('rec-enregistrer'), onPressed: () => Navigator.pop(ctx, true), child: const Text('Enregistrer')),
          ],
        ),
      ),
    );
    if (ok != true || !mounted) return;
    final parIngredient = <String, int>{};
    for (final e in champs.entries) {
      final q = lireMillimes(e.value.text);
      if (q == null) return message(context, 'Une quantité est invalide.');
      if (q > 0) parIngredient[e.key] = q;
    }
    final reussi = await tenterAvecAutorisation(
      context,
      (aut) => s.stock.definirRecette(p.id, parIngredient, acteur: aut ?? s.acteur.value),
    );
    if (reussi && mounted) setState(() => _version++);
  }

  @override
  Widget build(BuildContext context) {
    final s = ServicesScope.of(context);
    return ListView(
      key: ValueKey(_version),
      children: [
        for (final p in s.catalogue.produits)
          FutureBuilder<CoutProduit?>(
            future: s.stock.coutDe(p.id),
            builder: (context, snap) {
              final c = snap.data;
              return ListTile(
                key: Key('fiche-${p.id}'),
                title: Text(p.nom),
                subtitle: Text(
                  c == null
                      ? 'Pas de fiche technique'
                      : 'Coût matière ${dt(c.cout)} · marge ${dt(c.marge)}'
                          '${c.ratioCentiemes == null ? '' : ' · ${(c.ratioCentiemes! / 100).toStringAsFixed(1)} % du prix HT'}'
                          '${c.complet ? '' : ' · coût incomplet'}',
                ),
                trailing: const Icon(Icons.edit_outlined),
                onTap: () => _editer(p),
              );
            },
          ),
      ],
    );
  }
}
