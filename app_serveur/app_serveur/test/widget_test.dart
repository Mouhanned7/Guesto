// Smoke test: the app boots to the branded splash screen.

import 'package:flutter_test/flutter_test.dart';

import 'package:app_serveur/main.dart';

void main() {
  testWidgets('App boots to Guesto splash', (WidgetTester tester) async {
    await tester.pumpWidget(const GuestoServeurApp());
    await tester.pump();

    expect(find.text('Guesto'), findsOneWidget);
    expect(find.text('Espace serveur'), findsOneWidget);
  });
}
