import 'package:flutter/material.dart';
import 'package:guesto_core/guesto_core.dart';

import '../data/base.dart';
import '../data/catalogue.dart';
import '../data/depot_base.dart';
import '../data/services.dart';
import '../data/tickets_depot.dart';
import '../theme/caisse_tokens.dart';
import 'apercu.dart';
import 'dialogue_encaissement.dart';
import 'dialogue_options.dart';
import 'dialogues_table.dart';
import 'ecran_partage.dart';
import 'outils.dart';

/// Écran de vente, trois zones FIXES (plan §9.3) : le ticket à gauche, les
/// catégories et produits au centre, les actions en bas. Rien ne se déplace
/// d'une vente à l'autre.
class EcranVente extends StatefulWidget {
  const EcranVente({super.key, required this.commandeId, required this.table});

  final String commandeId;
  final TableSalle table;

  @override
  State<EcranVente> createState() => _EtatEcranVente();
}

class _EtatEcranVente extends State<EcranVente> {
  String? _categorie; // null = toute la carte

  @override
  Widget build(BuildContext context) {
    final s = ServicesScope.of(context);
    return StreamBuilder<Commande>(
      stream: s.commandes.suivre(widget.commandeId),
      builder: (context, snap) {
        final commande = snap.data;
        if (commande == null) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        return Scaffold(
          appBar: AppBar(
            title: Text(
              '${widget.table.label} · ticket n° ${numeroAffiche(commande)}',
            ),
            actions: [
              Center(
                child: Padding(
                  padding: const EdgeInsets.only(right: CaisseTokens.espace),
                  child: Text(
                    StatutCommande.depuisSql(commande.statut).libelle,
                    key: const Key('statut'),
                  ),
                ),
              ),
            ],
          ),
          body: Row(
            children: [
              SizedBox(
                width: CaisseTokens.largeurTicket,
                child: _Ticket(commande: commande),
              ),
              const VerticalDivider(width: 1),
              Expanded(
                child: Column(
                  children: [
                    _Categories(
                      choisie: _categorie,
                      onChoix: (c) => setState(() => _categorie = c),
                    ),
                    Expanded(
                      child: _GrilleProduits(
                        commande: commande,
                        categorie: _categorie,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          bottomNavigationBar: _BarreActions(
            commande: commande,
            table: widget.table,
          ),
        );
      },
    );
  }
}

class _Categories extends StatelessWidget {
  const _Categories({required this.choisie, required this.onChoix});

  final String? choisie;
  final ValueChanged<String?> onChoix;

  @override
  Widget build(BuildContext context) {
    final cat = ServicesScope.of(context).catalogue.categories;
    return SizedBox(
      height: CaisseTokens.touche,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.all(CaisseTokens.espace / 2),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: ChoiceChip(
              key: const Key('categorie-toutes'),
              label: const Text('Tout'),
              selected: choisie == null,
              onSelected: (_) => onChoix(null),
            ),
          ),
          for (final c in cat)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: ChoiceChip(
                key: Key('categorie-${c.id}'),
                label: Text(c.nom),
                selected: choisie == c.id,
                onSelected: (_) => onChoix(c.id),
              ),
            ),
        ],
      ),
    );
  }
}

class _GrilleProduits extends StatelessWidget {
  const _GrilleProduits({required this.commande, required this.categorie});

  final Commande commande;
  final String? categorie;

  @override
  Widget build(BuildContext context) {
    final s = ServicesScope.of(context);
    final close = StatutCommande.depuisSql(commande.statut).estClose;
    final maintenant = s.horloge();
    final produits = s.catalogue.produitsDe(categorie);
    return GridView.extent(
      padding: const EdgeInsets.all(CaisseTokens.espace),
      maxCrossAxisExtent: 180,
      mainAxisSpacing: CaisseTokens.espace,
      crossAxisSpacing: CaisseTokens.espace,
      childAspectRatio: 1.25,
      children: [
        for (final p in produits)
          Stack(
            children: [
              Positioned.fill(
                child: FilledButton.tonal(
                  key: Key('produit-${p.id}'),
                  style: FilledButton.styleFrom(
                    backgroundColor: CaisseTokens.surfaceHaute,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: CaisseTokens.surface,
                    side: const BorderSide(color: CaisseTokens.contour),
                  ),
                  // UN appui = UNE unité ajoutée (plan §9.3), sans options.
                  onPressed: close
                      ? null
                      : () => tenter(context, () async {
                          await s.commandes.ajouterArticle(
                            commandeId: commande.id,
                            produitId: p.id,
                            acteur: s.acteur.value,
                          );
                        }),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        p.nom,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        dt(s.catalogue.prixPour(p, maintenant)),
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: CaisseTokens.accent,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              // Produit à options (parfums, suppléments) : un bouton à part, pour
              // que l'appui rapide reste un seul appui.
              if (variantesDe(p).isNotEmpty || supplementsDe(p).isNotEmpty)
                Positioned(
                  top: 0,
                  right: 0,
                  child: IconButton(
                    key: Key('options-${p.id}'),
                    tooltip: 'Options',
                    icon: const Icon(Icons.tune),
                    onPressed: close
                        ? null
                        : () async {
                            final c = await demanderOptions(context, p);
                            if (c == null || !context.mounted) return;
                            await tenter(context, () async {
                              await s.commandes.ajouterArticle(
                                commandeId: commande.id,
                                produitId: p.id,
                                variante: c.variante,
                                supplements: c.supplements,
                                note: c.note,
                                acteur: s.acteur.value,
                              );
                            });
                          },
                  ),
                ),
            ],
          ),
      ],
    );
  }
}

class _Ticket extends StatelessWidget {
  const _Ticket({required this.commande});

  final Commande commande;

  @override
  Widget build(BuildContext context) {
    final s = ServicesScope.of(context);
    final close = StatutCommande.depuisSql(commande.statut).estClose;
    return Column(
      children: [
        Expanded(
          child: StreamBuilder<List<LigneCommandeLocale>>(
            stream: s.commandes.suivreLignes(commande.id),
            builder: (context, snap) {
              final lignes = [
                for (final l in snap.data ?? const <LigneCommandeLocale>[])
                  if (!l.rejetee) l,
              ];
              if (lignes.isEmpty) {
                return const Center(child: Text('Ticket vide'));
              }
              return ListView.separated(
                itemCount: lignes.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (_, i) =>
                    _LigneTicket(ligne: lignes[i], fige: close),
              );
            },
          ),
        ),
        const Divider(height: 1),
        Padding(
          padding: const EdgeInsets.all(CaisseTokens.espace),
          child: Column(
            children: [
              if (commande.remiseMontant > 0)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Remise'),
                    Text(
                      '- ${dt(commande.remiseMontant)}',
                      key: const Key('remise-note'),
                    ),
                  ],
                ),
              if (commande.fraisLivraison > 0)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Livraison'),
                    Text(dt(commande.fraisLivraison)),
                  ],
                ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Total', style: Theme.of(context).textTheme.titleLarge),
                  // Le total rétrécit plutôt que de déborder.
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        dt(commande.total),
                        key: const Key('total'),
                        style: const TextStyle(
                          fontSize: CaisseTokens.totalGeant,
                          fontWeight: FontWeight.w800,
                          color: CaisseTokens.accent,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _LigneTicket extends StatelessWidget {
  const _LigneTicket({required this.ligne, required this.fige});

  final LigneCommandeLocale ligne;
  final bool fige;

  @override
  Widget build(BuildContext context) {
    final s = ServicesScope.of(context);
    final acteur = s.acteur.value;
    final net = LigneCommande(
      prixUnitaire: ligne.prixUnitaire,
      quantite: ligne.quantite,
      remise: ligne.remise,
      offerte: ligne.offert,
    ).net;

    Future<void> menu(String action) async {
      switch (action) {
        case 'offrir':
          await tenterAvecAutorisation(
            context,
            (aut) => s.commandes.offrirLigne(
              ligne.id,
              offert: !ligne.offert,
              acteur: acteur,
              autorisePar: aut,
            ),
          );
        case 'remise':
          final v = await demanderTexte(
            context,
            titre: 'Remise sur « ${ligne.nom} » (%)',
            indication: 'Pourcentage',
            clavier: const TextInputType.numberWithOptions(decimal: true),
          );
          final pct = v == null ? null : lirePourcentCentiemes(v);
          if (pct != null && context.mounted) {
            await tenterAvecAutorisation(
              context,
              (aut) => s.commandes.remiseLigne(
                ligne.id,
                pourcentCentiemes: pct,
                acteur: acteur,
                autorisePar: aut,
              ),
            );
          }
        case 'annuler':
          final m = await demanderTexte(
            context,
            titre: 'Annuler « ${ligne.nom} »',
            indication: 'Motif (obligatoire)',
          );
          if (m != null && context.mounted) {
            await tenterAvecAutorisation(
              context,
              (aut) => s.commandes.annulerLigne(
                ligne.id,
                m,
                acteur: acteur,
                autorisePar: aut,
              ),
            );
          }
        case 'convive':
          final nom = await demanderTexte(
            context,
            titre: 'Convive de « ${ligne.nom} »',
            indication: 'Prénom (vide = personne)',
            valeur: ligne.convive,
          );
          if (nom != null && context.mounted) {
            await tenterAvecAutorisation(
              context,
              (aut) => s.commandes.assignerConvive(
                ligne.id,
                nom,
                acteur: aut ?? acteur,
              ),
            );
          }
      }
    }

    final detail = [
      if (ligne.convive != null) '👤 ${ligne.convive}',
      if (ligne.offert) 'Offert',
      if (ligne.remise > 0) 'Remise ${dt(ligne.remise)}',
      if (ligne.note != null) ligne.note!,
    ].join(' · ');

    Widget bouton(Key k, IconData icone, VoidCallback? f) => IconButton(
      key: k,
      icon: Icon(icone),
      constraints: const BoxConstraints.tightFor(
        width: CaisseTokens.toucheMin,
        height: CaisseTokens.toucheMin,
      ),
      onPressed: f,
    );

    return Padding(
      key: Key('ligne-${ligne.id}'),
      padding: const EdgeInsets.only(left: CaisseTokens.espace),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(ligne.nom, maxLines: 2, overflow: TextOverflow.ellipsis),
                if (detail.isNotEmpty)
                  Text(
                    detail,
                    style: Theme.of(context).textTheme.bodySmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ),
          ),
          bouton(
            Key('moins-${ligne.id}'),
            Icons.remove_circle_outline,
            fige || ligne.quantite <= 1
                ? null
                : () => tenterAvecAutorisation(
                    context,
                    (aut) => s.commandes.changerQuantite(
                      ligne.id,
                      ligne.quantite - 1,
                      acteur: acteur,
                      autorisePar: aut,
                    ),
                  ),
          ),
          SizedBox(
            width: 28,
            child: Text(
              '${ligne.quantite}',
              key: Key('qte-${ligne.id}'),
              textAlign: TextAlign.center,
            ),
          ),
          bouton(
            Key('plus-${ligne.id}'),
            Icons.add_circle_outline,
            fige
                ? null
                : () => tenter(
                    context,
                    () => s.commandes.changerQuantite(
                      ligne.id,
                      ligne.quantite + 1,
                      acteur: acteur,
                    ),
                  ),
          ),
          SizedBox(width: 88, child: Text(dt(net), textAlign: TextAlign.end)),
          if (!fige)
            PopupMenuButton<String>(
              key: Key('menu-${ligne.id}'),
              onSelected: menu,
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: 'offrir',
                  child: Text(ligne.offert ? 'Annuler « offert »' : 'Offrir'),
                ),
                const PopupMenuItem(
                  value: 'remise',
                  child: Text('Remise en %'),
                ),
                const PopupMenuItem(value: 'convive', child: Text('Convive…')),
                const PopupMenuItem(
                  value: 'annuler',
                  child: Text('Annuler la ligne'),
                ),
              ],
            )
          else
            const SizedBox(width: 48),
        ],
      ),
    );
  }
}

class _BarreActions extends StatelessWidget {
  const _BarreActions({required this.commande, required this.table});

  final Commande commande;
  final TableSalle table;

  @override
  Widget build(BuildContext context) {
    final s = ServicesScope.of(context);
    final statut = StatutCommande.depuisSql(commande.statut);
    final r = s.catalogue.restaurant;
    final parcours = ParcoursCommande(
      sansConfirmationServeur: r?.sansConfirmationServeur ?? false,
      sansPreparation: r?.sansPreparation ?? false,
      sansPrete: r?.sansPrete ?? false,
    );
    final etape = parcours.prochaineEtapeManuelle(statut);
    final close = statut.estClose;

    Widget bt(Key k, String texte, VoidCallback? f) => Padding(
      padding: const EdgeInsets.only(right: CaisseTokens.espace),
      child: OutlinedButton(key: k, onPressed: f, child: Text(texte)),
    );

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(CaisseTokens.espace),
        child: Row(
          children: [
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    if (etape != null)
                      bt(
                        const Key('etape-suivante'),
                        etape.libelle,
                        () => tenter(
                          context,
                          () => s.commandes.avancer(commande.id, etape.vers),
                        ),
                      ),
                    StreamBuilder<int>(
                      stream: s.tickets.suivreAEnvoyer(commande.id),
                      builder: (context, snap) {
                        final reste = snap.data ?? 0;
                        return bt(
                          const Key('envoyer-cuisine'),
                          reste == 0 ? 'Envoyé' : 'Envoyer en cuisine ($reste)',
                          close || reste == 0
                              ? null
                              : () async {
                                  EnvoiCuisine? e;
                                  final ok = await tenter(context, () async {
                                    e = await s.tickets.envoyerEnCuisine(
                                      commande.id,
                                      acteur: s.acteur.value,
                                    );
                                  });
                                  if (ok && context.mounted && e != null) {
                                    message(
                                      context,
                                      'Envoyé : ${e!.plats} plat(s) sur ${e!.bons} bon(s)'
                                      '${e!.nonRoutes > 0 ? ' — ${e!.nonRoutes} ligne(s) sans poste' : ''}',
                                    );
                                  }
                                },
                        );
                      },
                    ),
                    bt(const Key('addition'), 'Addition', () async {
                      String? t;
                      final ok = await tenter(context, () async {
                        t = await s.tickets.imprimerAddition(
                          commande.id,
                          acteur: s.acteur.value,
                        );
                      });
                      if (ok && context.mounted && t != null) {
                        await afficherApercu(
                          context,
                          titre: 'Addition imprimée',
                          texte: t!,
                        );
                      }
                    }),
                    bt(
                      const Key('partager'),
                      'Partager',
                      close ? null : () => ouvrirPartage(context, commande),
                    ),
                    bt(
                      const Key('deplacer'),
                      'Déplacer',
                      close ? null : () => ouvrirTransfert(context, commande),
                    ),
                    bt(
                      const Key('regrouper'),
                      'Regrouper',
                      close
                          ? null
                          : () => ouvrirRegroupement(context, commande),
                    ),
                    bt(
                      const Key('remise-commande'),
                      'Remise',
                      close
                          ? null
                          : () async {
                              final v = await demanderTexte(
                                context,
                                titre: 'Remise sur la note (%)',
                                indication: 'Pourcentage',
                                clavier: const TextInputType.numberWithOptions(
                                  decimal: true,
                                ),
                              );
                              final pct = v == null
                                  ? null
                                  : lirePourcentCentiemes(v);
                              if (pct != null && context.mounted) {
                                await tenterAvecAutorisation(
                                  context,
                                  (aut) => s.commandes.remiseCommande(
                                    commande.id,
                                    pourcentCentiemes: pct,
                                    acteur: s.acteur.value,
                                    autorisePar: aut,
                                  ),
                                );
                              }
                            },
                    ),
                  ],
                ),
              ),
            ),
            // Le plus gros bouton de l'écran (plan §9.3).
            SizedBox(
              width: 280,
              height: CaisseTokens.touche,
              child: FilledButton(
                key: const Key('encaisser'),
                onPressed: close
                    ? null
                    : () async {
                        final paye = await ouvrirEncaissement(
                          context,
                          commande,
                        );
                        if (paye && context.mounted) {
                          final c = await s.commandes.lire(commande.id);
                          if (StatutCommande.depuisSql(c.statut).estClose &&
                              context.mounted) {
                            Navigator.of(context).pop();
                          }
                        }
                      },
                child: Text('Encaisser ${dt(commande.total)}'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
