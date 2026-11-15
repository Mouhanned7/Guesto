import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:guesto_core/guesto_core.dart';

import '../data/base.dart';
import '../data/catalogue.dart';
import '../data/depot_base.dart';
import '../data/reglages_depot.dart';
import 'cloud_api.dart';
import 'serialisation.dart';

/// Où en est la synchronisation, pour l'écran.
class EtatSync {
  const EtatSync({
    this.lie = false,
    this.enLigne,
    this.enAttente = 0,
    this.enCours = false,
    this.derniereReussite,
    this.derniereErreur,
  });

  /// La caisse est-elle rattachée à un restaurant du cloud ?
  final bool lie;

  /// `null` tant qu'on n'a pas essayé.
  final bool? enLigne;

  /// Éléments pas encore reçus par le cloud.
  final int enAttente;
  final bool enCours;
  final DateTime? derniereReussite;
  final String? derniereErreur;

  EtatSync copie({
    bool? lie,
    Object? enLigne = _rien,
    int? enAttente,
    bool? enCours,
    DateTime? derniereReussite,
    Object? derniereErreur = _rien,
  }) => EtatSync(
    lie: lie ?? this.lie,
    enLigne: identical(enLigne, _rien) ? this.enLigne : enLigne as bool?,
    enAttente: enAttente ?? this.enAttente,
    enCours: enCours ?? this.enCours,
    derniereReussite: derniereReussite ?? this.derniereReussite,
    derniereErreur: identical(derniereErreur, _rien)
        ? this.derniereErreur
        : derniereErreur as String?,
  );
}

const _rien = Object();

class ResultatPush {
  const ResultatPush({
    this.envoyes = 0,
    this.echecs = 0,
    this.horsLigne = false,
    this.nonLie = false,
  });
  final int envoyes;
  final int echecs;
  final bool horsLigne;
  final bool nonLie;
}

/// Synchronisation avec le cloud.
///
///  * **Montée** : chaque écriture locale a laissé une ligne dans `sync_outbox`
///    (dans sa transaction). On regroupe par COMMANDE, on envoie la commande
///    entière (idempotent), et on ne retire de la file que ce que le cloud a
///    confirmé. Une réponse perdue = un renvoi sans danger.
///  * **Descente** : la configuration (carte, tables, personnel…) est un
///    instantané complet ; les commandes des convives arrivent par curseur.
///
/// Les écritures de descente ne passent JAMAIS par l'outbox (sinon on
/// renverrait au cloud ce qu'il vient de nous donner).
class MoteurSync extends DepotBase {
  MoteurSync(
    super.db,
    this.api,
    this.reglages,
    this.catalogue, {
    super.horloge,
    this.tailleLot = 100,
  });

  final CloudApi api;
  final ReglagesDepot reglages;
  final Catalogue catalogue;
  final int tailleLot;

  static const cleRestaurant = 'cloud_restaurant';
  static const cleAppareil = 'cloud_appareil';
  static const cleVersionConfig = 'cloud_version_config';
  static const cleCurseurCommandes = 'cloud_curseur_commandes';

  final ValueNotifier<EtatSync> etat = ValueNotifier(const EtatSync());

  bool _pousse = false;

  // ── Liaison ───────────────────────────────────────────────────────────────

  Future<String?> restaurantCloud() => reglages.lire(cleRestaurant);

  /// Rattache cette caisse à un restaurant du cloud. La première
  /// synchronisation de la configuration remplace alors les données locales
  /// (démo comprise), sauf si la base contient déjà des ventes.
  Future<void> lier(String restaurantId) async {
    await reglages.ecrireSansEnvoi(cleRestaurant, restaurantId);
    if (await reglages.lire(cleAppareil) == null) {
      await reglages.ecrireSansEnvoi(cleAppareil, nouvelId());
    }
    await _rafraichirEtat(lie: true);
  }

  Future<void> delier() async {
    await (db.delete(db.reglages)..where(
          (r) => r.cle.isIn([
            cleRestaurant,
            cleVersionConfig,
            cleCurseurCommandes,
          ]),
        ))
        .go();
    await _rafraichirEtat(lie: false);
  }

  Future<int> enAttente() async {
    final n = db.syncOutbox.id.count();
    final r = await (db.selectOnly(db.syncOutbox)..addColumns([n])).getSingle();
    return r.read(n) ?? 0;
  }

  /// Recalcule l'état affiché (liaison, éléments en attente).
  Future<void> rafraichirEtat() => _rafraichirEtat();

  Future<void> _rafraichirEtat({
    bool? lie,
    Object? enLigne = _rien,
    Object? erreur = _rien,
    bool? enCours,
    DateTime? reussite,
  }) async {
    etat.value = etat.value.copie(
      lie: lie ?? (await restaurantCloud()) != null,
      enAttente: await enAttente(),
      enLigne: enLigne,
      derniereErreur: erreur,
      enCours: enCours,
      derniereReussite: reussite,
    );
  }

  // ── Montée ────────────────────────────────────────────────────────────────

  static const _ignorees = {
    'servers',
    'reglages',
    'print_jobs',
    'restaurants',
    'pointages',
    'appareils',
  };

  /// Tables de stock envoyées telles quelles (le cloud en garde une copie pour le
  /// back-office). Ordre = ordre d'envoi (les parents avant leurs enfants).
  static const _tablesStock = [
    'fournisseurs',
    'ingredients',
    'achats',
    'achat_lignes',
    'recettes',
    'mouvements_stock',
  ];

  /// Envoie ce qui attend. Ne lève jamais : une panne réseau est un résultat.
  Future<ResultatPush> pousser() async {
    if (_pousse) return const ResultatPush();
    final restaurant = await restaurantCloud();
    final appareil = await reglages.lire(cleAppareil);
    if (restaurant == null || appareil == null) {
      return const ResultatPush(nonLie: true);
    }

    _pousse = true;
    await _rafraichirEtat(enCours: true);
    try {
      final lignes = await (db.select(
        db.syncOutbox,
      )..orderBy([(o) => OrderingTerm.asc(o.id)])).get();

      // Ce qui ne part jamais (configuration, matériel) : on vide la file.
      final inutiles = [
        for (final o in lignes)
          if (_ignorees.contains(o.entite)) o.id,
      ];
      if (inutiles.isNotEmpty) {
        await (db.delete(
          db.syncOutbox,
        )..where((o) => o.id.isIn(inutiles))).go();
      }

      // Regroupement par élément envoyable : (type, id) → lignes d'outbox.
      final groupes = <String, _Groupe>{};
      Future<void> ajouter(
        String type,
        String id,
        int outboxId, {
        String? entite,
        bool suppression = false,
      }) async {
        final g = (groupes['$type|$id'] ??= _Groupe(type, id));
        g.outbox.add(outboxId);
        g.entite ??= entite;
        // Une suppression n'est envoyée que si la ligne n'existe plus ; un
        // `upsert` ultérieur la remplace.
        g.suppression = suppression;
      }

      for (final o in lignes.where((o) => !_ignorees.contains(o.entite))) {
        switch (o.entite) {
          case 'orders':
            await ajouter('commande', o.entiteId, o.id);
          case 'order_items':
            final l = await (db.select(
              db.orderItems,
            )..where((x) => x.id.equals(o.entiteId))).getSingleOrNull();
            if (l != null) await ajouter('commande', l.commandeId, o.id);
          case 'payments':
            final p = await (db.select(
              db.payments,
            )..where((x) => x.id.equals(o.entiteId))).getSingleOrNull();
            if (p != null) await ajouter('commande', p.commandeId, o.id);
          case 'caisse_sessions':
            await ajouter('session', o.entiteId, o.id);
          case 'caisse_mouvements':
            await ajouter('mouvement', o.entiteId, o.id);
          case 'caisse_operations':
            await ajouter('operation', o.entiteId, o.id);
          case 'remboursements':
            await ajouter('remboursement', o.entiteId, o.id);
          case 'products':
            await ajouter('produit', o.entiteId, o.id);
          case 'fournisseurs' ||
              'ingredients' ||
              'achats' ||
              'achat_lignes' ||
              'recettes' ||
              'mouvements_stock':
            await ajouter(
              'stock',
              o.entiteId,
              o.id,
              entite: o.entite,
              suppression: o.op == 'delete',
            );
        }
      }

      // Une ligne d'outbox dont la cible a disparu n'a rien à envoyer.
      final connues = {for (final g in groupes.values) ...g.outbox};
      final orphelines = [
        for (final o in lignes)
          if (!_ignorees.contains(o.entite) && !connues.contains(o.id)) o.id,
      ];
      if (orphelines.isNotEmpty) {
        await (db.delete(
          db.syncOutbox,
        )..where((o) => o.id.isIn(orphelines))).go();
      }

      // Dépendances : la session avant les commandes, les commandes avant le
      // journal qui les cite.
      const priorite = {
        'session': 0,
        'produit': 1,
        'commande': 2,
        'remboursement': 3,
        'mouvement': 4,
        'operation': 5,
        'stock': 6,
      };
      int sousPriorite(_Groupe g) =>
          g.type == 'stock' ? _tablesStock.indexOf(g.entite ?? '') : 0;
      final ordonnes = groupes.values.toList()
        ..sort((a, b) {
          var c = priorite[a.type]!.compareTo(priorite[b.type]!);
          if (c == 0) c = sousPriorite(a).compareTo(sousPriorite(b));
          return c != 0 ? c : a.outbox.first.compareTo(b.outbox.first);
        });

      var envoyes = 0;
      var echecs = 0;
      for (var i = 0; i < ordonnes.length; i += tailleLot) {
        final lot = ordonnes.sublist(
          i,
          (i + tailleLot).clamp(0, ordonnes.length),
        );
        final elements = <ElementEnvoi>[];
        final presents = <_Groupe>[];
        for (final g in lot) {
          final e = await _construire(g);
          if (e == null) {
            await (db.delete(
              db.syncOutbox,
            )..where((o) => o.id.isIn(g.outbox))).go();
          } else {
            elements.add(e);
            presents.add(g);
          }
        }
        if (elements.isEmpty) continue;

        final List<ResultatEnvoi> res;
        try {
          res = await api.pousser(
            appareil: appareil,
            restaurantId: restaurant,
            elements: elements,
          );
        } on ErreurReseau catch (e) {
          await _rafraichirEtat(
            enLigne: false,
            erreur: e.message,
            enCours: false,
          );
          return ResultatPush(
            envoyes: envoyes,
            echecs: echecs,
            horsLigne: true,
          );
        } on ErreurCloud catch (e) {
          // Le cloud refuse tout le lot : chaque élément garde SON erreur.
          for (final g in presents) {
            echecs++;
            await (db.update(
              db.syncOutbox,
            )..where((o) => o.id.isIn(g.outbox))).write(
              SyncOutboxCompanion.custom(
                tentatives: db.syncOutbox.tentatives + const Constant(1),
                derniereErreur: Variable(e.message),
              ),
            );
          }
          await _rafraichirEtat(
            enLigne: true,
            erreur: e.message,
            enCours: false,
          );
          return ResultatPush(envoyes: envoyes, echecs: echecs);
        }

        final parCle = {for (final r in res) '${r.type}|${r.id}': r};
        for (final g in presents) {
          final r = parCle['${g.type}|${g.id}'];
          if (r != null && r.ok) {
            await (db.delete(
              db.syncOutbox,
            )..where((o) => o.id.isIn(g.outbox))).go();
            envoyes++;
          } else {
            echecs++;
            await (db.update(
              db.syncOutbox,
            )..where((o) => o.id.isIn(g.outbox))).write(
              SyncOutboxCompanion.custom(
                tentatives: db.syncOutbox.tentatives + const Constant(1),
                derniereErreur: Variable(
                  r?.message ?? 'Pas de réponse du cloud pour cet élément',
                ),
              ),
            );
          }
        }
      }
      await _rafraichirEtat(
        enLigne: true,
        erreur: echecs == 0
            ? null
            : '$echecs élément(s) refusé(s) par le cloud',
        enCours: false,
        reussite: echecs == 0 ? horloge() : null,
      );
      return ResultatPush(envoyes: envoyes, echecs: echecs);
    } finally {
      _pousse = false;
      if (etat.value.enCours) await _rafraichirEtat(enCours: false);
    }
  }

  Future<ElementEnvoi?> _construire(_Groupe g) async {
    switch (g.type) {
      case 'commande':
        final o = await (db.select(
          db.orders,
        )..where((x) => x.id.equals(g.id))).getSingleOrNull();
        if (o == null) return null;
        final lignes =
            await (db.select(db.orderItems)
                  ..where((l) => l.commandeId.equals(g.id))
                  ..orderBy([
                    (l) => OrderingTerm.asc(l.creeLe),
                    (_) =>
                        OrderingTerm.asc(const CustomExpression<int>('rowid')),
                  ]))
                .get();
        final reglements =
            await (db.select(db.payments)
                  ..where((p) => p.commandeId.equals(g.id))
                  ..orderBy([(p) => OrderingTerm.asc(p.creeLe)]))
                .get();
        return ElementEnvoi(
          type: 'commande',
          id: g.id,
          data: commandeVersCloud(o, lignes, reglements),
        );
      case 'session':
        final s = await (db.select(
          db.caisseSessions,
        )..where((x) => x.id.equals(g.id))).getSingleOrNull();
        if (s == null) return null;
        final fige = s.rapportFige == null
            ? null
            : jsonDecode(s.rapportFige!) as Map<String, Object?>;
        return ElementEnvoi(
          type: 'session',
          id: g.id,
          data: sessionVersCloud(s, fige),
        );
      case 'mouvement':
        final m = await (db.select(
          db.caisseMouvements,
        )..where((x) => x.id.equals(g.id))).getSingleOrNull();
        return m == null
            ? null
            : ElementEnvoi(
                type: 'mouvement',
                id: g.id,
                data: mouvementVersCloud(m),
              );
      case 'remboursement':
        final r = await (db.select(
          db.remboursements,
        )..where((x) => x.id.equals(g.id))).getSingleOrNull();
        return r == null
            ? null
            : ElementEnvoi(
                type: 'remboursement',
                id: g.id,
                data: remboursementVersCloud(r),
              );
      case 'produit':
        final p = await (db.select(
          db.products,
        )..where((x) => x.id.equals(g.id))).getSingleOrNull();
        return p == null
            ? null
            : ElementEnvoi(
                type: 'produit',
                id: g.id,
                data: {'disponible': p.disponible},
              );
      case 'stock':
        final table = g.entite;
        if (table == null || !_tablesStock.contains(table)) return null;
        final ligne = await db
            .customSelect(
              'SELECT * FROM $table WHERE id = ?',
              variables: [Variable<String>(g.id)],
            )
            .getSingleOrNull();
        if (ligne == null) {
          return g.suppression
              ? ElementEnvoi(
                  type: 'stock',
                  id: g.id,
                  data: {
                    'table': table,
                    'supprime': true,
                    'row': {'id': g.id},
                  },
                )
              : null;
        }
        return ElementEnvoi(
          type: 'stock',
          id: g.id,
          data: {'table': table, 'row': Map<String, Object?>.from(ligne.data)},
        );
      case 'operation':
        final o = await (db.select(
          db.caisseOperations,
        )..where((x) => x.id.equals(g.id))).getSingleOrNull();
        return o == null
            ? null
            : ElementEnvoi(
                type: 'operation',
                id: g.id,
                data: operationVersCloud(o),
              );
    }
    return null;
  }

  // ── Descente : configuration ──────────────────────────────────────────────

  int _millimes(Object? v) => lireMillimes('${v ?? '0'}') ?? 0;

  /// Taux `'19'` ou `'19.00'` → centièmes de pour cent (1900).
  int _centiemes(Object? v) => (lireMillimes('${v ?? '19'}') ?? 19000) ~/ 10;

  /// Tire l'instantané de configuration. Renvoie `true` si quelque chose a
  /// changé. Les lignes absentes de l'instantané sont DÉSACTIVÉES, jamais
  /// supprimées : des commandes les référencent.
  Future<bool> tirerConfig() async {
    final restaurant = await restaurantCloud();
    if (restaurant == null) return false;

    final Map<String, Object?> snap;
    try {
      snap = await api.tirerConfig(restaurant);
    } on ErreurReseau catch (e) {
      await _rafraichirEtat(enLigne: false, erreur: e.message);
      return false;
    } on ErreurCloud catch (e) {
      await _rafraichirEtat(enLigne: true, erreur: e.message);
      return false;
    }
    final version = snap['version'] as String?;
    if (version != null && version == await reglages.lire(cleVersionConfig)) {
      await _rafraichirEtat(enLigne: true);
      return false;
    }

    final r = snap['restaurant']! as Map<String, Object?>;
    final idCloud = r['id']! as String;

    await db.transaction(() async {
      final locaux = await db.select(db.restaurants).get();
      final autre = locaux.where((x) => x.id != idCloud).isNotEmpty;
      if (autre) {
        final n = db.orders.id.count();
        final ventes =
            (await (db.selectOnly(
              db.orders,
            )..addColumns([n])).getSingle()).read(n) ??
            0;
        if (ventes > 0) {
          throw const RegleCaisseException(
            "Cette caisse contient des ventes d'un autre restaurant : liaison refusée.",
          );
        }
        // Base de démonstration : on repart de zéro (ordre inverse des clés étrangères).
        await db.delete(db.happyHours).go();
        await db.delete(db.stations).go();
        await db.delete(db.products).go();
        await db.delete(db.categories).go();
        await db.delete(db.servers).go();
        await db.delete(db.salleTables).go();
        await db.delete(db.restaurants).go();
      }

      await db
          .into(db.restaurants)
          .insertOnConflictUpdate(
            RestaurantsCompanion.insert(
              id: idCloud,
              nom: r['nom']! as String,
              tvaTauxDefaut: Value(_centiemes(r['tva_taux_defaut'])),
              fraisLivraisonDefaut: Value(
                _millimes(r['frais_livraison_defaut']),
              ),
              fuseau: Value((r['fuseau'] as String?) ?? 'Africa/Tunis'),
              sansConfirmationServeur: Value(
                r['sans_confirmation_serveur'] == true,
              ),
              sansPreparation: Value(r['sans_preparation'] == true),
              sansPrete: Value(r['sans_prete'] == true),
            ),
          );

      final tables = (snap['tables']! as List<Object?>)
          .cast<Map<String, Object?>>();
      for (final t in tables) {
        await db
            .into(db.salleTables)
            .insertOnConflictUpdate(
              SalleTablesCompanion.insert(
                id: t['id']! as String,
                label: t['label']! as String,
                places: Value((t['places'] as int?) ?? 2),
                actif: Value(t['actif'] != false),
                ordre: Value((t['ordre'] as int?) ?? 0),
              ),
            );
      }
      await (db.update(db.salleTables)..where(
            (x) => x.id.isNotIn([for (final t in tables) t['id']! as String]),
          ))
          .write(const SalleTablesCompanion(actif: Value(false)));

      final categories = (snap['categories']! as List<Object?>)
          .cast<Map<String, Object?>>();
      for (final c in categories) {
        await db
            .into(db.categories)
            .insertOnConflictUpdate(
              CategoriesCompanion.insert(
                id: c['id']! as String,
                nom: c['nom']! as String,
                ordre: Value((c['ordre'] as int?) ?? 0),
                actif: Value(c['actif'] != false),
              ),
            );
      }
      await (db.update(db.categories)..where(
            (x) =>
                x.id.isNotIn([for (final c in categories) c['id']! as String]),
          ))
          .write(const CategoriesCompanion(actif: Value(false)));

      final produits = (snap['products']! as List<Object?>)
          .cast<Map<String, Object?>>();
      for (final p in produits) {
        await db
            .into(db.products)
            .insertOnConflictUpdate(
              ProductsCompanion.insert(
                id: p['id']! as String,
                categorieId: Value(p['categorie_id'] as String?),
                nom: p['nom']! as String,
                prix: _millimes(p['prix']),
                prixPromo: Value(
                  p['prix_promo'] == null ? null : _millimes(p['prix_promo']),
                ),
                tauxTva: Value(
                  p['taux_tva'] == null ? null : _centiemes(p['taux_tva']),
                ),
                disponible: Value(p['disponible'] != false),
                ordre: Value((p['ordre'] as int?) ?? 0),
              ),
            );
      }
      await (db.update(db.products)..where(
            (x) => x.id.isNotIn([for (final p in produits) p['id']! as String]),
          ))
          .write(const ProductsCompanion(disponible: Value(false)));

      final plages = (snap['happy_hours']! as List<Object?>)
          .cast<Map<String, Object?>>();
      await db.delete(db.happyHours).go(); // aucune clé étrangère : on remplace
      for (final h in plages) {
        await db
            .into(db.happyHours)
            .insert(
              HappyHoursCompanion.insert(
                id: h['id']! as String,
                nom: h['nom']! as String,
                jours: Value((h['jours'] as String?) ?? ''),
                debut: h['debut']! as String,
                fin: h['fin']! as String,
                pourcent: _centiemes(h['pourcent']),
                categories: Value((h['categories'] as String?) ?? ''),
                actif: Value(h['actif'] != false),
              ),
            );
      }

      // Postes : le cloud décide du nom et des catégories ; l'IMPRIMANTE reste
      // locale (c'est du matériel de ce restaurant, pas de la configuration).
      final postes = (snap['stations']! as List<Object?>)
          .cast<Map<String, Object?>>();
      for (final s in postes) {
        final id = s['id']! as String;
        final existant = await (db.select(
          db.stations,
        )..where((x) => x.id.equals(id))).getSingleOrNull();
        await db
            .into(db.stations)
            .insertOnConflictUpdate(
              StationsCompanion.insert(
                id: id,
                nom: s['nom']! as String,
                genre: Value((s['genre'] as String?) ?? 'printer'),
                categories: Value((s['categories'] as String?) ?? ''),
                imprimante: Value(existant?.imprimante ?? ''),
                actif: Value(s['actif'] != false),
                ordre: Value((s['ordre'] as int?) ?? 0),
              ),
            );
      }
      await (db.update(db.stations)..where(
            (x) => x.id.isNotIn([for (final s in postes) s['id']! as String]),
          ))
          .write(const StationsCompanion(actif: Value(false)));

      final personnel = (snap['personnel']! as List<Object?>)
          .cast<Map<String, Object?>>();
      for (final p in personnel) {
        await db
            .into(db.servers)
            .insertOnConflictUpdate(
              ServersCompanion.insert(
                id: p['id']! as String,
                nom: p['nom']! as String,
                role: Value((p['role'] as String?) ?? 'serveur'),
                pinHash: Value(p['pin_hash'] as String?),
                actif: Value(p['actif'] != false),
              ),
            );
      }
      await (db.update(db.servers)..where(
            (x) =>
                x.id.isNotIn([for (final p in personnel) p['id']! as String]),
          ))
          .write(const ServersCompanion(actif: Value(false)));

      if (version != null) {
        await reglages.ecrireSansEnvoi(cleVersionConfig, version);
      }
    });

    await catalogue.charger();
    await _rafraichirEtat(enLigne: true, erreur: null, reussite: horloge());
    return true;
  }

  // ── Descente : commandes des convives ─────────────────────────────────────

  /// Commandes nées dans le cloud. Renvoie le nombre appliqué. Règles :
  ///  * une commande créée sur la caisse n'est JAMAIS réécrite par le cloud ;
  ///  * une commande qui porte des changements locaux pas encore envoyés
  ///    garde ses changements (ils partiront, le cloud en tiendra compte).
  Future<int> tirerCommandes() async {
    final restaurant = await restaurantCloud();
    if (restaurant == null) return 0;
    var appliquees = 0;

    for (var page = 0; page < 20; page++) {
      final depuis = await reglages.lire(cleCurseurCommandes);
      final LotCommandes lot;
      try {
        lot = await api.tirerCommandes(restaurant, depuis: depuis);
      } on ErreurReseau catch (e) {
        await _rafraichirEtat(enLigne: false, erreur: e.message);
        return appliquees;
      }
      for (final c in lot.commandes) {
        if (await _appliquerCommandeCloud(c)) appliquees++;
      }
      final curseur = lot.curseur;
      if (curseur == null) break;
      await reglages.ecrireSansEnvoi(cleCurseurCommandes, curseur);
      if (lot.commandes.length < 200 || curseur == depuis) break;
    }
    await _rafraichirEtat(enLigne: true);
    return appliquees;
  }

  DateTime? _date(Object? v) => v == null ? null : DateTime.parse('$v').toUtc();

  Future<bool> _appliquerCommandeCloud(Map<String, Object?> c) async {
    final o = c['order']! as Map<String, Object?>;
    final id = o['id']! as String;

    final locale = await (db.select(
      db.orders,
    )..where((x) => x.id.equals(id))).getSingleOrNull();
    if (locale != null && locale.origine == 'caisse') return false;
    if (locale != null && await _aDesChangementsLocaux(id)) return false;

    final table = await (db.select(
      db.salleTables,
    )..where((t) => t.id.equals(o['table_id']! as String))).getSingleOrNull();
    if (table == null) return false; // la carte n'est pas (encore) synchronisée

    final items = (c['items']! as List<Object?>).cast<Map<String, Object?>>();
    final reglements = (c['payments']! as List<Object?>)
        .cast<Map<String, Object?>>();

    await db.transaction(() async {
      final numero =
          (o['order_number'] as int?) ??
          locale?.numero ??
          await _prochainNumero();
      await db
          .into(db.orders)
          .insertOnConflictUpdate(
            OrdersCompanion.insert(
              id: id,
              tableId: table.id,
              serveurId: Value(o['server_id'] as String?),
              numero: numero,
              statut: Value(o['status']! as String),
              statutPaiement: Value(
                (o['payment_status'] as String?) ?? 'unpaid',
              ),
              canal: Value((o['canal'] as String?) ?? 'sur_place'),
              couverts: Value((o['guest_count'] as int?) ?? 1),
              remiseMontant: Value(_millimes(o['remise_montant'])),
              remiseMotif: Value(o['remise_motif'] as String?),
              fraisLivraison: Value(_millimes(o['frais_livraison'])),
              adresseLivraison: Value(o['adresse_livraison'] as String?),
              origine: const Value('cloud'),
              creeLe: _date(o['created_at']) ?? horloge(),
              soumisLe: Value(_date(o['submitted_at'])),
              confirmeLe: Value(_date(o['confirmed_at'])),
              preparationLe: Value(_date(o['preparing_at'])),
              serviLe: Value(_date(o['served_at'])),
              payeLe: Value(_date(o['paid_at'])),
              annuleLe: Value(_date(o['cancelled_at'])),
            ),
          );

      for (final l in items) {
        final lid = l['id']! as String;
        final deja = await (db.select(
          db.orderItems,
        )..where((x) => x.id.equals(lid))).getSingleOrNull();
        await db
            .into(db.orderItems)
            .insertOnConflictUpdate(
              OrderItemsCompanion.insert(
                id: lid,
                commandeId: id,
                produitId: Value(l['product_id'] as String?),
                nom: l['product_name']! as String,
                prixUnitaire: _millimes(l['unit_price']),
                tauxTva: Value(_centiemes(l['tva_taux'])),
                quantite: Value((l['qty'] as int?) ?? 1),
                note: Value(l['note'] as String?),
                remise: Value(_millimes(l['remise_montant'])),
                offert: Value(l['offert'] == true),
                // `pending` (ajout du convive à valider) compte dans le total côté
                // SQL : seule `rejected` sort. Même règle ici.
                rejetee: Value(l['item_status'] == 'rejected'),
                motifAnnulation: Value(l['annule_motif'] as String?),
                convive: Value(l['convive'] as String?),
                quantiteEnvoyee: Value(deja?.quantiteEnvoyee ?? 0),
                creeLe: _date(l['created_at']) ?? horloge(),
              ),
            );
      }

      for (final p in reglements) {
        await db
            .into(db.payments)
            .insertOnConflictUpdate(
              PaymentsCompanion.insert(
                id: p['id']! as String,
                commandeId: id,
                moyen: p['provider']! as String,
                etat: Value(p['state']! as String),
                montant: _millimes(p['amount']),
                pourboire: Value(_millimes(p['pourboire'])),
                encaisseParId: const Value(null),
                nomEncaisseur: Value(p['nom_encaisseur'] as String?),
                note: Value(p['note'] as String?),
                creeLe: _date(p['created_at']) ?? horloge(),
              ),
            );
      }

      // Total recalculé ICI, par les règles du paquet partagé.
      final lignes = await (db.select(
        db.orderItems,
      )..where((x) => x.commandeId.equals(id))).get();
      final cmd = await (db.select(
        db.orders,
      )..where((x) => x.id.equals(id))).getSingle();
      final total = totalCommande(
        [
          for (final l in lignes)
            LigneCommande(
              prixUnitaire: l.prixUnitaire,
              quantite: l.quantite,
              remise: l.remise,
              offerte: l.offert,
              rejetee: l.rejetee,
              tauxTvaCentiemes: l.tauxTva,
            ),
        ],
        remiseCommande: cmd.remiseMontant,
        fraisLivraison: cmd.fraisLivraison,
      );
      await (db.update(db.orders)..where((x) => x.id.equals(id))).write(
        OrdersCompanion(total: Value(total)),
      );
    });
    return true;
  }

  Future<int> _prochainNumero() async {
    final m = db.orders.numero.max();
    final r = await (db.selectOnly(db.orders)..addColumns([m])).getSingle();
    return (r.read(m) ?? 0) + 1;
  }

  /// Des changements locaux n'ont pas encore été envoyés pour cette commande.
  Future<bool> _aDesChangementsLocaux(String commandeId) async {
    final r = await db
        .customSelect(
          'SELECT 1 FROM sync_outbox WHERE '
          "(entite = 'orders' AND entite_id = ?1) "
          "OR (entite = 'order_items' AND entite_id IN (SELECT id FROM order_items WHERE commande_id = ?1)) "
          "OR (entite = 'payments' AND entite_id IN (SELECT id FROM payments WHERE commande_id = ?1)) "
          'LIMIT 1',
          variables: [Variable<String>(commandeId)],
        )
        .get();
    return r.isNotEmpty;
  }

  // ── Un tour complet ───────────────────────────────────────────────────────

  /// Pousse, puis tire la configuration (si [config]) et les commandes.
  Future<void> synchroniser({bool config = false}) async {
    if (await restaurantCloud() == null) return;
    final p = await pousser();
    if (p.horsLigne) return;
    if (config) {
      try {
        await tirerConfig();
      } on RegleCaisseException catch (e) {
        await _rafraichirEtat(erreur: e.message);
        return;
      }
    }
    await tirerCommandes();
    await _rafraichirEtat();
  }
}

class _Groupe {
  _Groupe(this.type, this.id);
  final String type;
  final String id;
  final List<int> outbox = [];

  /// Pour le stock : la table d'origine, et s'il s'agit d'une suppression.
  String? entite;
  bool suppression = false;
}
