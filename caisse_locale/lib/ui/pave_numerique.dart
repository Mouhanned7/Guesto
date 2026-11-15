import 'package:flutter/material.dart';

import '../theme/caisse_tokens.dart';

/// Pavé numérique à grosses touches (PIN, montants).
class PaveNumerique extends StatelessWidget {
  const PaveNumerique({
    super.key,
    required this.onChiffre,
    required this.onEffacer,
  });

  final ValueChanged<String> onChiffre;
  final VoidCallback onEffacer;

  @override
  Widget build(BuildContext context) {
    Widget touche(String t, VoidCallback f, {Key? key}) => Padding(
      padding: const EdgeInsets.all(CaisseTokens.espace / 2),
      child: SizedBox(
        width: CaisseTokens.touche + 16,
        height: CaisseTokens.touche,
        child: OutlinedButton(
          key: key,
          onPressed: f,
          child: Text(t, style: Theme.of(context).textTheme.headlineSmall),
        ),
      ),
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final ligne in const [
          ['1', '2', '3'],
          ['4', '5', '6'],
          ['7', '8', '9'],
        ])
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final c in ligne)
                touche(c, () => onChiffre(c), key: Key('touche-$c')),
            ],
          ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(
              width: CaisseTokens.touche + 16 + CaisseTokens.espace,
            ),
            touche('0', () => onChiffre('0'), key: const Key('touche-0')),
            touche('⌫', onEffacer, key: const Key('touche-effacer')),
          ],
        ),
      ],
    );
  }
}
