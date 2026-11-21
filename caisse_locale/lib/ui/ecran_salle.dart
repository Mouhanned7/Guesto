import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:guesto_core/guesto_core.dart';

import '../data/base.dart';
import '../data/depot_base.dart';
import '../data/services.dart';
import '../theme/caisse_tokens.dart';
import 'ecran_vente.dart';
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
    // L'écran de vente prend TOUT l'écran (navigation racine), comme en ligne.
    await Navigator.of(context, rootNavigator: true).push(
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
        title: const Text('Salle'),
        automaticallyImplyLeading: false,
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
              padding: const EdgeInsets.fromLTRB(32, 26, 32, 26),
              maxCrossAxisExtent: 200,
              mainAxisSpacing: 18,
              crossAxisSpacing: 18,
              childAspectRatio: 1.12,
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
    // Le gabarit des tables du back-office : libre = carte blanche à bord
    // vert ; occupée = carte orange pleine, texte blanc, ombre de marque.
    final occupee = commande != null;
    final texte = occupee ? Colors.white : CaisseTokens.encre;
    return Material(
      color: occupee ? CaisseTokens.accent : Colors.white,
      elevation: occupee ? 6 : 1,
      shadowColor: occupee
          ? CaisseTokens.accent.withValues(alpha: .45)
          : const Color(0x1417131C),
      borderRadius: BorderRadius.circular(CaisseTokens.rayonCarte),
      child: InkWell(
        key: Key('table-${table.id}'),
        borderRadius: BorderRadius.circular(CaisseTokens.rayonCarte),
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(CaisseTokens.rayonCarte),
            border: occupee
                ? null
                : Border.all(color: CaisseTokens.vertLibre, width: 1.5),
          ),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                table.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: texte,
                ),
              ),
              if (occupee)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      dt(commande!.total),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      'N° ${numeroAffiche(commande!)}',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: Colors.white.withValues(alpha: .85),
                      ),
                    ),
                  ],
                )
              else
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: CaisseTokens.vertLibre,
                    borderRadius: BorderRadius.circular(CaisseTokens.pastille),
                  ),
                  child: const Text(
                    'Libre',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: CaisseTokens.vertTexte,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
