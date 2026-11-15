import 'package:flutter/material.dart';
import 'package:guesto_core/guesto_core.dart';

import '../data/base.dart';
import '../data/encaissement_depot.dart';
import '../data/services.dart';
import '../theme/caisse_tokens.dart';
import 'outils.dart';

/// Encaissement : moyen, montant (par défaut le restant), reçu et rendu.
///
/// Un montant reçu supérieur au montant encaissé donne soit un RENDU, soit un
/// POURBOIRE (« garder la monnaie ») : un surplus ne se saisit jamais comme
/// montant, la règle `encaisser` du SQL le refuse.
Future<bool> ouvrirEncaissement(BuildContext context, Commande commande) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (_) => DialogueEncaissement(commande: commande),
  );
  return r ?? false;
}

class DialogueEncaissement extends StatefulWidget {
  const DialogueEncaissement({super.key, required this.commande});

  final Commande commande;

  @override
  State<DialogueEncaissement> createState() => _EtatDialogueEncaissement();
}

class _EtatDialogueEncaissement extends State<DialogueEncaissement> {
  MoyenPaiement _moyen = MoyenPaiement.cash;
  int? _restant;
  final _montant = TextEditingController();
  int? _recu; // espèces : ce que le client a tendu
  bool _garderMonnaie = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_restant == null) _charger();
  }

  Future<void> _charger() async {
    final s = ServicesScope.of(context);
    final r = await s.encaissement.restant(widget.commande.id);
    if (!mounted) return;
    setState(() {
      _restant = r;
      _montant.text = formaterMillimes(r);
    });
  }

  int? get _montantSaisi => lireMillimes(_montant.text);

  int get _rendu {
    final m = _montantSaisi, r = _recu;
    if (_moyen != MoyenPaiement.cash || m == null || r == null || r <= m) {
      return 0;
    }
    return r - m;
  }

  Future<void> _encaisser() async {
    final s = ServicesScope.of(context);
    final m = _montantSaisi;
    if (m == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Montant invalide.')));
      return;
    }
    final rendu = _rendu;
    final ok = await tenterAvecAutorisation(context, (aut) async {
      await s.encaissement.encaisser(
        commandeId: widget.commande.id,
        moyen: _moyen,
        montant: m,
        pourboire: _garderMonnaie ? rendu : 0,
        acteur: s.acteur.value,
        autorisePar: aut,
      );
    });
    if (!ok || !mounted) return;
    if (rendu > 0 && !_garderMonnaie) {
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Rendu monnaie'),
          content: Text(
            dt(rendu),
            key: const Key('rendu'),
            style: Theme.of(ctx).textTheme.displaySmall,
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('OK'),
            ),
          ],
        ),
      );
    }
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final restant = _restant;
    return AlertDialog(
      title: const Text('Encaisser'),
      content: SizedBox(
        width: 460,
        child: restant == null
            ? const SizedBox(
                height: 80,
                child: Center(child: CircularProgressIndicator()),
              )
            : Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Reste à payer',
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                  Text(
                    dt(restant),
                    key: const Key('restant'),
                    style: Theme.of(context).textTheme.displaySmall,
                  ),
                  const SizedBox(height: CaisseTokens.espace),
                  SegmentedButton<MoyenPaiement>(
                    segments: const [
                      ButtonSegment(
                        value: MoyenPaiement.cash,
                        label: Text('Espèces'),
                        icon: Icon(Icons.payments_outlined),
                      ),
                      ButtonSegment(
                        value: MoyenPaiement.card,
                        label: Text('Carte'),
                        icon: Icon(Icons.credit_card),
                      ),
                    ],
                    selected: {_moyen},
                    onSelectionChanged: (v) => setState(() => _moyen = v.first),
                  ),
                  const SizedBox(height: CaisseTokens.espace),
                  TextField(
                    key: const Key('montant'),
                    controller: _montant,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Montant à encaisser (DT)',
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                  if (_moyen == MoyenPaiement.cash) ...[
                    const SizedBox(height: CaisseTokens.espace),
                    Text('Reçu', style: Theme.of(context).textTheme.labelLarge),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        OutlinedButton(
                          key: const Key('recu-exact'),
                          onPressed: () =>
                              setState(() => _recu = _montantSaisi),
                          child: const Text('Exact'),
                        ),
                        for (final b in const [5, 10, 20, 50])
                          OutlinedButton(
                            key: Key('recu-$b'),
                            onPressed: () => setState(() => _recu = b * 1000),
                            child: Text('$b DT'),
                          ),
                      ],
                    ),
                    if (_rendu > 0) ...[
                      const SizedBox(height: CaisseTokens.espace),
                      Text(
                        'Rendu : ${dt(_rendu)}',
                        key: const Key('rendu-apercu'),
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      SwitchListTile(
                        key: const Key('garder-monnaie'),
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Garder la monnaie en pourboire'),
                        value: _garderMonnaie,
                        onChanged: (v) => setState(() => _garderMonnaie = v),
                      ),
                    ],
                  ],
                ],
              ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Annuler'),
        ),
        FilledButton(
          key: const Key('valider-encaissement'),
          onPressed: restant == null || restant <= 0 ? null : _encaisser,
          child: const Text('Encaisser'),
        ),
      ],
    );
  }
}
