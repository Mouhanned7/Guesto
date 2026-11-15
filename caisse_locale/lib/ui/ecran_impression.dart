import 'package:flutter/material.dart';

import '../data/base.dart';
import '../data/services.dart';
import 'apercu.dart';

/// File d'impression : ce qui est sorti, ce qui attend, ce qui bloque. Un
/// ticket qui ne sort pas doit se VOIR, pas se perdre en silence.
class EcranFileImpression extends StatelessWidget {
  const EcranFileImpression({super.key});

  @override
  Widget build(BuildContext context) {
    final s = ServicesScope.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text("File d'impression"),
        actions: [
          TextButton(
            key: const Key('reessayer-tout'),
            onPressed: s.impression.reessayerMaintenant,
            child: const Text('Réessayer tout'),
          ),
        ],
      ),
      body: StreamBuilder<List<TravailImpression>>(
        stream: s.impression.suivreRecents(),
        builder: (context, snap) {
          final jobs = snap.data ?? const <TravailImpression>[];
          if (jobs.isEmpty) return const Center(child: Text('Aucun travail'));
          return ListView.separated(
            itemCount: jobs.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (_, i) {
              final j = jobs[i];
              final (icone, etat) = switch (j.etat) {
                'imprime' => (Icons.check_circle_outline, 'imprimé'),
                'abandonne' => (Icons.cancel_outlined, 'abandonné'),
                _ => (Icons.hourglass_bottom, 'en attente'),
              };
              return ListTile(
                key: Key('travail-${j.id}'),
                leading: Icon(icone),
                title: Text(j.titre),
                subtitle: Text(
                  [
                    etat,
                    if (j.tentatives > 0) '${j.tentatives} essai(s)',
                    if (j.derniereErreur != null) j.derniereErreur!,
                  ].join(' · '),
                ),
                onTap: () =>
                    afficherApercu(context, titre: j.titre, texte: j.apercu),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: 'Réimprimer',
                      icon: const Icon(Icons.print),
                      onPressed: () => s.impression.reimprimer(j.id),
                    ),
                    if (j.etat == 'en_attente')
                      IconButton(
                        tooltip: 'Abandonner',
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () => s.impression.abandonner(j.id),
                      ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
