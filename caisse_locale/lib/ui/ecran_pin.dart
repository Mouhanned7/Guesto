import 'package:flutter/material.dart';
import 'package:guesto_core/guesto_core.dart';

import '../data/services.dart';
import '../theme/caisse_tokens.dart';
import 'pave_numerique.dart';

/// Verrouillage : le PIN identifie la personne qui travaille. Il ATTRIBUE les
/// actes (journal), il n'ouvre pas de compte.
class EcranPin extends StatefulWidget {
  const EcranPin({super.key});

  @override
  State<EcranPin> createState() => _EtatEcranPin();
}

class _EtatEcranPin extends State<EcranPin> {
  String _saisie = '';
  String? _erreur;
  bool _enCours = false;

  Future<void> _chiffre(String c) async {
    if (_enCours || _saisie.length >= 4) return;
    setState(() {
      _saisie += c;
      _erreur = null;
    });
    if (_saisie.length == 4) await _valider();
  }

  Future<void> _valider() async {
    final s = ServicesScope.of(context);
    setState(() => _enCours = true);
    try {
      final a = await s.personnel.identifierParPin(_saisie);
      if (!mounted) return;
      if (a == null) {
        setState(() {
          _saisie = '';
          _erreur = 'Code incorrect';
          _enCours = false;
        });
      } else {
        s.acteur.value = a;
      }
    } on RegleCaisseException catch (e) {
      if (!mounted) return;
      setState(() {
        _saisie = '';
        _erreur = e.message;
        _enCours = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Guesto Caisse',
              style: t.headlineMedium?.copyWith(
                fontWeight: FontWeight.w800,
                color: CaisseTokens.accent,
              ),
            ),
            const SizedBox(height: CaisseTokens.espace),
            Text(
              'Entrez votre code',
              style: t.titleMedium?.copyWith(color: CaisseTokens.texteDiscret),
            ),
            const SizedBox(height: CaisseTokens.espace * 2),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < 4; i++)
                  Padding(
                    padding: const EdgeInsets.all(8),
                    child: Icon(
                      i < _saisie.length ? Icons.circle : Icons.circle_outlined,
                      key: Key('point-$i'),
                      size: 28,
                      color: i < _saisie.length
                          ? CaisseTokens.accent
                          : CaisseTokens.texteDiscret,
                    ),
                  ),
              ],
            ),
            SizedBox(
              height: 32,
              child: _erreur == null
                  ? null
                  : Text(
                      _erreur!,
                      key: const Key('erreur-pin'),
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
            ),
            PaveNumerique(
              onChiffre: _chiffre,
              onEffacer: () => setState(() {
                if (_saisie.isNotEmpty) {
                  _saisie = _saisie.substring(0, _saisie.length - 1);
                }
              }),
            ),
          ],
        ),
      ),
    );
  }
}
