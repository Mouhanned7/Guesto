import 'package:flutter/material.dart';

/// Affiche un document tel qu'il sortira (police à chasse fixe : les colonnes
/// restent alignées comme sur le papier).
Future<void> afficherApercu(
  BuildContext context, {
  required String titre,
  required String texte,
  List<Widget> actions = const [],
}) {
  return showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(titre),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: SelectableText(
            texte,
            key: const Key('apercu-texte'),
            style: const TextStyle(
              fontFamily: 'monospace',
              fontSize: 14,
              height: 1.25,
            ),
          ),
        ),
      ),
      actions: [
        ...actions,
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Fermer'),
        ),
      ],
    ),
  );
}
