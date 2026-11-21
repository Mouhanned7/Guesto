import 'dart:io';

import 'package:flutter/material.dart';
import 'package:guesto_core/guesto_core.dart';
import 'package:path_provider/path_provider.dart';

import '../data/base.dart';
import '../data/catalogue.dart';
import '../data/reglages_depot.dart';
import '../data/services.dart';
import '../theme/caisse_tokens.dart';
import 'outils.dart';

/// Administration locale : carte, tables, personnel, postes d'impression,
/// réglages, sauvegardes. Réservé aux responsables (les dépôts vérifient).
class EcranGestion extends StatelessWidget {
  const EcranGestion({super.key});

  @override
  Widget build(BuildContext context) {
    // Cartes du back-office : blanches, arrondies, icône dans un carré teinté.
    Widget tuile(
      String cle,
      IconData icone,
      String titre,
      String detail,
      Widget ecran,
    ) => Card(
      child: InkWell(
        key: Key(cle),
        borderRadius: BorderRadius.circular(CaisseTokens.rayonCarte),
        onTap: () =>
            Navigator.of(context)
                .push(MaterialPageRoute<void>(builder: (_) => ecran)),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: CaisseTokens.accent.withValues(alpha: .12),
                  borderRadius: BorderRadius.circular(CaisseTokens.rayonNav),
                ),
                child: Icon(icone, color: CaisseTokens.accent),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      titre,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: CaisseTokens.encre,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      detail,
                      style: const TextStyle(
                        fontSize: 13,
                        color: CaisseTokens.encreMuette,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: CaisseTokens.encreMuette),
            ],
          ),
        ),
      ),
    );
    return Scaffold(
      appBar: AppBar(title: const Text('Carte, tables, personnel')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(32, 26, 32, 26),
        // Largeur fixe, hauteur selon le contenu : une description longue
        // ne déborde jamais de sa carte.
        child: Wrap(
          spacing: 18,
          runSpacing: 18,
          children: [
            tuile(
              'gestion-carte',
              Icons.restaurant_menu,
              'Carte',
              'Catégories, produits, prix, options',
              const _EcranCarte(),
            ),
            tuile(
              'gestion-tables',
              Icons.table_restaurant,
              'Tables',
              'Plan de salle',
              const _EcranTables(),
            ),
            tuile(
              'gestion-personnel',
              Icons.badge_outlined,
              'Personnel',
              'Rôles et codes PIN',
              const _EcranPersonnel(),
            ),
            tuile(
              'gestion-postes',
              Icons.print_outlined,
              "Postes d'impression",
              'Cuisine, bar, imprimantes',
              const _EcranPostes(),
            ),
            tuile(
              'gestion-reglages',
              Icons.settings_outlined,
              'Réglages',
              'Ticket, tiroir, imprimante de la caisse',
              const _EcranReglages(),
            ),
            tuile(
              'gestion-sauvegardes',
              Icons.backup_outlined,
              'Sauvegardes',
              'Copie de la base de la caisse',
              const _EcranSauvegardes(),
            ),
          ].map((t) => SizedBox(width: 360, child: t)).toList(),
        ),
      ),
    );
  }
}

// ── Carte ───────────────────────────────────────────────────────────────────

class _EcranCarte extends StatefulWidget {
  const _EcranCarte();

  @override
  State<_EcranCarte> createState() => _EtatCarte();
}

class _EtatCarte extends State<_EcranCarte> {
  Future<void> _categorie() async {
    final s = ServicesScope.of(context);
    final nom = await demanderTexte(
      context,
      titre: 'Nouvelle catégorie',
      indication: 'Nom',
    );
    if (nom == null || !mounted) return;
    await tenterAvecAutorisation(context, (aut) async {
      await s.admin.creerCategorie(nom, acteur: aut ?? s.acteur.value);
    });
    if (mounted) setState(() {});
  }

  Future<void> _produit({Produit? existant}) async {
    final s = ServicesScope.of(context);
    final nom = TextEditingController(text: existant?.nom);
    final prix = TextEditingController(
      text: existant == null ? '' : formaterMillimes(existant.prix),
    );
    final tva = TextEditingController(
      text: existant?.tauxTva == null ? '' : '${existant!.tauxTva! / 100}',
    );
    final variantes = TextEditingController(
      text: existant == null ? '' : variantesDe(existant).join(', '),
    );
    final supp = TextEditingController(
      text: existant == null
          ? ''
          : supplementsDe(existant)
                .map((x) => '${x.nom}:${formaterMillimes(x.prix)}')
                .join(', '),
    );
    String? categorie =
        existant?.categorieId ?? s.catalogue.categories.firstOrNull?.id;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text(existant == null ? 'Nouveau produit' : existant.nom),
          content: SizedBox(
            width: 460,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    key: const Key('prod-nom'),
                    controller: nom,
                    decoration: const InputDecoration(labelText: 'Nom'),
                  ),
                  TextField(
                    key: const Key('prod-prix'),
                    controller: prix,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Prix TTC (DT)',
                    ),
                  ),
                  TextField(
                    key: const Key('prod-tva'),
                    controller: tva,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'TVA % (vide = taux du restaurant)',
                    ),
                  ),
                  DropdownButtonFormField<String?>(
                    initialValue: categorie,
                    decoration: const InputDecoration(labelText: 'Catégorie'),
                    items: [
                      for (final c in s.catalogue.categories)
                        DropdownMenuItem(value: c.id, child: Text(c.nom)),
                    ],
                    onChanged: (v) => setState(() => categorie = v),
                  ),
                  TextField(
                    key: const Key('prod-variantes'),
                    controller: variantes,
                    decoration: const InputDecoration(
                      labelText: 'Choix (séparés par des virgules)',
                    ),
                  ),
                  TextField(
                    key: const Key('prod-supp'),
                    controller: supp,
                    decoration: const InputDecoration(
                      labelText: 'Suppléments (Nom:prix, Nom:prix)',
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Annuler'),
            ),
            FilledButton(
              key: const Key('prod-valider'),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Enregistrer'),
            ),
          ],
        ),
      ),
    );
    if (ok != true || !mounted) return;
    final p = lireMillimes(prix.text);
    if (p == null) return message(context, 'Prix invalide.');
    final t = tva.text.trim().isEmpty ? null : lirePourcentCentiemes(tva.text);
    final vs = [
      for (final v in variantes.text.split(','))
        if (v.trim().isNotEmpty) v.trim(),
    ];
    final sup = <String, int>{};
    for (final part in supp.text.split(',')) {
      if (part.trim().isEmpty) continue;
      final kv = part.split(':');
      final montant = kv.length > 1 ? lireMillimes(kv[1]) : 0;
      if (montant == null) {
        return message(context, 'Supplément invalide : $part');
      }
      sup[kv[0].trim()] = montant;
    }
    final reussi = await tenterAvecAutorisation(context, (aut) async {
      final a = aut ?? s.acteur.value;
      if (existant == null) {
        await s.admin.creerProduit(
          nom: nom.text,
          prix: p,
          categorieId: categorie,
          tauxTvaCentiemes: t,
          variantes: vs,
          supplements: sup,
          acteur: a,
        );
      } else {
        await s.admin.modifierProduit(
          existant.id,
          nom: nom.text,
          prix: p,
          categorieId: categorie,
          tauxTvaCentiemes: t,
          variantes: vs,
          supplements: sup,
          acteur: a,
        );
      }
    });
    if (reussi && mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final s = ServicesScope.of(context);
    final cat = {for (final c in s.catalogue.categories) c.id: c.nom};
    return Scaffold(
      appBar: AppBar(
        title: const Text('Carte'),
        actions: [
          TextButton(
            key: const Key('carte-categorie'),
            onPressed: _categorie,
            child: const Text('+ Catégorie'),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('carte-produit'),
        onPressed: _produit,
        label: const Text('Produit'),
        icon: const Icon(Icons.add),
      ),
      body: ListView(
        children: [
          for (final p in s.catalogue.produits)
            ListTile(
              key: Key('gp-${p.id}'),
              title: Text(p.nom),
              subtitle: Text(
                '${cat[p.categorieId] ?? 'Sans catégorie'}${p.disponible ? '' : ' · EN RUPTURE'}',
              ),
              trailing: Text(dt(p.prix)),
              onTap: () => _produit(existant: p),
              onLongPress: () async {
                await tenterAvecAutorisation(
                  context,
                  (aut) => s.admin.marquerRupture(
                    p.id,
                    p.disponible,
                    acteur: aut ?? s.acteur.value,
                  ),
                );
                if (mounted) setState(() {});
              },
            ),
        ],
      ),
    );
  }
}

// ── Tables ──────────────────────────────────────────────────────────────────

class _EcranTables extends StatefulWidget {
  const _EcranTables();

  @override
  State<_EcranTables> createState() => _EtatTables();
}

class _EtatTables extends State<_EcranTables> {
  Future<void> _ajouter() async {
    final s = ServicesScope.of(context);
    final nom = await demanderTexte(
      context,
      titre: 'Nouvelle table',
      indication: 'Nom (T9, Terrasse 2…)',
    );
    if (nom == null || !mounted) return;
    await tenterAvecAutorisation(context, (aut) async {
      await s.admin.creerTable(nom, acteur: aut ?? s.acteur.value);
    });
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final s = ServicesScope.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tables'),
        actions: [
          TextButton(
            key: const Key('table-ajouter'),
            onPressed: _ajouter,
            child: const Text('+ Table'),
          ),
        ],
      ),
      body: StreamBuilder<List<TableSalle>>(
        stream: s.commandes.suivreTables(),
        builder: (context, snap) => ListView(
          children: [
            for (final t in snap.data ?? const <TableSalle>[])
              ListTile(
                key: Key('gt-${t.id}'),
                title: Text(t.label),
                subtitle: Text('${t.places} places'),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => tenterAvecAutorisation(
                    context,
                    (aut) => s.admin.modifierTable(
                      t.id,
                      actif: false,
                      acteur: aut ?? s.acteur.value,
                    ),
                  ),
                ),
                onTap: () async {
                  final nom = await demanderTexte(
                    context,
                    titre: 'Renommer',
                    valeur: t.label,
                  );
                  if (nom != null && context.mounted) {
                    await tenterAvecAutorisation(
                      context,
                      (aut) => s.admin.modifierTable(
                        t.id,
                        label: nom,
                        acteur: aut ?? s.acteur.value,
                      ),
                    );
                  }
                },
              ),
          ],
        ),
      ),
    );
  }
}

// ── Personnel ───────────────────────────────────────────────────────────────

class _EcranPersonnel extends StatefulWidget {
  const _EcranPersonnel();

  @override
  State<_EcranPersonnel> createState() => _EtatPersonnel();
}

class _EtatPersonnel extends State<_EcranPersonnel> {
  Future<void> _ajouter() async {
    final s = ServicesScope.of(context);
    final nom = TextEditingController();
    final pin = TextEditingController();
    var role = RoleCaisse.serveur;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Nouveau membre'),
          content: SizedBox(
            width: 400,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  key: const Key('pers-nom'),
                  controller: nom,
                  decoration: const InputDecoration(labelText: 'Nom'),
                ),
                DropdownButtonFormField<RoleCaisse>(
                  key: const Key('pers-role'),
                  initialValue: role,
                  decoration: const InputDecoration(labelText: 'Rôle'),
                  items: [
                    for (final r in RoleCaisse.values)
                      DropdownMenuItem(value: r, child: Text(r.libelle)),
                  ],
                  onChanged: (v) => setState(() => role = v!),
                ),
                TextField(
                  key: const Key('pers-pin'),
                  controller: pin,
                  keyboardType: TextInputType.number,
                  maxLength: 4,
                  decoration: const InputDecoration(
                    labelText: 'Code PIN (4 chiffres)',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Annuler'),
            ),
            FilledButton(
              key: const Key('pers-creer'),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Créer'),
            ),
          ],
        ),
      ),
    );
    if (ok != true || !mounted) return;
    await tenterAvecAutorisation(context, (aut) async {
      await s.admin.creerPersonnel(
        nom.text,
        role,
        pin.text,
        acteur: aut ?? s.acteur.value,
      );
    });
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final s = ServicesScope.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Personnel'),
        actions: [
          TextButton(
            key: const Key('pers-ajouter'),
            onPressed: _ajouter,
            child: const Text('+ Membre'),
          ),
        ],
      ),
      body: FutureBuilder<List<Personnel>>(
        future: s.personnel.actifs(),
        builder: (context, snap) => ListView(
          children: [
            for (final p in snap.data ?? const <Personnel>[])
              ListTile(
                key: Key('gp-pers-${p.id}'),
                title: Text(p.nom),
                subtitle: Text(RoleCaisse.depuis(p.role).libelle),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextButton(
                      onPressed: () async {
                        final pin = await demanderTexte(
                          context,
                          titre: 'Nouveau code pour ${p.nom}',
                          indication: '4 chiffres',
                          clavier: TextInputType.number,
                        );
                        if (pin != null && context.mounted) {
                          await tenterAvecAutorisation(
                            context,
                            (aut) => s.personnel.definirPin(
                              p.id,
                              pin,
                              acteur: aut ?? s.acteur.value,
                            ),
                          );
                        }
                      },
                      child: const Text('Code'),
                    ),
                    IconButton(
                      icon: const Icon(Icons.person_off_outlined),
                      onPressed: () async {
                        await tenterAvecAutorisation(
                          context,
                          (aut) => s.admin.modifierPersonnel(
                            p.id,
                            actif: false,
                            acteur: aut ?? s.acteur.value,
                          ),
                        );
                        if (mounted) setState(() {});
                      },
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ── Postes d'impression ─────────────────────────────────────────────────────

class _EcranPostes extends StatefulWidget {
  const _EcranPostes();

  @override
  State<_EcranPostes> createState() => _EtatPostes();
}

class _EtatPostes extends State<_EcranPostes> {
  Future<void> _editer({StationLocale? existant}) async {
    final s = ServicesScope.of(context);
    final nom = TextEditingController(text: existant?.nom);
    final imp = TextEditingController(text: existant?.imprimante);
    final choisies = <String>{
      if (existant != null)
        for (final c in existant.categories.split(','))
          if (c.trim().isNotEmpty) c.trim(),
    };
    var genre = existant?.genre ?? 'printer';
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text(existant == null ? 'Nouveau poste' : existant.nom),
          content: SizedBox(
            width: 460,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    key: const Key('poste-nom'),
                    controller: nom,
                    decoration: const InputDecoration(
                      labelText: 'Nom (Cuisine, Bar…)',
                    ),
                  ),
                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(
                        value: 'printer',
                        label: Text('Imprimante'),
                      ),
                      ButtonSegment(value: 'display', label: Text('Écran')),
                    ],
                    selected: {genre},
                    onSelectionChanged: (v) => setState(() => genre = v.first),
                  ),
                  TextField(
                    key: const Key('poste-imprimante'),
                    controller: imp,
                    decoration: const InputDecoration(
                      labelText: 'Imprimante',
                      helperText: 'tcp:192.168.1.50:9100  ·  win:NOM_DU_PARTAGE  ·  vide pour un écran',
                    ),
                  ),
                  const SizedBox(height: CaisseTokens.espace),
                  const Text(
                    'Catégories servies (aucune cochée = toute la carte)',
                  ),
                  for (final c in s.catalogue.categories)
                    CheckboxListTile(
                      dense: true,
                      value: choisies.contains(c.id),
                      title: Text(c.nom),
                      onChanged: (v) => setState(
                        () => v == true
                            ? choisies.add(c.id)
                            : choisies.remove(c.id),
                      ),
                    ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Annuler'),
            ),
            FilledButton(
              key: const Key('poste-valider'),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Enregistrer'),
            ),
          ],
        ),
      ),
    );
    if (ok != true || !mounted) return;
    await tenterAvecAutorisation(context, (aut) async {
      final a = aut ?? s.acteur.value;
      if (existant == null) {
        await s.admin.creerStation(
          nom.text,
          categories: choisies,
          imprimante: imp.text,
          genre: genre,
          acteur: a,
        );
      } else {
        await s.admin.modifierStation(
          existant.id,
          nom: nom.text,
          categories: choisies,
          imprimante: imp.text,
          acteur: a,
        );
      }
    });
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final s = ServicesScope.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text("Postes d'impression"),
        actions: [
          TextButton(
            key: const Key('poste-ajouter'),
            onPressed: _editer,
            child: const Text('+ Poste'),
          ),
        ],
      ),
      body: FutureBuilder<List<StationLocale>>(
        future: s.admin.stations(),
        builder: (context, snap) => ListView(
          children: [
            for (final p in snap.data ?? const <StationLocale>[])
              ListTile(
                key: Key('poste-${p.id}'),
                title: Text(p.nom),
                subtitle: Text(
                  '${p.genre == 'display'
                      ? 'Écran'
                      : p.imprimante.isEmpty
                      ? 'Aucune imprimante'
                      : p.imprimante}${p.actif ? '' : ' · désactivé'}',
                ),
                trailing: p.genre == 'display'
                    ? null
                    : TextButton(
                        key: Key('poste-test-${p.id}'),
                        onPressed: () => tenter(context, () async {
                          await s.tickets.imprimerTest(p.id);
                          if (context.mounted) {
                            message(context, 'Ticket de test mis en file.');
                          }
                        }),
                        child: const Text('Tester'),
                      ),
                onTap: () => _editer(existant: p),
              ),
          ],
        ),
      ),
    );
  }
}

// ── Réglages ────────────────────────────────────────────────────────────────

class _EcranReglages extends StatefulWidget {
  const _EcranReglages();

  @override
  State<_EcranReglages> createState() => _EtatReglages();
}

class _EtatReglages extends State<_EcranReglages> {
  final _imprimante = TextEditingController();
  int _largeur = 42;
  bool _tiroir = true;
  bool _charge = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_charge) return;
    _charge = true;
    final s = ServicesScope.of(context);
    () async {
      final i = await s.reglages.lire(ReglagesDepot.imprimanteCaisse) ?? '';
      final l = await s.reglages.largeur();
      final t = await s.reglages.tiroirAutomatique();
      if (mounted) {
        setState(() {
          _imprimante.text = i;
          _largeur = l;
          _tiroir = t;
        });
      }
    }();
  }

  @override
  Widget build(BuildContext context) {
    final s = ServicesScope.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Réglages')),
      body: ListView(
        padding: const EdgeInsets.all(CaisseTokens.espace),
        children: [
          TextField(
            key: const Key('reglage-imprimante'),
            controller: _imprimante,
            decoration: const InputDecoration(
              labelText: 'Imprimante de la caisse (addition, rapports, tiroir)',
              helperText: 'tcp:192.168.1.50:9100  ·  win:NOM_DU_PARTAGE',
            ),
          ),
          Row(
            children: [
              FilledButton(
                key: const Key('reglage-enregistrer'),
                onPressed: () => tenterAvecAutorisation(
                  context,
                  (aut) => s.admin.reglerImprimanteCaisse(
                    _imprimante.text,
                    acteur: aut ?? s.acteur.value,
                  ),
                ),
                child: const Text('Enregistrer'),
              ),
              const SizedBox(width: CaisseTokens.espace),
              OutlinedButton(
                key: const Key('reglage-test'),
                onPressed: () => tenter(context, () async {
                  await s.tickets.imprimerTest('caisse');
                  if (context.mounted) {
                    message(context, 'Ticket de test mis en file.');
                  }
                }),
                child: const Text('Imprimer un test'),
              ),
            ],
          ),
          const Divider(height: 32),
          DropdownButtonFormField<int>(
            key: const Key('reglage-largeur'),
            initialValue: _largeur,
            decoration: const InputDecoration(labelText: 'Largeur du ticket'),
            items: const [
              DropdownMenuItem(value: 32, child: Text('58 mm (32 colonnes)')),
              DropdownMenuItem(value: 42, child: Text('80 mm (42 colonnes)')),
              DropdownMenuItem(
                value: 48,
                child: Text('80 mm, petite police (48 colonnes)'),
              ),
            ],
            onChanged: (v) async {
              final ok = await tenterAvecAutorisation(
                context,
                (aut) => s.admin.reglerLargeurTicket(
                  v!,
                  acteur: aut ?? s.acteur.value,
                ),
              );
              if (ok && mounted) setState(() => _largeur = v!);
            },
          ),
          SwitchListTile(
            key: const Key('reglage-tiroir'),
            title: const Text('Ouvrir le tiroir à chaque règlement en espèces'),
            value: _tiroir,
            onChanged: (v) async {
              final ok = await tenterAvecAutorisation(
                context,
                (aut) => s.admin.reglerTiroirAutomatique(
                  v,
                  acteur: aut ?? s.acteur.value,
                ),
              );
              if (ok && mounted) setState(() => _tiroir = v);
            },
          ),
        ],
      ),
    );
  }
}

// ── Sauvegardes ─────────────────────────────────────────────────────────────

Future<Directory> dossierSauvegardes() async {
  final base = await getApplicationDocumentsDirectory();
  return Directory(
    '${base.path}${Platform.pathSeparator}GuestoCaisse${Platform.pathSeparator}sauvegardes',
  );
}

class _EcranSauvegardes extends StatefulWidget {
  const _EcranSauvegardes();

  @override
  State<_EcranSauvegardes> createState() => _EtatSauvegardes();
}

class _EtatSauvegardes extends State<_EcranSauvegardes> {
  @override
  Widget build(BuildContext context) {
    final s = ServicesScope.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Sauvegardes'),
        actions: [
          TextButton(
            key: const Key('sauvegarder'),
            onPressed: () async {
              await tenter(context, () async {
                final f = await s.sauvegarde.sauvegarder(
                  await dossierSauvegardes(),
                );
                if (context.mounted) message(context, 'Sauvegarde : ${f.path}');
              });
              if (mounted) setState(() {});
            },
            child: const Text('Sauvegarder maintenant'),
          ),
        ],
      ),
      body: FutureBuilder<List<File>>(
        future: dossierSauvegardes().then(s.sauvegarde.lister),
        builder: (context, snap) {
          final l = snap.data ?? const <File>[];
          return ListView(
            children: [
              const ListTile(
                title: Text(
                  "La caisse se sauvegarde toute seule toutes les heures. Copiez ce dossier sur une clé USB ou un disque externe.",
                ),
              ),
              for (final f in l)
                ListTile(
                  dense: true,
                  title: Text(f.uri.pathSegments.last),
                  subtitle: Text('${(f.lengthSync() / 1024).round()} Ko'),
                ),
            ],
          );
        },
      ),
    );
  }
}
