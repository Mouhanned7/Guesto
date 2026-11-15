import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:guesto_caisse/data/base.dart';
import 'package:guesto_caisse/data/depot_base.dart';
import 'package:guesto_caisse/data/encaissement_depot.dart';
import 'package:guesto_caisse/data/stock_depot.dart';
import 'package:guesto_core/guesto_core.dart';

import 'support.dart';

Matcher refus(String message) => throwsA(
  isA<RegleCaisseException>().having((e) => e.message, 'message', message),
);

void main() {
  late Banc b;
  late Acteur gerant;
  late Acteur sami;
  late String farine;
  late String fromage;

  setUp(() async {
    b = await Banc.creer();
    gerant = (await b.personnel.identifierParPin('1234'))!;
    sami = (await b.personnel.identifierParPin('1111'))!;
    farine = await b.stock.creerIngredient(
      nom: 'Farine',
      unite: 'kg',
      seuil: 2000,
      coutMoyen: 2000,
      stockInitial: 10000,
      acteur: gerant,
    );
    fromage = await b.stock.creerIngredient(
      nom: 'Fromage',
      unite: 'kg',
      seuil: 500,
      coutMoyen: 12000,
      stockInitial: 3000,
      acteur: gerant,
    );
    // Une pizza consomme 250 g de farine et 120 g de fromage.
    await b.stock.definirRecette('p-pizza', {
      farine: 250,
      fromage: 120,
    }, acteur: gerant);
  });
  tearDown(() => b.fermer());

  Future<Ingredient> ing(String id) => (b.db.select(
    b.db.ingredients,
  )..where((i) => i.id.equals(id))).getSingle();

  Future<String> vendreEtPayer(String table, Map<String, int> produits) async {
    final id = await b.commandes.ouvrirVente(tableId: table);
    for (final e in produits.entries) {
      await b.commandes.ajouterArticle(
        commandeId: id,
        produitId: e.key,
        quantite: e.value,
      );
    }
    await b.commandes.avancer(id, StatutCommande.served);
    await b.encaissement.encaisser(commandeId: id, moyen: MoyenPaiement.cash);
    return id;
  }

  group('ingrédients', () {
    test('réservé aux responsables ; nom obligatoire ; pas de doublon ; pas de valeur négative', () async {
      await expectLater(
        b.stock.creerIngredient(nom: 'Sel', acteur: sami),
        throwsA(isA<DroitInsuffisant>()),
      );
      await expectLater(
        b.stock.creerIngredient(nom: '  ', acteur: gerant),
        refus("Le nom de l'ingrédient est obligatoire."),
      );
      await expectLater(
        b.stock.creerIngredient(nom: 'Farine', acteur: gerant),
        refus('Un ingrédient « Farine » existe déjà.'),
      );
      await expectLater(
        b.stock.creerIngredient(nom: 'Sel', seuil: -1, acteur: gerant),
        refus('Une quantité ou un coût ne peut pas être négatif.'),
      );
    });

    test('le stock initial est un mouvement, pas une valeur posée', () async {
      final m = await b.stock.mouvements(farine);
      expect(m.single.type, 'ajustement');
      expect((m.single.quantite, m.single.note), (10000, 'stock initial'));
      expect((await ing(farine)).stock, 10000);
    });

    test('le stock est TOUJOURS la somme des mouvements', () async {
      await b.stock.declarerPerte(farine, 300, 'sac déchiré', acteur: gerant);
      await b.stock.recevoir(
        lignes: [
          LigneReception(
            ingredientId: farine,
            quantite: 5000,
            coutUnitaire: 2600,
          ),
        ],
        acteur: gerant,
      );
      await vendreEtPayer('table-1', {'p-pizza': 2});
      final somme = (await b.stock.mouvements(farine))
          .fold<int>(0, (s, m) => s + m.quantite);
      expect((await ing(farine)).stock, somme);
      expect(somme, 10000 - 300 + 5000 - 500);
    });
  });

  group('réceptions et coût moyen pondéré', () {
    test('10 kg à 2,000 + 5 kg à 2,600 = 15 kg à 2,200', () async {
      final achat = await b.stock.recevoir(
        fournisseurId: await b.stock.creerFournisseur(
          'Minoterie',
          telephone: '71 000 000',
          acteur: gerant,
        ),
        reference: 'BL-42',
        lignes: [
          LigneReception(
            ingredientId: farine,
            quantite: 5000,
            coutUnitaire: 2600,
          ),
        ],
        acteur: gerant,
      );
      final f = await ing(farine);
      expect((f.stock, f.coutMoyen), (15000, 2200));
      final a = await (b.db.select(
        b.db.achats,
      )..where((x) => x.id.equals(achat))).getSingle();
      expect((a.total, a.reference), (13000, 'BL-42')); // 5 kg × 2,600
      final m = (await b.stock.mouvements(farine)).first;
      expect(
        (m.type, m.quantite, m.coutUnitaire, m.reference),
        ('achat', 5000, 2600, achat),
      );
    });

    test(
      'une réception vide, négative ou sur un ingrédient inconnu est refusée',
      () async {
        await expectLater(
          b.stock.recevoir(lignes: const [], acteur: gerant),
          refus('Une réception contient au moins une ligne.'),
        );
        await expectLater(
          b.stock.recevoir(
            lignes: [
              LigneReception(
                ingredientId: farine,
                quantite: 0,
                coutUnitaire: 1,
              ),
            ],
            acteur: gerant,
          ),
          refus('Quantité positive et coût non négatif obligatoires.'),
        );
        await expectLater(
          b.stock.recevoir(
            lignes: const [
              LigneReception(ingredientId: 'x', quantite: 1, coutUnitaire: 1),
            ],
            acteur: gerant,
          ),
          refus('Ingrédient introuvable.'),
        );
        expect(await b.compter('achats'), 0, reason: 'tout ou rien');
      },
    );

    test('stock négatif : le coût moyen repart du prix d\'achat', () async {
      final sel = await b.stock.creerIngredient(
        nom: 'Sel',
        coutMoyen: 500,
        acteur: gerant,
      );
      await b.stock.declarerPerte(
        sel,
        1000,
        'renversé',
        acteur: gerant,
      ); // → -1000
      await b.stock.recevoir(
        lignes: [
          LigneReception(ingredientId: sel, quantite: 4000, coutUnitaire: 700),
        ],
        acteur: gerant,
      );
      expect((await ing(sel)).coutMoyen, 700);
    });
  });

  group('vente : déstockage', () {
    test('à l\'encaissement final, d\'après la fiche technique', () async {
      await vendreEtPayer('table-1', {'p-pizza': 2, 'p-cafe': 1});
      expect((await ing(farine)).stock, 10000 - 500);
      expect((await ing(fromage)).stock, 3000 - 240);
      final m = (await b.stock.mouvements(farine)).first;
      expect(
        (m.type, m.quantite, m.acteurNom),
        ('vente', -500, Acteur.compteRestaurant),
      );
    });

    test('une commande pas encore payée ne déstocke pas', () async {
      final id = await b.commandes.ouvrirVente(tableId: 'table-1');
      await b.commandes.ajouterArticle(commandeId: id, produitId: 'p-pizza');
      await b.commandes.avancer(id, StatutCommande.served);
      expect((await ing(farine)).stock, 10000);
    });

    test('jamais deux fois pour la même commande', () async {
      final id = await vendreEtPayer('table-1', {'p-pizza': 1});
      await b.stock.deduireCommande(id);
      await b.stock.deduireCommande(id);
      expect((await ing(farine)).stock, 10000 - 250);
    });

    test('un plat offert consomme du stock ; une ligne annulée non', () async {
      final id = await b.commandes.ouvrirVente(tableId: 'table-1');
      final l1 = await b.commandes.ajouterArticle(
        commandeId: id,
        produitId: 'p-pizza',
      );
      await b.commandes.ajouterArticle(commandeId: id, produitId: 'p-cafe');
      final l2 = await b.commandes.ajouterArticle(
        commandeId: id,
        produitId: 'p-pizza',
        note: 'à part',
      );
      await b.commandes.offrirLigne(l1, acteur: gerant);
      await b.commandes.annulerLigne(l2, 'erreur');
      await b.commandes.avancer(id, StatutCommande.served);
      await b.encaissement.encaisser(commandeId: id, moyen: MoyenPaiement.cash);
      expect(
        (await ing(farine)).stock,
        10000 - 250,
        reason: 'offerte : 250 ; annulée : 0',
      );
    });

    test('un produit sans fiche technique ne déstocke rien', () async {
      await vendreEtPayer('table-1', {'p-cafe': 3});
      expect((await ing(farine)).stock, 10000);
    });

    test('la quantité de la ligne multiplie la fiche', () async {
      await vendreEtPayer('table-1', {'p-pizza': 4});
      expect((await ing(fromage)).stock, 3000 - 480);
    });
  });

  group('rupture automatique', () {
    test('un ingrédient à zéro retire le produit de la carte ; la réception le remet', () async {
      await b.stock.declarerPerte(
        fromage,
        2900,
        'avarié',
        acteur: gerant,
      ); // reste 100 g
      expect(b.catalogue.produit('p-pizza')!.disponible, isTrue);
      await vendreEtPayer('table-1', {'p-pizza': 1}); // −120 → −20
      expect((await ing(fromage)).stock, -20);
      expect(b.catalogue.produit('p-pizza')!.disponible, isFalse);
      expect(
        b.catalogue.produitsDe(null).where((p) => p.id == 'p-pizza'),
        isEmpty,
      );

      await b.stock.recevoir(
        lignes: [
          LigneReception(
            ingredientId: fromage,
            quantite: 2000,
            coutUnitaire: 12000,
          ),
        ],
        acteur: gerant,
      );
      expect(b.catalogue.produit('p-pizza')!.disponible, isTrue);
    });

    test(
      'un plat retiré À LA MAIN de la carte n\'est pas remis par le stock',
      () async {
        await (b.db.update(b.db.products)..where((p) => p.id.equals('p-pizza')))
            .write(const ProductsCompanion(disponible: Value(false)));
        await b.catalogue.charger();
        await b.stock.recevoir(
          lignes: [
            LigneReception(
              ingredientId: farine,
              quantite: 1000,
              coutUnitaire: 2000,
            ),
          ],
          acteur: gerant,
        );
        expect(b.catalogue.produit('p-pizza')!.disponible, isFalse);
      },
    );

    test('le changement de disponibilité part au cloud (outbox)', () async {
      await b.stock.declarerPerte(fromage, 3000, 'inondation', acteur: gerant);
      final sortants = (await b.db.select(b.db.syncOutbox).get()).where(
        (o) => o.entite == 'products',
      );
      expect(sortants.map((o) => o.entiteId), contains('p-pizza'));
    });

    test('une fiche modifiée recalcule les ruptures', () async {
      await b.stock.declarerPerte(fromage, 3000, 'inondation', acteur: gerant);
      expect(b.catalogue.produit('p-pizza')!.disponible, isFalse);
      await b.stock.definirRecette('p-pizza', {farine: 250}, acteur: gerant);
      expect(b.catalogue.produit('p-pizza')!.disponible, isTrue);
    });
  });

  group('pertes et inventaire', () {
    test('perte : motif et quantité obligatoires, nominative', () async {
      await expectLater(
        b.stock.declarerPerte(farine, 100, ' ', acteur: gerant),
        refus('Le motif est obligatoire pour déclarer une perte.'),
      );
      await expectLater(
        b.stock.declarerPerte(farine, 0, 'x', acteur: gerant),
        refus('La quantité perdue doit être positive.'),
      );
      await b.stock.declarerPerte(farine, 400, 'tombé', acteur: gerant);
      final m = (await b.stock.mouvements(farine)).first;
      expect(
        (m.type, m.quantite, m.note, m.acteurNom),
        ('perte', -400, 'tombé', 'Gérant'),
      );
    });

    test(
      'inventaire : un mouvement par écart, les écarts nuls ne laissent rien',
      () async {
        final ecarts = await b.stock.inventaire(
          {farine: 9500, fromage: 3000},
          note: 'fin de mois',
          acteur: gerant,
        );
        expect(ecarts, {farine: -500});
        expect((await ing(farine)).stock, 9500);
        expect(
          (await b.stock.mouvements(fromage))
              .where((m) => m.type == 'inventaire'),
          isEmpty,
        );
        final m = (await b.stock.mouvements(farine)).first;
        expect(
          (m.type, m.quantite, m.note),
          ('inventaire', -500, 'fin de mois'),
        );
      },
    );

    test(
      'inventaire : une quantité négative ou un ingrédient inconnu annule tout',
      () async {
        await expectLater(
          b.stock.inventaire({farine: 100, 'x': 5}, acteur: gerant),
          refus('Ingrédient introuvable.'),
        );
        expect((await ing(farine)).stock, 10000, reason: 'rien n\'a bougé');
        await expectLater(
          b.stock.inventaire({farine: -1}, acteur: gerant),
          refus('Une quantité comptée ne peut pas être négative.'),
        );
      },
    );

    test('un serveur ne touche pas au stock', () async {
      await expectLater(
        b.stock.declarerPerte(farine, 1, 'x', acteur: sami),
        throwsA(isA<DroitInsuffisant>()),
      );
      await expectLater(
        b.stock.inventaire({farine: 1}, acteur: sami),
        throwsA(isA<DroitInsuffisant>()),
      );
    });
  });

  group('alertes, valeur et coût matière', () {
    test('alerte à ou sous le seuil', () async {
      expect(await b.stock.alertes(), isEmpty);
      await b.stock.declarerPerte(
        farine,
        8000,
        'x',
        acteur: gerant,
      ); // reste 2000 = seuil
      expect((await b.stock.alertes()).map((i) => i.nom), ['Farine']);
      expect((await b.stock.suivreAlertes().first).map((i) => i.nom), [
        'Farine',
      ]);
    });

    test('valeur du stock : Σ quantité × coût moyen', () async {
      // 10 kg × 2,000 + 3 kg × 12,000 = 20,000 + 36,000
      expect(await b.stock.valeurTotale(), 56000);
      await b.stock.declarerPerte(
        farine,
        20000,
        'x',
        acteur: gerant,
      ); // négatif : valeur 0
      expect(await b.stock.valeurTotale(), 36000);
    });

    test('coût matière d\'une portion, comparé au prix HORS TAXE', () async {
      final c = (await b.stock.coutDe('p-pizza'))!;
      // 0,250 kg × 2,000 + 0,120 kg × 12,000 = 500 + 1440
      expect(c.cout, 1940);
      expect(c.prixHt, 11765); // 14000 TTC à 19 %
      expect(c.marge, 11765 - 1940);
      expect(c.ratioCentiemes, 1649); // 16,49 %
      expect(c.complet, isTrue);
      expect(await b.stock.coutDe('p-cafe'), isNull, reason: 'pas de fiche');
    });

    test('un ingrédient sans coût connu rend le calcul incomplet', () async {
      final eau = await b.stock.creerIngredient(nom: 'Eau', acteur: gerant);
      await b.stock.definirRecette('p-cafe', {eau: 200}, acteur: gerant);
      expect((await b.stock.coutDe('p-cafe'))!.complet, isFalse);
    });
  });

  group('fiches techniques', () {
    test('remplacer une fiche ; quantité positive', () async {
      await expectLater(
        b.stock.definirRecette('p-pizza', {farine: 0}, acteur: gerant),
        refus('Une quantité de recette doit être positive.'),
      );
      await b.stock.definirRecette('p-pizza', {farine: 300}, acteur: gerant);
      final r = await b.stock.recetteDe('p-pizza');
      expect(r.map((x) => (x.ingredient.nom, x.ligne.quantite)), [
        ('Farine', 300),
      ]);
    });
  });

  test('tout part au cloud : ingrédients, mouvements, recettes', () async {
    final entites = (await b.db.select(b.db.syncOutbox).get())
        .map((o) => o.entite)
        .toSet();
    expect(
      entites,
      containsAll(['ingredients', 'mouvements_stock', 'recettes']),
    );
  });
}
