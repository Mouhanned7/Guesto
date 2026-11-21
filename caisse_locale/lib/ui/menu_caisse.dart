import 'package:flutter/material.dart';
import 'package:guesto_core/guesto_core.dart';

import '../data/base.dart';
import '../data/services.dart';
import '../theme/caisse_tokens.dart';
import 'apercu.dart';
import 'dialogue_liaison.dart';
import 'ecran_impression.dart';
import 'outils.dart';

/// Les ACTIONS de caisse (fenêtres, et non pages) : rapport X, mouvement
/// d'espèces, clôture Z, tiroir, file d'impression, liaison au cloud. La barre
/// latérale les appelle par leur identifiant ; les PAGES (historique, stock,
/// rapports…) s'ouvrent, elles, dans la zone de contenu.
Future<void> actionCaisse(BuildContext context, String id) async {
  final s = ServicesScope.of(context);
  final session = await s.session.sessionOuverte();
  if (!context.mounted) return;
  switch (id) {
    case 'x':
      if (session == null) return _aucuneSession(context);
      await ouvrirRapport(context, session.id);
    case 'mouvement':
      if (session == null) return _aucuneSession(context);
      await ouvrirMouvement(context);
    case 'z':
      if (session == null) return _aucuneSession(context);
      await ouvrirCloture(context, session);
    case 'tiroir':
      await tenterAvecAutorisation(
        context,
        (aut) => s.impression.ouvrirTiroir(acteur: aut ?? s.acteur.value),
      );
    case 'liaison':
      await ouvrirLiaison(context);
    case 'file':
      await Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const EcranFileImpression()),
      );
  }
}

void _aucuneSession(BuildContext context) {
  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(content: Text('Aucune session de caisse ouverte.')),
  );
}

/// Rapport X ou Z d'une session, avec impression.
Future<void> ouvrirRapport(BuildContext context, String sessionId) async {
  final s = ServicesScope.of(context);
  final texte = await s.tickets.apercuRapport(sessionId);
  if (!context.mounted) return;
  await afficherApercu(
    context,
    titre: 'Rapport de caisse',
    texte: texte,
    actions: [
      FilledButton(
        key: const Key('imprimer-rapport'),
        onPressed: () async {
          await tenter(context, () async {
            await s.tickets.imprimerRapport(sessionId, acteur: s.acteur.value);
          });
        },
        child: const Text('Imprimer'),
      ),
    ],
  );
}

Future<void> ouvrirMouvement(BuildContext context) async {
  final s = ServicesScope.of(context);
  var sens = 'sortie';
  final montant = TextEditingController();
  final motif = TextEditingController();
  await showDialog<void>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) => AlertDialog(
        title: const Text("Mouvement d'espèces"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'sortie', label: Text('Sortie')),
                ButtonSegment(value: 'entree', label: Text('Entrée')),
              ],
              selected: {sens},
              onSelectionChanged: (v) => setState(() => sens = v.first),
            ),
            TextField(
              key: const Key('mouvement-montant'),
              controller: montant,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(labelText: 'Montant (DT)'),
            ),
            TextField(
              key: const Key('mouvement-motif'),
              controller: motif,
              decoration: const InputDecoration(
                labelText: 'Motif (obligatoire)',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Annuler'),
          ),
          FilledButton(
            key: const Key('mouvement-valider'),
            onPressed: () async {
              final m = lireMillimes(montant.text);
              if (m == null) {
                ScaffoldMessenger.of(ctx).showSnackBar(
                  const SnackBar(content: Text('Montant invalide.')),
                );
                return;
              }
              final ok = await tenterAvecAutorisation(
                ctx,
                (aut) => s.session.ajouterMouvement(
                  sens: sens,
                  montant: m,
                  motif: motif.text,
                  acteur: aut ?? s.acteur.value,
                ),
              );
              if (ok && ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Enregistrer'),
          ),
        ],
      ),
    ),
  );
}

/// Clôture Z. Le comptage se fait AVANT de voir l'attendu (clôture aveugle) :
/// l'écart n'apparaît qu'après validation.
Future<void> ouvrirCloture(BuildContext context, SessionCaisse session) async {
  final s = ServicesScope.of(context);
  final nonSoldees = await s.session.notesNonSoldees();
  if (!context.mounted) return;

  const billets = [50000, 20000, 10000, 5000]; // billets tunisiens, en millimes
  final compte = {for (final b in billets) b: 0};
  final pieces = TextEditingController(text: '0');

  final rapport = await showDialog<RapportSessionResultat>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) {
        int total() =>
            compte.entries.fold<int>(0, (a, e) => a + e.key * e.value) +
            (lireMillimes(pieces.text) ?? 0);
        return AlertDialog(
          title: const Text('Clôturer la caisse'),
          content: SizedBox(
            width: 460,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (nonSoldees > 0)
                  Padding(
                    padding: const EdgeInsets.only(bottom: CaisseTokens.espace),
                    child: Text(
                      '⚠ $nonSoldees note(s) encore ouverte(s).',
                      key: const Key('avertissement-notes'),
                      style: TextStyle(color: Theme.of(ctx).colorScheme.error),
                    ),
                  ),
                const Text('Comptez le tiroir :'),
                for (final b in billets)
                  Row(
                    children: [
                      Expanded(child: Text('Billets de ${b ~/ 1000} DT')),
                      IconButton(
                        key: Key('billet-moins-$b'),
                        icon: const Icon(Icons.remove_circle_outline),
                        onPressed: compte[b]! > 0
                            ? () => setState(() => compte[b] = compte[b]! - 1)
                            : null,
                      ),
                      SizedBox(
                        width: 32,
                        child: Text(
                          '${compte[b]}',
                          textAlign: TextAlign.center,
                          key: Key('billet-$b'),
                        ),
                      ),
                      IconButton(
                        key: Key('billet-plus-$b'),
                        icon: const Icon(Icons.add_circle_outline),
                        onPressed: () =>
                            setState(() => compte[b] = compte[b]! + 1),
                      ),
                    ],
                  ),
                TextField(
                  key: const Key('pieces'),
                  controller: pieces,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Pièces et autres (DT)',
                  ),
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: CaisseTokens.espace),
                Text(
                  'Total compté : ${dt(total())}',
                  key: const Key('total-compte'),
                  style: Theme.of(ctx).textTheme.titleLarge,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Annuler'),
            ),
            FilledButton(
              key: const Key('cloturer'),
              onPressed: () async {
                RapportSessionResultat? res;
                final ok = await tenter(ctx, () async {
                  final r = await s.session.cloturer(
                    sessionId: session.id,
                    especesComptees: total(),
                    acteur: s.acteur.value,
                  );
                  res = RapportSessionResultat(r.numeroZ!);
                });
                if (ok && ctx.mounted) Navigator.pop(ctx, res);
              },
              child: const Text('Clôturer'),
            ),
          ],
        );
      },
    ),
  );
  if (rapport != null && context.mounted) {
    await ouvrirRapport(context, session.id);
  }
}

/// Résultat minimal de la boîte de clôture : le numéro du Z émis.
class RapportSessionResultat {
  const RapportSessionResultat(this.numeroZ);
  final int numeroZ;
}
