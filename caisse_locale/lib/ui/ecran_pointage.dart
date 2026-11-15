import 'package:flutter/material.dart';

import '../data/base.dart';
import '../data/pointage_depot.dart';
import '../data/services.dart';
import '../theme/caisse_tokens.dart';
import 'outils.dart';

/// Pointage : la personne connectée marque son arrivée ou son départ ; les
/// responsables voient les présents et les heures du jour.
class EcranPointage extends StatefulWidget {
  const EcranPointage({super.key});

  @override
  State<EcranPointage> createState() => _EtatPointage();
}

class _EtatPointage extends State<EcranPointage> {
  int _version = 0;

  @override
  Widget build(BuildContext context) {
    final s = ServicesScope.of(context);
    final acteur = s.acteur.value;
    return Scaffold(
      appBar: AppBar(title: const Text('Pointage')),
      body: ListView(
        padding: const EdgeInsets.all(CaisseTokens.espace),
        children: [
          if (acteur != null)
            FutureBuilder<Pointage?>(
              key: ValueKey('moi-$_version'),
              future: s.pointage.enCours(acteur.id),
              builder: (context, snap) {
                final present = snap.data != null;
                return ListTile(
                  title: Text(present ? '${acteur.nom} : présent' : '${acteur.nom} : absent', key: const Key('pointage-etat')),
                  trailing: FilledButton(
                    key: const Key('pointer'),
                    onPressed: () async {
                      final arrivee = await s.pointage.pointer(acteur);
                      if (!context.mounted) return;
                      message(context, arrivee ? 'Arrivée enregistrée.' : 'Départ enregistré.');
                      setState(() => _version++);
                    },
                    child: Text(present ? 'Pointer mon départ' : "Pointer mon arrivée"),
                  ),
                );
              },
            ),
          const Divider(),
          Text('Présents', style: Theme.of(context).textTheme.titleMedium),
          StreamBuilder<List<Pointage>>(
            key: ValueKey('presents-$_version'),
            stream: s.pointage.suivrePresents(),
            builder: (context, snap) {
              final l = snap.data ?? const <Pointage>[];
              if (l.isEmpty) return const Text('Personne');
              return Column(children: [for (final p in l) ListTile(dense: true, title: Text(p.nomPersonnel), subtitle: Text('depuis ${p.entreLe.toLocal().toString().substring(11, 16)}'))]);
            },
          ),
          const Divider(),
          Text("Heures d'aujourd'hui (responsables)", style: Theme.of(context).textTheme.titleMedium),
          FutureBuilder<List<HeuresPersonnel>>(
            key: ValueKey('heures-$_version'),
            future: () {
              final (du, au) = s.rapports.jourLocal(s.horloge());
              return s.pointage.heures(du, au, acteur: acteur);
            }(),
            builder: (context, snap) {
              if (snap.hasError) return const Text('Réservé aux responsables.');
              final l = snap.data ?? const <HeuresPersonnel>[];
              if (l.isEmpty) return const Text('Aucune heure');
              return Column(children: [for (final h in l) ListTile(dense: true, title: Text(h.nom), trailing: Text('${h.texte}${h.enCours ? ' (en cours)' : ''}'))]);
            },
          ),
        ],
      ),
    );
  }
}
