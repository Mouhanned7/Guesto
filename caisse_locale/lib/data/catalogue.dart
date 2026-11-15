import 'dart:convert';

import 'package:drift/drift.dart' show OrderingTerm;
import 'package:guesto_core/guesto_core.dart';

import 'base.dart';

/// Décalage UTC d'un fuseau. Seul `Africa/Tunis` (UTC+1 toute l'année depuis
/// 2008, pas d'heure d'été) est connu : un autre fuseau retombe sur UTC.
/// Brancher le paquet `timezone` avant d'accepter d'autres pays.
Duration decalageFuseau(String fuseau) =>
    fuseau == 'Africa/Tunis' ? const Duration(hours: 1) : Duration.zero;

/// La carte, GARDÉE EN MÉMOIRE (budget de rapidité du plan, §9.2) : la grille
/// produits ne lit jamais la base à l'appui. Rechargée au démarrage et après
/// chaque synchronisation de la carte.
class Catalogue {
  Catalogue(this._db);

  final CaisseDb _db;

  RestaurantLocal? restaurant;
  List<Categorie> categories = const [];
  List<Produit> produits = const [];
  List<PlageHappyHour> plages = const [];
  final Map<String, Produit> _parId = {};

  Future<void> charger() async {
    restaurant = await _db.select(_db.restaurants).getSingleOrNull();
    categories =
        await (_db.select(_db.categories)
              ..where((c) => c.actif.equals(true))
              ..orderBy([(c) => OrderingTerm.asc(c.ordre)]))
            .get();
    produits = await (_db.select(
      _db.products,
    )..orderBy([(p) => OrderingTerm.asc(p.ordre)])).get();
    _parId
      ..clear()
      ..addEntries(produits.map((p) => MapEntry(p.id, p)));
    plages = [
      for (final h in await _db.select(_db.happyHours).get())
        PlageHappyHour.depuisTexte(
          debut: h.debut,
          fin: h.fin,
          pourcentCentiemes: h.pourcent,
          jours: _entiers(h.jours),
          categories: _textes(h.categories),
          actif: h.actif,
        ),
    ];
  }

  Produit? produit(String id) => _parId[id];

  /// Produits vendables d'une catégorie (`null` = toute la carte).
  List<Produit> produitsDe(String? categorieId) => [
    for (final p in produits)
      if (p.disponible && (categorieId == null || p.categorieId == categorieId))
        p,
  ];

  /// `prix_effectif` : le plus bas entre carte, offre et happy hour, à cet
  /// instant.
  int prixPour(Produit p, DateTime maintenantUtc) {
    final fuseau = restaurant?.fuseau ?? 'Africa/Tunis';
    final locale = maintenantUtc.toUtc().add(decalageFuseau(fuseau));
    final hh = remiseHappyHour(
      plages,
      categorie: p.categorieId ?? '',
      heureLocale: locale,
    );
    return prixEffectif(
      prix: p.prix,
      promo: p.prixPromo,
      happyHourCentiemes: hh,
    );
  }
}

/// Un supplément payant (ou offert si [prix] vaut 0) d'un produit.
class SupplementProduit {
  const SupplementProduit(this.nom, this.prix);
  final String nom;

  /// Millimes.
  final int prix;
}

/// Types au choix d'un produit (parfums…). Vide = aucun.
List<String> variantesDe(Produit p) {
  try {
    final j = jsonDecode(p.variantes);
    return [for (final v in (j as List<dynamic>)) '$v'.trim()]
        .where((v) => v.isNotEmpty)
        .toList();
  } catch (_) {
    return const [];
  }
}

/// Suppléments d'un produit : `[{"name": "Nutella", "price": 2}]`. Le prix est
/// lu comme TEXTE puis converti en millimes, jamais via un `double`.
List<SupplementProduit> supplementsDe(Produit p) {
  try {
    final j = jsonDecode(p.supplements);
    return [
      for (final e in (j as List<dynamic>).cast<Map<String, dynamic>>())
        SupplementProduit(
          '${e['name']}',
          lireMillimes('${e['price'] ?? 0}') ?? 0,
        ),
    ];
  } catch (_) {
    return const [];
  }
}

Set<int> _entiers(String csv) => {
  for (final s in csv.split(','))
    if (s.trim().isNotEmpty) int.parse(s.trim()),
};

Set<String> _textes(String csv) => {
  for (final s in csv.split(','))
    if (s.trim().isNotEmpty) s.trim(),
};
