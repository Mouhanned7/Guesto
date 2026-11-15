import 'package:drift/drift.dart';
import 'package:guesto_core/guesto_core.dart';

import 'base.dart';
import 'catalogue.dart';
import 'commandes_depot.dart';
import 'depot_base.dart';

/// Une ligne d'une réception de marchandises.
class LigneReception {
  const LigneReception({
    required this.ingredientId,
    required this.quantite,
    required this.coutUnitaire,
  });
  final String ingredientId;

  /// Millièmes d'unité (1,250 kg = 1250).
  final int quantite;

  /// Millimes par unité entière.
  final int coutUnitaire;
}

/// Un ingrédient avec ce qu'il vaut en stock.
class IngredientValorise {
  const IngredientValorise(this.ingredient, this.valeur);
  final Ingredient ingredient;

  /// Stock × coût moyen, en millimes.
  final int valeur;
}

/// Le coût matière d'un produit : ce que coûtent les ingrédients d'UNE portion.
class CoutProduit {
  const CoutProduit({
    required this.produit,
    required this.cout,
    required this.prixHt,
    required this.complet,
  });
  final Produit produit;

  /// Millimes.
  final int cout;

  /// Prix de vente HORS TAXE (le coût matière se compare au HT), millimes.
  final int prixHt;

  /// Faux si un ingrédient de la recette n'a pas encore de coût connu.
  final bool complet;

  int get marge => prixHt - cout;

  /// Part du prix HT consommée par la matière, en centièmes de pour cent
  /// (35,00 % = 3500). `null` si le prix est nul.
  int? get ratioCentiemes =>
      prixHt <= 0 ? null : divRound(cout * 10000, prixHt);
}

/// Stock : ingrédients, fiches techniques, réceptions, pertes, inventaire.
///
/// Le stock d'un ingrédient est la SOMME de ses mouvements (`mouvements_stock`) ;
/// la colonne `stock` n'en est que le cumul, tenu à jour dans la même
/// transaction. Quantités en millièmes d'unité, coûts en millimes par unité :
/// aucun `double`.
///
/// La VENTE déstocke à l'encaissement final (commande `paid`), une seule fois
/// par commande. Un produit dont un ingrédient tombe à zéro est rendu
/// indisponible automatiquement, et remis à la carte quand le stock revient.
class StockDepot extends DepotBase {
  StockDepot(super.db, this.commandes, this.catalogue, {super.horloge}) {
    commandes.surCommandePayee = deduireCommande;
  }

  final CommandesDepot commandes;
  final Catalogue catalogue;

  static const _cleRuptures = 'stock_ruptures_auto';

  // ── Lecture ───────────────────────────────────────────────────────────────

  Stream<List<Ingredient>> suivreIngredients() =>
      (db.select(db.ingredients)
            ..where((i) => i.actif.equals(true))
            ..orderBy([(i) => OrderingTerm.asc(i.nom)]))
          .watch();

  Future<List<Ingredient>> ingredients() =>
      (db.select(db.ingredients)
            ..where((i) => i.actif.equals(true))
            ..orderBy([(i) => OrderingTerm.asc(i.nom)]))
          .get();

  /// Ingrédients à ou sous leur seuil d'alerte.
  Future<List<Ingredient>> alertes() async => [
    for (final i in await ingredients())
      if (i.stock <= i.seuil) i,
  ];

  Stream<List<Ingredient>> suivreAlertes() => suivreIngredients().map(
    (l) => [
      for (final i in l)
        if (i.stock <= i.seuil) i,
    ],
  );

  Future<List<MouvementStock>> mouvements(
    String ingredientId, {
    int limite = 100,
  }) =>
      (db.select(db.mouvementsStock)
            ..where((m) => m.ingredientId.equals(ingredientId))
            ..orderBy([
              (m) => OrderingTerm.desc(m.creeLe),
              (_) => OrderingTerm.desc(const CustomExpression<int>('rowid')),
            ])
            ..limit(limite))
          .get();

  /// Stock valorisé : Σ stock × coût moyen.
  Future<int> valeurTotale() async {
    var t = 0;
    for (final i in await ingredients()) {
      t += _valeur(i);
    }
    return t;
  }

  int _valeur(Ingredient i) =>
      i.stock <= 0 ? 0 : divRound(i.stock * i.coutMoyen, 1000);

  Future<List<IngredientValorise>> valorises() async => [
    for (final i in await ingredients()) IngredientValorise(i, _valeur(i)),
  ];

  // ── Ingrédients et fiches techniques ──────────────────────────────────────

  Future<String> creerIngredient({
    required String nom,
    String unite = 'pièce',
    int seuil = 0,
    int coutMoyen = 0,
    int stockInitial = 0,
    String? fournisseurId,
    Acteur? acteur,
  }) async {
    exiger(acteur, ActionCaisse.gererStock);
    final n = nom.trim();
    if (n.isEmpty) {
      throw const RegleCaisseException(
        "Le nom de l'ingrédient est obligatoire.",
      );
    }
    if (seuil < 0 || coutMoyen < 0 || stockInitial < 0) {
      throw const RegleCaisseException(
        'Une quantité ou un coût ne peut pas être négatif.',
      );
    }
    return db.transaction(() async {
      final deja =
          await (db.select(db.ingredients)
                ..where((i) => i.nom.equals(n) & i.actif.equals(true)))
              .getSingleOrNull();
      if (deja != null) {
        throw RegleCaisseException('Un ingrédient « $n » existe déjà.');
      }
      final id = nouvelId();
      await db
          .into(db.ingredients)
          .insert(
            IngredientsCompanion.insert(
              id: id,
              nom: n,
              unite: Value(unite),
              seuil: Value(seuil),
              coutMoyen: Value(coutMoyen),
              fournisseurId: Value(fournisseurId),
            ),
          );
      await enfiler('ingredients', id);
      if (stockInitial > 0) {
        await _mouvement(
          id,
          'ajustement',
          stockInitial,
          note: 'stock initial',
          acteur: acteur,
        );
      }
      return id;
    });
  }

  Future<void> modifierIngredient(
    String id, {
    String? nom,
    String? unite,
    int? seuil,
    String? fournisseurId,
    bool? actif,
    Acteur? acteur,
  }) async {
    exiger(acteur, ActionCaisse.gererStock);
    await db.transaction(() async {
      await (db.update(db.ingredients)..where((i) => i.id.equals(id))).write(
        IngredientsCompanion(
          nom: nom == null ? const Value.absent() : Value(nom.trim()),
          unite: unite == null ? const Value.absent() : Value(unite),
          seuil: seuil == null ? const Value.absent() : Value(seuil),
          fournisseurId: fournisseurId == null
              ? const Value.absent()
              : Value(fournisseurId),
          actif: actif == null ? const Value.absent() : Value(actif),
        ),
      );
      await enfiler('ingredients', id);
    });
  }

  /// Définit la fiche technique d'un produit : ce qu'UNE portion consomme.
  /// Remplace l'ancienne fiche. Quantités en millièmes d'unité.
  Future<void> definirRecette(
    String produitId,
    Map<String, int> parIngredient, {
    Acteur? acteur,
  }) async {
    exiger(acteur, ActionCaisse.gererStock);
    if (parIngredient.values.any((q) => q <= 0)) {
      throw const RegleCaisseException(
        'Une quantité de recette doit être positive.',
      );
    }
    await db.transaction(() async {
      final anciennes = await (db.select(
        db.recettes,
      )..where((r) => r.produitId.equals(produitId))).get();
      for (final r in anciennes) {
        await (db.delete(db.recettes)..where((x) => x.id.equals(r.id))).go();
        await enfiler('recettes', r.id, op: 'delete');
      }
      for (final e in parIngredient.entries) {
        final id = nouvelId();
        await db
            .into(db.recettes)
            .insert(
              RecettesCompanion.insert(
                id: id,
                produitId: produitId,
                ingredientId: e.key,
                quantite: e.value,
              ),
            );
        await enfiler('recettes', id);
      }
      await recalculerRuptures();
    });
  }

  Future<List<({LigneRecette ligne, Ingredient ingredient})>> recetteDe(
    String produitId,
  ) async {
    final lignes = await (db.select(
      db.recettes,
    )..where((r) => r.produitId.equals(produitId))).get();
    final sortie = <({LigneRecette ligne, Ingredient ingredient})>[];
    for (final l in lignes) {
      final i = await (db.select(
        db.ingredients,
      )..where((x) => x.id.equals(l.ingredientId))).getSingle();
      sortie.add((ligne: l, ingredient: i));
    }
    return sortie;
  }

  // ── Mouvements ────────────────────────────────────────────────────────────

  /// Écrit un mouvement ET met à jour le cumul, dans la transaction appelante.
  Future<void> _mouvement(
    String ingredientId,
    String type,
    int quantite, {
    int? coutUnitaire,
    String? reference,
    String? note,
    Acteur? acteur,
  }) async {
    final id = nouvelId();
    await db
        .into(db.mouvementsStock)
        .insert(
          MouvementsStockCompanion.insert(
            id: id,
            ingredientId: ingredientId,
            type: type,
            quantite: quantite,
            coutUnitaire: Value(coutUnitaire),
            reference: Value(reference),
            note: Value(note),
            acteurNom: Value(acteur?.nom ?? Acteur.compteRestaurant),
            creeLe: horloge(),
          ),
        );
    final ing = await (db.select(
      db.ingredients,
    )..where((i) => i.id.equals(ingredientId))).getSingle();
    await (db.update(db.ingredients)..where((i) => i.id.equals(ingredientId)))
        .write(IngredientsCompanion(stock: Value(ing.stock + quantite)));
    await enfiler('mouvements_stock', id);
    await enfiler('ingredients', ingredientId);
  }

  /// Réception de marchandises : le stock monte, le coût moyen pondéré se
  /// recalcule. `coutMoyen = (stock × coût + reçu × coût d'achat) / (stock + reçu)`.
  Future<String> recevoir({
    String? fournisseurId,
    String? reference,
    required List<LigneReception> lignes,
    Acteur? acteur,
  }) async {
    exiger(acteur, ActionCaisse.gererStock);
    if (lignes.isEmpty) {
      throw const RegleCaisseException(
        'Une réception contient au moins une ligne.',
      );
    }
    if (lignes.any((l) => l.quantite <= 0 || l.coutUnitaire < 0)) {
      throw const RegleCaisseException(
        'Quantité positive et coût non négatif obligatoires.',
      );
    }
    return db.transaction(() async {
      final achatId = nouvelId();
      var total = 0;
      await db
          .into(db.achats)
          .insert(
            AchatsCompanion.insert(
              id: achatId,
              fournisseurId: Value(fournisseurId),
              reference: Value(normaliserNote(reference)),
              acteurNom: Value(acteur?.nom ?? Acteur.compteRestaurant),
              creeLe: horloge(),
            ),
          );
      for (final l in lignes) {
        final ing = await (db.select(
          db.ingredients,
        )..where((i) => i.id.equals(l.ingredientId))).getSingleOrNull();
        if (ing == null) {
          throw const RegleCaisseException('Ingrédient introuvable.');
        }
        final enStock = ing.stock < 0 ? 0 : ing.stock;
        final nouveauCout = enStock + l.quantite == 0
            ? l.coutUnitaire
            : divRound(
                enStock * ing.coutMoyen + l.quantite * l.coutUnitaire,
                enStock + l.quantite,
              );
        await (db.update(db.ingredients)..where((i) => i.id.equals(ing.id)))
            .write(IngredientsCompanion(coutMoyen: Value(nouveauCout)));
        await _mouvement(
          ing.id,
          'achat',
          l.quantite,
          coutUnitaire: l.coutUnitaire,
          reference: achatId,
          acteur: acteur,
        );
        final ligneId = nouvelId();
        await db
            .into(db.achatLignes)
            .insert(
              AchatLignesCompanion.insert(
                id: ligneId,
                achatId: achatId,
                ingredientId: ing.id,
                quantite: l.quantite,
                coutUnitaire: l.coutUnitaire,
              ),
            );
        await enfiler('achat_lignes', ligneId);
        total += divRound(l.quantite * l.coutUnitaire, 1000);
      }
      await (db.update(db.achats)..where((a) => a.id.equals(achatId))).write(
        AchatsCompanion(total: Value(total)),
      );
      await enfiler('achats', achatId);
      await recalculerRuptures();
      return achatId;
    });
  }

  /// Perte ou casse : sort du stock, motif obligatoire, nominatif.
  Future<void> declarerPerte(
    String ingredientId,
    int quantite,
    String? motif, {
    Acteur? acteur,
  }) async {
    exiger(acteur, ActionCaisse.gererStock);
    final m = normaliserNote(motif);
    if (m == null) {
      throw const RegleCaisseException(
        'Le motif est obligatoire pour déclarer une perte.',
      );
    }
    if (quantite <= 0) {
      throw const RegleCaisseException(
        'La quantité perdue doit être positive.',
      );
    }
    await db.transaction(() async {
      await _mouvement(
        ingredientId,
        'perte',
        -quantite,
        note: m,
        acteur: acteur,
      );
      await recalculerRuptures();
    });
  }

  /// Inventaire physique : pour chaque ingrédient compté, un mouvement
  /// `inventaire` égal à l'écart (compté − théorique). Renvoie les écarts non
  /// nuls, par ingrédient.
  Future<Map<String, int>> inventaire(
    Map<String, int> comptes, {
    String? note,
    Acteur? acteur,
  }) async {
    exiger(acteur, ActionCaisse.gererStock);
    if (comptes.values.any((q) => q < 0)) {
      throw const RegleCaisseException(
        'Une quantité comptée ne peut pas être négative.',
      );
    }
    return db.transaction(() async {
      final ref = nouvelId();
      final ecarts = <String, int>{};
      for (final e in comptes.entries) {
        final ing = await (db.select(
          db.ingredients,
        )..where((i) => i.id.equals(e.key))).getSingleOrNull();
        if (ing == null) {
          throw const RegleCaisseException('Ingrédient introuvable.');
        }
        final delta = e.value - ing.stock;
        if (delta == 0) continue;
        ecarts[ing.id] = delta;
        await _mouvement(
          ing.id,
          'inventaire',
          delta,
          reference: ref,
          note: normaliserNote(note),
          acteur: acteur,
        );
      }
      await recalculerRuptures();
      return ecarts;
    });
  }

  // ── Déstockage à la vente ─────────────────────────────────────────────────

  /// Déstocke une commande PAYÉE d'après les fiches techniques. Idempotent : une
  /// commande n'est jamais déstockée deux fois. Les lignes annulées sont
  /// ignorées ; les plats OFFERTS consomment du stock comme les autres.
  Future<void> deduireCommande(String commandeId) async {
    final deja =
        await (db.select(db.mouvementsStock)..where(
              (m) => m.reference.equals(commandeId) & m.type.equals('vente'),
            ))
            .get();
    if (deja.isNotEmpty) return;
    final lignes = await commandes.lignes(commandeId);
    final besoins = <String, int>{};
    for (final l in lignes.where((l) => !l.rejetee && l.produitId != null)) {
      final recette = await (db.select(
        db.recettes,
      )..where((r) => r.produitId.equals(l.produitId!))).get();
      for (final r in recette) {
        besoins[r.ingredientId] =
            (besoins[r.ingredientId] ?? 0) + r.quantite * l.quantite;
      }
    }
    for (final e in besoins.entries) {
      await _mouvement(e.key, 'vente', -e.value, reference: commandeId);
    }
    if (besoins.isNotEmpty) await recalculerRuptures();
  }

  // ── Rupture automatique ───────────────────────────────────────────────────

  Future<Set<String>> _enRuptureAuto() async {
    final r = await (db.select(
      db.reglages,
    )..where((x) => x.cle.equals(_cleRuptures))).getSingleOrNull();
    return {
      for (final s in (r?.valeur ?? '').split(','))
        if (s.isNotEmpty) s,
    };
  }

  Future<void> _ecrireRuptures(Set<String> ids) => db
      .into(db.reglages)
      .insertOnConflictUpdate(
        ReglagesCompanion.insert(cle: _cleRuptures, valeur: ids.join(',')),
      );

  /// Un produit dont UN ingrédient est à zéro (ou moins) devient indisponible ;
  /// il revient quand tous ses ingrédients sont de nouveau en stock. Seuls les
  /// produits rendus indisponibles PAR le stock sont remis : un plat retiré à
  /// la main de la carte le reste.
  Future<void> recalculerRuptures() async {
    final suivis = await _enRuptureAuto();
    final recettes = await db.select(db.recettes).get();
    final parProduit = <String, List<String>>{};
    for (final r in recettes) {
      (parProduit[r.produitId] ??= []).add(r.ingredientId);
    }
    final ingredients = {
      for (final i in await db.select(db.ingredients).get()) i.id: i,
    };
    var change = false;
    for (final e in parProduit.entries) {
      final manque = e.value.any((id) => (ingredients[id]?.stock ?? 0) <= 0);
      final p = await (db.select(
        db.products,
      )..where((x) => x.id.equals(e.key))).getSingleOrNull();
      if (p == null) continue;
      if (manque && p.disponible) {
        await (db.update(db.products)..where((x) => x.id.equals(p.id))).write(
          const ProductsCompanion(disponible: Value(false)),
        );
        suivis.add(p.id);
        await enfiler('products', p.id);
        change = true;
      } else if (!manque && !p.disponible && suivis.contains(p.id)) {
        await (db.update(db.products)..where((x) => x.id.equals(p.id))).write(
          const ProductsCompanion(disponible: Value(true)),
        );
        suivis.remove(p.id);
        await enfiler('products', p.id);
        change = true;
      }
    }
    if (change) {
      await _ecrireRuptures(suivis);
      await catalogue.charger();
    }
  }

  // ── Fournisseurs ──────────────────────────────────────────────────────────

  Future<String> creerFournisseur(
    String nom, {
    String? telephone,
    Acteur? acteur,
  }) async {
    exiger(acteur, ActionCaisse.gererStock);
    final n = nom.trim();
    if (n.isEmpty) {
      throw const RegleCaisseException(
        'Le nom du fournisseur est obligatoire.',
      );
    }
    final id = nouvelId();
    await db.transaction(() async {
      await db
          .into(db.fournisseurs)
          .insert(
            FournisseursCompanion.insert(
              id: id,
              nom: n,
              telephone: Value(normaliserNote(telephone)),
            ),
          );
      await enfiler('fournisseurs', id);
    });
    return id;
  }

  Future<List<Fournisseur>> fournisseurs() =>
      (db.select(db.fournisseurs)
            ..where((f) => f.actif.equals(true))
            ..orderBy([(f) => OrderingTerm.asc(f.nom)]))
          .get();

  // ── Coût matière ──────────────────────────────────────────────────────────

  /// Coût matière d'UNE portion, comparé au prix de vente hors taxe.
  Future<CoutProduit?> coutDe(String produitId) async {
    final p = catalogue.produit(produitId);
    if (p == null) return null;
    final recette = await recetteDe(produitId);
    if (recette.isEmpty) return null;
    var cout = 0;
    var complet = true;
    for (final r in recette) {
      if (r.ingredient.coutMoyen <= 0) complet = false;
      cout += divRound(r.ligne.quantite * r.ingredient.coutMoyen, 1000);
    }
    final taux = p.tauxTva ?? catalogue.restaurant?.tvaTauxDefaut ?? 1900;
    final prixHt = divRound(p.prix * 10000, 10000 + taux);
    return CoutProduit(
      produit: p,
      cout: cout,
      prixHt: prixHt,
      complet: complet,
    );
  }
}
