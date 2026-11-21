// CAPTURES D'ÉCRAN de la caisse, sans lancer l'application de bureau.
//
//   cd caisse_locale
//   flutter test tool/captures_test.dart --update-goldens
//
// Les images (1366 × 768, la taille d'un écran tactile de caisse courant)
// sont écrites dans tool/captures/. Elles servent à juger le design sur
// n'importe quelle machine — y compris un Mac sans Xcode complet.
//
// Ce fichier n'est PAS dans `test/` : `flutter test` ne le lance pas.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guesto_caisse/app.dart';
import 'package:guesto_caisse/data/services.dart';

import '../test/support.dart';

/// Police réelle (Roboto, livrée avec Flutter) : sans elle, le moteur de test
/// dessine des carrés à la place des lettres.
Future<void> _chargerPolices() async {
  final racine = File(Platform.resolvedExecutable).parent.parent.parent.path;
  final dossier = '$racine/material_fonts';
  Future<void> charger(String famille, List<String> fichiers) async {
    final l = FontLoader(famille);
    for (final f in fichiers) {
      final octets = File('$dossier/$f').readAsBytesSync();
      l.addFont(Future.value(ByteData.view(octets.buffer)));
    }
    await l.load();
  }

  await charger('Roboto', [
    'Roboto-Regular.ttf',
    'Roboto-Medium.ttf',
    'Roboto-Bold.ttf',
    'Roboto-Black.ttf',
  ]);
  // Les styles qui ne nomment aucune police retombent sur la police du moteur
  // de test (des carrés) ; sous Windows ils prennent la police du système.
  // Pour les captures, Roboto la remplace aussi.
  await charger('FlutterTest', [
    'Roboto-Regular.ttf',
    'Roboto-Medium.ttf',
    'Roboto-Bold.ttf',
    'Roboto-Black.ttf',
  ]);
  await charger('MaterialIcons', ['MaterialIcons-Regular.otf']);
}

void main() {
  testWidgets('captures de la caisse', (t) async {
    await t.runAsync(_chargerPolices);
    final b = await Banc.creer();
    final s = Services(b.db, horloge: () => b.maintenant);
    await s.catalogue.charger();

    t.view.physicalSize = const Size(1366, 768);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(CaisseApp(services: s));
    await t.pumpAndSettle();

    Future<void> capture(String nom) => expectLater(
      find.byType(CaisseApp),
      matchesGoldenFile('captures/$nom.png'),
    );

    await capture('1-pin');

    for (final c in '1234'.split('')) {
      await t.tap(find.byKey(Key('touche-$c')));
      await t.pump();
    }
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 400)));
    await t.pumpAndSettle();
    await capture('2-salle-fermee');

    await t.tap(find.text('Ouvrir'));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('table-table-1')));
    await t.pumpAndSettle();
    for (final p in ['p-pizza', 'p-pizza', 'p-cafe']) {
      await t.tap(find.byKey(Key('produit-$p')));
      await t.pumpAndSettle();
    }
    await capture('3-vente');

    await t.pageBack();
    await t.pumpAndSettle();
    await capture('4-salle');

    await t.tap(find.byKey(const Key('nav-stock')));
    await t.pumpAndSettle();
    await capture('5-stock');

    await t.tap(find.byKey(const Key('nav-gestion')));
    await t.pumpAndSettle();
    await capture('6-gestion');

    await t.pumpWidget(const SizedBox());
    await t.pumpAndSettle();
    await b.fermer();
  });
}
