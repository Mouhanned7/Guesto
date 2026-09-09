// Test de fumée de l'écran d'appairage.
//
// Il ne touche NI Supabase NI les préférences : on monte l'écran seul, sans
// passer par `main()`. Un test qui exigerait une base joignable ne serait pas
// un test, ce serait une dépendance de plus.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app_cuisine/ecran_appairage.dart';

void main() {
  testWidgets("L'écran d'appairage demande le code du poste", (tester) async {
    await tester.pumpWidget(const MaterialApp(home: EcranAppairage()));

    expect(find.text('Écran de poste'), findsOneWidget);
    expect(find.text('Connecter ce poste'), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);
  });

  testWidgets('Un code trop court est refusé sans appeler le réseau', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: EcranAppairage()));

    await tester.enterText(find.byType(TextField), 'ABC');
    await tester.tap(find.text('Connecter ce poste'));
    await tester.pump();

    expect(find.text('Le code compte six caractères.'), findsOneWidget);
  });
}
