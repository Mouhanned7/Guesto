// Test de fumée : l'application démarre sur l'écran d'accueil de la marque.

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app_serveur/main.dart';

void main() {
  testWidgets("L'application démarre sur l'accueil Guesto", (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const GuestoServeurApp());
    await tester.pump();

    // Le logo est une IMAGE (le texte « Guesto » n'est plus affiché).
    expect(
      find.byWidgetPredicate(
        (w) =>
            w is Image &&
            w.image is AssetImage &&
            (w.image as AssetImage).assetName ==
                'assets/design/guesto_logo.png',
      ),
      findsOneWidget,
    );
    expect(find.text('Espace serveur'), findsOneWidget);
  });
}
