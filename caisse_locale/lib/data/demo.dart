import 'package:bcrypt/bcrypt.dart';
import 'package:drift/drift.dart';

import 'base.dart';

/// Données de DÉMONSTRATION, chargées seulement si la base est vide ET en
/// mode debug. Jamais en production : un vrai restaurant reçoit sa carte et
/// son personnel par synchronisation (étape 4).
///
/// PIN de démonstration : Gérant 1234, Inès (caissière) 2222, Sami (serveur) 1111.
Future<bool> chargerDemoSiVide(CaisseDb db, {int logRoundsPin = 10}) async {
  final existant = await db.select(db.restaurants).get();
  if (existant.isNotEmpty) return false;

  String pin(String p) =>
      BCrypt.hashpw(p, BCrypt.gensalt(logRounds: logRoundsPin));

  await db.transaction(() async {
    await db
        .into(db.restaurants)
        .insert(
          RestaurantsCompanion.insert(id: 'resto-demo', nom: 'Restaurant démo'),
        );

    for (var i = 1; i <= 8; i++) {
      await db
          .into(db.salleTables)
          .insert(
            SalleTablesCompanion.insert(
              id: 'table-$i',
              label: 'T$i',
              places: Value(i <= 4 ? 2 : 4),
              ordre: Value(i),
            ),
          );
    }
    await db
        .into(db.salleTables)
        .insert(
          SalleTablesCompanion.insert(
            id: 'table-comptoir',
            label: 'Comptoir',
            places: const Value(1),
            ordre: const Value(100),
          ),
        );

    const categories = [
      ('cat-boissons', 'Boissons', 0xFF1E88E5),
      ('cat-plats', 'Plats', 0xFFF4682E),
      ('cat-desserts', 'Desserts', 0xFF8A4FBE),
    ];
    for (var i = 0; i < categories.length; i++) {
      await db
          .into(db.categories)
          .insert(
            CategoriesCompanion.insert(
              id: categories[i].$1,
              nom: categories[i].$2,
              ordre: Value(i),
              couleur: Value(categories[i].$3),
            ),
          );
    }

    // (id, catégorie, nom, prix en millimes, offre, TVA en centièmes)
    const produits = [
      ('p-cafe', 'cat-boissons', 'Café', 2500, null, 700),
      ('p-eau', 'cat-boissons', 'Eau minérale', 1500, null, 700),
      ('p-jus', 'cat-boissons', "Jus d'orange", 5000, null, 1900),
      ('p-the', 'cat-boissons', 'Thé à la menthe', 3000, 2500, 700),
      ('p-salade', 'cat-plats', 'Salade tunisienne', 9000, null, 700),
      ('p-pizza', 'cat-plats', 'Pizza margherita', 14000, null, 1900),
      ('p-pates', 'cat-plats', 'Spaghetti bolognaise', 16000, null, 1900),
      ('p-grill', 'cat-plats', 'Grillade mixte', 28000, null, 1900),
      ('p-tiramisu', 'cat-desserts', 'Tiramisu', 8000, null, 1900),
      ('p-glace', 'cat-desserts', 'Glace 2 boules', 6000, null, 1900),
    ];
    for (var i = 0; i < produits.length; i++) {
      final p = produits[i];
      await db
          .into(db.products)
          .insert(
            ProductsCompanion.insert(
              id: p.$1,
              categorieId: Value(p.$2),
              nom: p.$3,
              prix: p.$4,
              prixPromo: Value(p.$5),
              tauxTva: Value(p.$6),
              ordre: Value(i),
            ),
          );
    }

    await db
        .into(db.happyHours)
        .insert(
          HappyHoursCompanion.insert(
            id: 'hh-boissons',
            nom: 'Happy hour boissons',
            debut: '17:00',
            fin: '19:00',
            pourcent: 2000,
            categories: const Value('cat-boissons'),
          ),
        );

    // Options de démonstration : types au choix et suppléments.
    await (db.update(db.products)..where((p) => p.id.equals('p-glace'))).write(
      const ProductsCompanion(
        variantes: Value('["Vanille","Chocolat","Fraise"]'),
      ),
    );
    await (db.update(db.products)..where((p) => p.id.equals('p-pizza'))).write(
      const ProductsCompanion(
        supplements: Value(
          '[{"name":"Fromage","price":2},{"name":"Olives","price":0},{"name":"Thon","price":3.5}]',
        ),
      ),
    );

    // Postes d'impression de démonstration : imprimantes « mémoire » (rien ne
    // sort sur papier ; l'aperçu se voit dans la file d'impression).
    await db
        .into(db.stations)
        .insert(
          StationsCompanion.insert(
            id: 'st-cuisine',
            nom: 'Cuisine',
            categories: const Value('cat-plats,cat-desserts'),
            imprimante: const Value('memoire:cuisine'),
            ordre: const Value(0),
          ),
        );
    await db
        .into(db.stations)
        .insert(
          StationsCompanion.insert(
            id: 'st-bar',
            nom: 'Bar',
            categories: const Value('cat-boissons'),
            imprimante: const Value('memoire:bar'),
            ordre: const Value(1),
          ),
        );
    await db
        .into(db.reglages)
        .insert(
          ReglagesCompanion.insert(
            cle: 'imprimante_caisse',
            valeur: 'memoire:caisse',
          ),
        );

    await db
        .into(db.servers)
        .insert(
          ServersCompanion.insert(
            id: 'srv-gerant',
            nom: 'Gérant',
            role: const Value('owner'),
            pinHash: Value(pin('1234')),
          ),
        );
    await db
        .into(db.servers)
        .insert(
          ServersCompanion.insert(
            id: 'srv-ines',
            nom: 'Inès',
            role: const Value('caissier'),
            pinHash: Value(pin('2222')),
          ),
        );
    await db
        .into(db.servers)
        .insert(
          ServersCompanion.insert(
            id: 'srv-sami',
            nom: 'Sami',
            pinHash: Value(pin('1111')),
          ),
        );
  });
  return true;
}
