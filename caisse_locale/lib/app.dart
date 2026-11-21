import 'package:flutter/material.dart';

import 'data/services.dart';
import 'theme/caisse_tokens.dart';
import 'ui/ecran_pin.dart';
import 'ui/coquille.dart';

class CaisseApp extends StatefulWidget {
  const CaisseApp({super.key, required this.services});

  final Services services;

  @override
  State<CaisseApp> createState() => _EtatCaisseApp();
}

class _EtatCaisseApp extends State<CaisseApp> {
  final _navigateur = GlobalKey<NavigatorState>();

  @override
  void initState() {
    super.initState();
    // Verrouiller ramène à l'écran de PIN, quelle que soit la page ouverte.
    widget.services.acteur.addListener(() {
      if (widget.services.acteur.value == null) {
        _navigateur.currentState?.popUntil((r) => r.isFirst);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return ServicesScope(
      services: widget.services,
      child: MaterialApp(
        navigatorKey: _navigateur,
        title: 'Guesto Caisse',
        debugShowCheckedModeBanner: false,
        theme: construireTheme(),
        home: ValueListenableBuilder(
          valueListenable: widget.services.acteur,
          builder: (_, acteur, _) =>
              acteur == null ? const EcranPin() : const CoquilleCaisse(),
        ),
      ),
    );
  }
}
