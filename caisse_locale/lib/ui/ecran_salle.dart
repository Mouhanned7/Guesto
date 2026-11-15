import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:guesto_core/guesto_core.dart';

import '../data/base.dart';
import '../data/depot_base.dart';
import '../data/services.dart';
import '../theme/caisse_tokens.dart';
import 'ecran_vente.dart';
import 'dialogue_liaison.dart';
import 'menu_caisse.dart';
import 'outils.dart';

/// Plan de salle : une carte par table, occupée ou libre. Un appui ouvre la
/// vente en cours, ou en démarre une.
class EcranSalle extends StatefulWidget {
  const EcranSalle({super.key});

  @override
  State<EcranSalle> createState() => _EtatEcranSalle();
}

class _EtatEcranSalle extends State<EcranSalle> {
  bool _sessionDemandee = false;
  StreamSubscription<Map<String, Object?>>? _lan;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Les téléphones et les écrans cuisine prévenent la caisse : demande
    // d'encaissement, commande prête…
    _lan ??= ServicesScope.of(context).lan.evenementsCaisse.listen((e) {
      if (!mounted) return;
      SystemSound.play(SystemSoundType.alert);
      message(context, '${e['titre']} — ${e['corps']}');
    });
    if (!_sessionDemandee) {
      _sessionDemandee = true;
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _proposerOuvertureDeCaisse(),
      );
    }
  }

  Future<void> _proposerOuvertureDeCaisse() async {
    final s = ServicesScope.of(context);
    if (await s.session.sessionOuverte() != null || !mounted) return;
    final saisie = await demanderTexte(
      context,
      titre: 'Ouvrir la caisse',
      indication: 'Fond de caisse (DT)',
      valeur: '0',
      clavier: const TextInputType.numberWithOptions(decimal: true),
      confirmer: 'Ouvrir',
    );
    if (saisie == null || !mounted) return;
    final fond = lireMillimes(saisie);
    if (fond == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Montant invalide.')));
      return;
    }
    await tenter(
      context,
      () => s.session.ouvrir(fondInitial: fond, acteur: s.acteur.value),
    );
  }

  Future<void> _ouvrir(TableSalle table, Commande? existante) async {
    final s = ServicesScope.of(context);
    var id = existante?.id;
    if (id == null) {
      final ok = await tenter(context, () async {
        id = await s.commandes.ouvrirVente(
          tableId: table.id,
          acteur: s.acteur.value,
        );
      });
      if (!ok) return;
    }
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => EcranVente(commandeId: id!, table: table),
      ),
    );
  }

  @override
  void dispose() {
    _lan?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = ServicesScope.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text('Salle — ${s.catalogue.restaurant?.nom ?? ''}'),
        actions: [
          ValueListenableBuilder(
            valueListenable: s.acteur,
            builder: (_, a, _) =>
                Center(child: Text(a?.nom ?? '', key: const Key('acteur'))),
          ),
          const PastilleSync(),
          const MenuCaisse(),
          IconButton(
            key: const Key('verrouiller'),
            tooltip: 'Verrouiller',
            icon: const Icon(Icons.lock_outline),
            onPressed: () => s.acteur.value = null,
          ),
        ],
      ),
      body: StreamBuilder<List<TableSalle>>(
        stream: s.commandes.suivreTables(),
        builder: (context, tables) => StreamBuilder<List<Commande>>(
          stream: s.commandes.suivreOuvertes(),
          builder: (context, ouvertes) {
            final parTable = {
              for (final c in ouvertes.data ?? const <Commande>[]) c.tableId: c,
            };
            return GridView.extent(
              padding: const EdgeInsets.all(CaisseTokens.espace),
              maxCrossAxisExtent: 200,
              mainAxisSpacing: CaisseTokens.espace,
              crossAxisSpacing: CaisseTokens.espace,
              childAspectRatio: 1.3,
              children: [
                for (final t in tables.data ?? const <TableSalle>[])
                  _CarteTable(
                    table: t,
                    commande: parTable[t.id],
                    onTap: () => _ouvrir(t, parTable[t.id]),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _CarteTable extends StatelessWidget {
  const _CarteTable({
    required this.table,
    required this.commande,
    required this.onTap,
  });

  final TableSalle table;
  final Commande? commande;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final occupee = commande != null;
    final t = Theme.of(context).textTheme;
    final couleur = occupee ? CaisseTokens.accent : CaisseTokens.succes;
    return Material(
      color: occupee ? const Color(0xFF2E1F1B) : CaisseTokens.surface,
      borderRadius: BorderRadius.circular(CaisseTokens.rayonCarte),
      child: InkWell(
        key: Key('table-${table.id}'),
        borderRadius: BorderRadius.circular(CaisseTokens.rayonCarte),
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(CaisseTokens.rayonCarte),
            border: Border.all(
              color: couleur.withValues(alpha: 0.7),
              width: 1.5,
            ),
          ),
          padding: const EdgeInsets.all(CaisseTokens.espace),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                table.label,
                style: t.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              if (occupee) ...[
                Text(
                  dt(commande!.total),
                  style: t.titleLarge?.copyWith(
                    color: CaisseTokens.accent,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  'N° ${numeroAffiche(commande!)}',
                  style: t.bodySmall?.copyWith(
                    color: CaisseTokens.texteDiscret,
                  ),
                ),
              ] else
                Text('Libre', style: t.titleSmall?.copyWith(color: couleur)),
            ],
          ),
        ),
      ),
    );
  }
}
