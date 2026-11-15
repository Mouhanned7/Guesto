import 'dart:async';

import 'package:flutter/material.dart';
import 'package:guesto_lan/guesto_lan.dart';

import 'lan_session.dart';

/// Une commande en salle, via la caisse : prendre les plats, envoyer en cuisine,
/// faire avancer la commande, demander l'addition ou l'encaissement.
class EcranLanCommande extends StatefulWidget {
  const EcranLanCommande({super.key, required this.commandeId});
  final String commandeId;

  @override
  State<EcranLanCommande> createState() => _EtatCommande();
}

class _EtatCommande extends State<EcranLanCommande> {
  final _s = LanSession.instance;
  LanCommande? _commande;
  LanCarte? _carte;
  String? _categorie;
  StreamSubscription<LanEvenement>? _flux;
  bool _occupe = false;

  ClientLan get _c => _s.client!;

  @override
  void initState() {
    super.initState();
    _charger();
    _flux = _c.evenements().listen((e) {
      if (e.type == 'salle' && mounted) _rafraichir();
    }, onError: (_) {});
  }

  @override
  void dispose() {
    _flux?.cancel();
    super.dispose();
  }

  Future<void> _charger() async {
    try {
      final r = await Future.wait([_c.commande(widget.commandeId), _c.carte()]);
      if (mounted) {
        setState(() {
          _commande = r[0] as LanCommande;
          _carte = r[1] as LanCarte;
        });
      }
    } on ErreurLan catch (e) {
      _message(e.message);
    }
  }

  Future<void> _rafraichir() async {
    try {
      final c = await _c.commande(widget.commandeId);
      if (mounted) setState(() => _commande = c);
    } on ErreurLan {
      // La commande a pu être payée ou regroupée : l'écran se ferme au prochain tour.
    }
  }

  void _message(String texte) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(texte)));
  }

  /// Exécute un appel ; si la caisse répond « droit insuffisant », demande le code
  /// d'un responsable et recommence AVEC lui.
  Future<void> _agir(Future<LanCommande> Function(String? pinResponsable) appel) async {
    if (_occupe) return;
    setState(() => _occupe = true);
    try {
      LanCommande c;
      try {
        c = await appel(null);
      } on ErreurLan catch (e) {
        if (!e.droit || !mounted) rethrow;
        final pin = await _demanderPin();
        if (pin == null) return;
        c = await appel(pin);
      }
      if (mounted) setState(() => _commande = c);
    } on ErreurLan catch (e) {
      _message(e.message);
    } finally {
      if (mounted) setState(() => _occupe = false);
    }
  }

  Future<String?> _demanderPin() {
    final c = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Autorisation du responsable'),
        content: TextField(key: const Key('lan-auto-pin'), controller: c, autofocus: true, keyboardType: TextInputType.number, maxLength: 4, obscureText: true, decoration: const InputDecoration(hintText: 'Code du responsable')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Annuler')),
          FilledButton(key: const Key('lan-auto-ok'), onPressed: () => Navigator.pop(ctx, c.text), child: const Text('Autoriser')),
        ],
      ),
    );
  }

  Future<String?> _demanderTexte(String titre, String indication) {
    final c = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(titre),
        content: TextField(controller: c, autofocus: true, decoration: InputDecoration(hintText: indication)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Annuler')),
          FilledButton(onPressed: () => Navigator.pop(ctx, c.text), child: const Text('Valider')),
        ],
      ),
    );
  }

  Future<void> _ajouter(LanProduit p, {bool avecOptions = false}) async {
    String? variante;
    var supplements = const <String, int>{};
    String? note;
    if (avecOptions) {
      final choix = await showDialog<({String? variante, Map<String, int> supplements, String? note})>(
        context: context,
        builder: (_) => _DialogueOptions(produit: p),
      );
      if (choix == null) return;
      variante = choix.variante;
      supplements = choix.supplements;
      note = choix.note;
    }
    await _agir((_) => _c.ajouterArticle(widget.commandeId, p.id, variante: variante, supplements: supplements, note: note));
  }

  @override
  Widget build(BuildContext context) {
    final cmd = _commande;
    final carte = _carte;
    if (cmd == null || carte == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    final close = cmd.statut == 'paid' || cmd.statut == 'cancelled';
    final lignes = [for (final l in cmd.lignes) if (!l.rejetee) l];
    final produits = [for (final p in carte.produits) if (_categorie == null || p.categorieId == _categorie) p];
    return Scaffold(
      appBar: AppBar(
        title: Text('${cmd.tableLabel} · n° ${cmd.numero}'),
        actions: [Center(child: Padding(padding: const EdgeInsets.only(right: 12), child: Text(_libelleStatut(cmd.statut), key: const Key('lan-statut'))))],
      ),
      body: Column(
        children: [
          Expanded(
            flex: 5,
            child: lignes.isEmpty
                ? const Center(child: Text('Ticket vide'))
                : ListView.separated(
                    itemCount: lignes.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (_, i) {
                      final l = lignes[i];
                      return ListTile(
                        key: Key('lan-ligne-${l.id}'),
                        title: Text('${l.quantite} × ${l.nom}'),
                        subtitle: Text([if (l.note != null) l.note!, if (l.quantiteEnvoyee > 0) 'envoyé ${l.quantiteEnvoyee}', if (l.quantitePrete > 0) 'prêt ${l.quantitePrete}'].join(' · ')),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(dtLan(l.total)),
                            if (!close) ...[
                              IconButton(
                                key: Key('lan-moins-${l.id}'),
                                icon: const Icon(Icons.remove_circle_outline),
                                onPressed: l.quantite <= 1 ? null : () => _agir((pin) => _c.changerQuantite(l.id, l.quantite - 1, autorisationPin: pin)),
                              ),
                              IconButton(
                                key: Key('lan-plus-${l.id}'),
                                icon: const Icon(Icons.add_circle_outline),
                                onPressed: () => _agir((pin) => _c.changerQuantite(l.id, l.quantite + 1, autorisationPin: pin)),
                              ),
                              IconButton(
                                key: Key('lan-annuler-${l.id}'),
                                icon: const Icon(Icons.delete_outline),
                                onPressed: () async {
                                  final m = await _demanderTexte('Annuler « ${l.nom} »', 'Motif (obligatoire)');
                                  if (m != null) await _agir((pin) => _c.annulerLigne(l.id, m, autorisationPin: pin));
                                },
                              ),
                            ],
                          ],
                        ),
                      );
                    },
                  ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [Text('Total', style: Theme.of(context).textTheme.titleMedium), Text(dtLan(cmd.total), key: const Key('lan-total'), style: Theme.of(context).textTheme.titleLarge)],
            ),
          ),
          if (!close) ...[
            SizedBox(
              height: 48,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                children: [
                  Padding(padding: const EdgeInsets.all(4), child: ChoiceChip(label: const Text('Tout'), selected: _categorie == null, onSelected: (_) => setState(() => _categorie = null))),
                  for (final c in carte.categories)
                    Padding(padding: const EdgeInsets.all(4), child: ChoiceChip(key: Key('lan-cat-${c.id}'), label: Text(c.nom), selected: _categorie == c.id, onSelected: (_) => setState(() => _categorie = c.id))),
                ],
              ),
            ),
            Expanded(
              flex: 4,
              child: GridView.extent(
                padding: const EdgeInsets.all(8),
                maxCrossAxisExtent: 130,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                childAspectRatio: 1.2,
                children: [
                  for (final p in produits)
                    Stack(
                      children: [
                        Positioned.fill(
                          child: FilledButton.tonal(
                            key: Key('lan-produit-${p.id}'),
                            style: FilledButton.styleFrom(padding: const EdgeInsets.all(4)),
                            onPressed: _occupe ? null : () => _ajouter(p),
                            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Text(p.nom, textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis), Text(dtLan(p.prix), style: Theme.of(context).textTheme.labelSmall)]),
                          ),
                        ),
                        if (p.aDesOptions)
                          Positioned(top: -4, right: -4, child: IconButton(key: Key('lan-options-${p.id}'), icon: const Icon(Icons.tune, size: 18), onPressed: _occupe ? null : () => _ajouter(p, avecOptions: true))),
                      ],
                    ),
                ],
              ),
            ),
            SafeArea(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.all(8),
                child: Row(
                  children: [
                    FilledButton(key: const Key('lan-envoyer'), onPressed: _occupe ? null : () => _agir((_) => _c.envoyerEnCuisine(widget.commandeId)), child: const Text('Envoyer en cuisine')),
                    const SizedBox(width: 8),
                    if (cmd.prochaineEtape != null)
                      OutlinedButton(key: const Key('lan-etape'), onPressed: _occupe ? null : () => _agir((_) => _c.avancer(widget.commandeId, cmd.prochaineEtape!.vers)), child: Text(cmd.prochaineEtape!.libelle)),
                    const SizedBox(width: 8),
                    OutlinedButton(
                      key: const Key('lan-addition'),
                      onPressed: _occupe
                          ? null
                          : () async {
                              try {
                                await _c.demanderAddition(widget.commandeId);
                                _message('Addition imprimée à la caisse.');
                              } on ErreurLan catch (e) {
                                _message(e.message);
                              }
                            },
                      child: const Text('Addition'),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton(
                      key: const Key('lan-encaisser'),
                      onPressed: _occupe
                          ? null
                          : () async {
                              try {
                                await _c.demanderEncaissement(widget.commandeId);
                                _message('La caisse est prévenue.');
                              } on ErreurLan catch (e) {
                                _message(e.message);
                              }
                            },
                      child: const Text("Demander l'encaissement"),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _libelleStatut(String s) => switch (s) {
        'confirmed' => 'Confirmée',
        'preparing' => 'En préparation',
        'served' => 'Prête',
        'paid' => 'Payée',
        'cancelled' => 'Annulée',
        'pending_confirmation' => 'À confirmer',
        _ => s,
      };
}

class _DialogueOptions extends StatefulWidget {
  const _DialogueOptions({required this.produit});
  final LanProduit produit;

  @override
  State<_DialogueOptions> createState() => _EtatOptions();
}

class _EtatOptions extends State<_DialogueOptions> {
  String? _variante;
  final Map<String, int> _supp = {};
  final _note = TextEditingController();

  @override
  Widget build(BuildContext context) {
    var extra = 0;
    for (final s in widget.produit.supplements) {
      extra += s.prix * (_supp[s.nom] ?? 0);
    }
    return AlertDialog(
      title: Text(widget.produit.nom),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (widget.produit.variantes.isNotEmpty)
              Wrap(
                spacing: 8,
                children: [for (final v in widget.produit.variantes) ChoiceChip(label: Text(v), selected: _variante == v, onSelected: (_) => setState(() => _variante = _variante == v ? null : v))],
              ),
            for (final s in widget.produit.supplements)
              Row(
                children: [
                  Expanded(child: Text('${s.nom}${s.prix > 0 ? '  + ${dtLan(s.prix)}' : ''}')),
                  IconButton(icon: const Icon(Icons.remove_circle_outline), onPressed: (_supp[s.nom] ?? 0) > 0 ? () => setState(() => _supp[s.nom] = _supp[s.nom]! - 1) : null),
                  Text('${_supp[s.nom] ?? 0}'),
                  IconButton(icon: const Icon(Icons.add_circle_outline), onPressed: (_supp[s.nom] ?? 0) < 9 ? () => setState(() => _supp[s.nom] = (_supp[s.nom] ?? 0) + 1) : null),
                ],
              ),
            TextField(controller: _note, decoration: const InputDecoration(labelText: 'Note')),
            const SizedBox(height: 8),
            Text('Prix : ${dtLan(widget.produit.prix + extra)}'),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annuler')),
        FilledButton(
          onPressed: () => Navigator.pop(context, (variante: _variante, supplements: {for (final e in _supp.entries) if (e.value > 0) e.key: e.value}, note: _note.text.trim().isEmpty ? null : _note.text.trim())),
          child: const Text('Ajouter'),
        ),
      ],
    );
  }
}
