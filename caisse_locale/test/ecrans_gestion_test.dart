import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guesto_caisse/app.dart';
import 'package:guesto_caisse/data/encaissement_depot.dart';
import 'package:guesto_caisse/data/services.dart';
import 'package:guesto_core/guesto_core.dart';

import 'support.dart';

/// Parcours d'écrans des fonctions de gestion : autorisation d'un responsable,
/// options d'un produit, partage de note, stock, rapports, historique, carte.
void main() {
  late Banc b;
  late Services services;

  setUp(() async {
    b = await Banc.creer();
    services = Services(b.db, horloge: () => b.maintenant);
    await services.catalogue.charger();
  });
  tearDown(() => b.fermer());

  Future<void> monter(WidgetTester t) async {
    t.view.physicalSize = const Size(1366, 768);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(CaisseApp(services: services));
    await t.pumpAndSettle();
  }

  void cas(String nom, Future<void> Function(WidgetTester) corps) {
    testWidgets(nom, (t) async {
      await monter(t);
      await corps(t);
      await t.pumpWidget(const SizedBox());
      await t.pumpAndSettle();
    });
  }

  Future<void> attendre(WidgetTester t) async {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    await t.pumpAndSettle();
  }

  Future<void> connexion(WidgetTester t, String pin) async {
    for (final c in pin.split('')) {
      await t.tap(find.byKey(Key('touche-$c')));
      await t.pump();
    }
    await attendre(t);
    // La caisse propose d'ouvrir une session : on accepte (fond 0).
    if (find.text('Ouvrir').evaluate().isNotEmpty) {
      await t.tap(find.text('Ouvrir'));
      await t.pumpAndSettle();
    }
  }

  /// Ouvre une entrée de la barre latérale (même libellé que l'ancien menu).
  Future<void> menu(WidgetTester t, String entree) async {
    const ids = {
      'Gestion (carte, tables, personnel…)': 'gestion',
      'Historique des tickets': 'historique',
      'Rapports': 'rapports',
      'Stock': 'stock',
    };
    await t.tap(find.byKey(Key('nav-${ids[entree]}')));
    await t.pumpAndSettle();
  }

  Finder dansDialogue(Finder f) => find.descendant(of: find.byType(AlertDialog), matching: f);

  cas('un serveur offre un plat : la caisse demande le code d\'un responsable, puis le geste passe', (t) async {
    await connexion(t, '1111');
    await t.tap(find.byKey(const Key('table-table-1')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('produit-p-pizza')));
    await t.pumpAndSettle();
    final ligne = (await b.db.select(b.db.orderItems).get()).single;

    await t.tap(find.byKey(Key('menu-${ligne.id}')));
    await t.pumpAndSettle();
    await t.tap(find.text('Offrir'));
    await t.pumpAndSettle();

    expect(find.text('Autorisation du responsable'), findsOneWidget);
    await t.enterText(dansDialogue(find.byType(TextField)), '1234');
    await t.tap(find.text('Autoriser'));
    await attendre(t);

    final apres = (await b.db.select(b.db.orderItems).get()).single;
    expect(apres.offert, isTrue);
    expect((await b.db.select(b.db.orders).get()).single.total, 0);
    final op = (await b.db.select(b.db.caisseOperations).get()).lastWhere((o) => o.type == 'offert');
    expect((op.nomAffiche, op.motif), ('Sami', 'plat offert · autorisé par Gérant'));
  });

  cas('un code de responsable faux : refus, rien ne change', (t) async {
    await connexion(t, '1111');
    await t.tap(find.byKey(const Key('table-table-1')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('produit-p-pizza')));
    await t.pumpAndSettle();
    final ligne = (await b.db.select(b.db.orderItems).get()).single;
    await t.tap(find.byKey(Key('menu-${ligne.id}')));
    await t.pumpAndSettle();
    await t.tap(find.text('Offrir'));
    await t.pumpAndSettle();
    await t.enterText(dansDialogue(find.byType(TextField)), '9999');
    await t.tap(find.text('Autoriser'));
    await attendre(t);
    expect(find.text('Code du responsable incorrect.'), findsOneWidget);
    expect((await b.db.select(b.db.orderItems).get()).single.offert, isFalse);
  });

  cas('produit à options : suppléments, prix affiché, note composée', (t) async {
    await connexion(t, '1111');
    await t.tap(find.byKey(const Key('table-table-1')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('options-p-pizza')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('options-prix')), findsOneWidget);
    await t.tap(find.byKey(const Key('supp-plus-Fromage')));
    await t.pumpAndSettle();
    expect((t.widget(find.byKey(const Key('options-prix'))) as Text).data, 'Prix : 16.000 DT');
    await t.tap(find.byKey(const Key('options-valider')));
    await t.pumpAndSettle();
    final l = (await b.db.select(b.db.orderItems).get()).single;
    expect((l.prixUnitaire, l.note), (16000, '+ Fromage'));
  });

  cas('partager la note par convive : chacun paie sa part', (t) async {
    final id = await services.commandes.ouvrirVente(tableId: 'table-1');
    final l1 = await services.commandes.ajouterArticle(commandeId: id, produitId: 'p-pizza');
    final l2 = await services.commandes.ajouterArticle(commandeId: id, produitId: 'p-pates');
    await services.commandes.assignerConvive(l1, 'Ali');
    await services.commandes.assignerConvive(l2, 'Sami');
    await services.commandes.avancer(id, StatutCommande.served);

    await connexion(t, '2222');
    await t.tap(find.byKey(const Key('table-table-1')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('partager')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('part-Ali')), findsOneWidget);
    await t.tap(find.byKey(const Key('payer-Ali')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('moyen-cash')));
    await attendre(t);

    final p = (await b.db.select(b.db.payments).get()).single;
    expect((p.convive, p.montant, p.moyen), ('Ali', 14000, 'cash'));
    expect((await b.db.select(b.db.orders).get()).single.statutPaiement, 'partial');
  });

  cas('stock : créer un ingrédient depuis l\'écran', (t) async {
    await connexion(t, '1234');
    await menu(t, 'Stock');
    await t.tap(find.byKey(const Key('stock-nouveau')));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('ing-nom')), 'Farine');
    await t.enterText(find.byKey(const Key('ing-cout')), '2');
    await t.enterText(find.byKey(const Key('ing-initial')), '10');
    await t.tap(find.byKey(const Key('ing-creer')));
    await attendre(t);
    final i = (await b.db.select(b.db.ingredients).get()).single;
    expect((i.nom, i.stock, i.coutMoyen), ('Farine', 10000, 2000));
    expect(find.text('Farine'), findsWidgets);
  });

  cas('rapports : le responsable voit la synthèse du jour', (t) async {
    final id = await services.commandes.ouvrirVente(tableId: 'table-1');
    await services.commandes.ajouterArticle(commandeId: id, produitId: 'p-pizza');
    await services.commandes.ajouterArticle(commandeId: id, produitId: 'p-cafe');
    await services.commandes.avancer(id, StatutCommande.served);
    await services.encaissement.encaisser(commandeId: id, moyen: MoyenPaiement.cash);

    await connexion(t, '1234');
    await menu(t, 'Rapports');
    expect(find.text('Synthèse'), findsOneWidget);
    expect(find.text('16.500 DT'), findsWidgets);
    expect(find.text('Par produit'), findsOneWidget);
    expect(find.textContaining('Pizza margherita × 1'), findsOneWidget);
  });

  cas('rapports : un caissier est refusé', (t) async {
    await connexion(t, '2222');
    await menu(t, 'Rapports');
    expect(find.byKey(const Key('rapport-erreur')), findsOneWidget);
    expect(find.textContaining('Droit insuffisant'), findsOneWidget);
  });

  cas('historique : rembourser une note payée', (t) async {
    final gerant = (await services.personnel.identifierParPin('1234'))!;
    await services.session.ouvrir(fondInitial: 50000, acteur: gerant);
    final id = await services.commandes.ouvrirVente(tableId: 'table-1');
    await services.commandes.ajouterArticle(commandeId: id, produitId: 'p-cafe');
    await services.commandes.avancer(id, StatutCommande.served);
    await services.encaissement.encaisser(commandeId: id, moyen: MoyenPaiement.cash);

    await connexion(t, '1234');
    await menu(t, 'Historique des tickets');
    await t.tap(find.byKey(Key('ticket-$id')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('historique-rembourser')));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('remb-montant')), '1');
    await t.enterText(find.byKey(const Key('remb-motif')), 'café froid');
    await t.tap(find.byKey(const Key('remb-valider')));
    await attendre(t);

    final r = (await b.db.select(b.db.remboursements).get()).single;
    expect((r.montant, r.moyen, r.motif, r.nomActeur), (1000, 'cash', 'café froid', 'Gérant'));
  });

  cas('gestion : ajouter un produit à la carte', (t) async {
    await connexion(t, '1234');
    await menu(t, 'Gestion (carte, tables, personnel…)');
    await t.tap(find.byKey(const Key('gestion-carte')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('carte-produit')));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('prod-nom')), 'Crêpe');
    await t.enterText(find.byKey(const Key('prod-prix')), '6.5');
    await t.tap(find.byKey(const Key('prod-valider')));
    await attendre(t);
    final p = (await b.db.select(b.db.products).get()).firstWhere((x) => x.nom == 'Crêpe');
    expect((p.prix, p.disponible), (6500, true));
  });
}
