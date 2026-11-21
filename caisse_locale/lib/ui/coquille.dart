import 'package:flutter/material.dart';

import '../data/services.dart';
import '../theme/caisse_tokens.dart';
import 'dialogue_liaison.dart';
import 'ecran_appareils.dart';
import 'ecran_gestion.dart';
import 'ecran_historique.dart';
import 'ecran_pointage.dart';
import 'ecran_rapports.dart';
import 'ecran_salle.dart';
import 'ecran_stock.dart';
import 'menu_caisse.dart';

/// LA COQUILLE de la caisse : la barre latérale du back-office en ligne
/// (`AdminSidebar`) et, à droite, la page choisie.
///
/// Deux sortes d'entrées, comme en ligne :
/// * PILOTAGE — des PAGES (salle, historique, rapports, stock, carte…) qui
///   s'affichent dans la zone de contenu, la barre restant visible ;
/// * CAISSE — des GESTES (rapport X, mouvement d'espèces, tiroir, clôture Z…)
///   qui ouvrent une fenêtre par-dessus la page en cours.
///
/// L'écran de vente, lui, prend tout l'écran : c'est l'écran de vente en ligne,
/// qui a son propre bandeau et son bouton de retour.
class CoquilleCaisse extends StatefulWidget {
  const CoquilleCaisse({super.key});

  @override
  State<CoquilleCaisse> createState() => _EtatCoquille();
}

/// Une entrée de la barre : une page, ou un geste.
class _Entree {
  const _Entree(this.id, this.libelle, this.icone, {this.page});
  final String id;
  final String libelle;
  final IconData icone;
  final Widget Function()? page;
}

final _pilotage = <_Entree>[
  _Entree(
    'salle',
    'Salle',
    Icons.table_restaurant_outlined,
    page: () => const EcranSalle(),
  ),
  _Entree(
    'historique',
    'Historique des tickets',
    Icons.receipt_long_outlined,
    page: () => const EcranHistorique(),
  ),
  _Entree(
    'rapports',
    'Rapports',
    Icons.insights_outlined,
    page: () => const EcranRapports(),
  ),
  _Entree(
    'stock',
    'Stock',
    Icons.inventory_2_outlined,
    page: () => const EcranStock(),
  ),
  _Entree(
    'gestion',
    'Carte, tables, personnel',
    Icons.tune,
    page: () => const EcranGestion(),
  ),
  _Entree(
    'appareils',
    'Appareils (réseau local)',
    Icons.devices_other_outlined,
    page: () => const EcranAppareils(),
  ),
  _Entree(
    'pointage',
    'Pointage',
    Icons.badge_outlined,
    page: () => const EcranPointage(),
  ),
];

/// Les gestes de caisse : libellé court sur la tuile, libellé complet en
/// infobulle. En tuiles 3 × 2 plutôt qu'en liste : toute la barre tient sur un
/// écran tactile de 1366 × 768 sans défiler.
const _caisse = <(_Entree, String)>[
  (_Entree('x', 'Rapport X', Icons.summarize_outlined), 'Rapport X'),
  (_Entree('mouvement', "Mouvement d'espèces", Icons.swap_vert), 'Espèces'),
  (
    _Entree('tiroir', 'Ouvrir le tiroir', Icons.point_of_sale_outlined),
    'Tiroir',
  ),
  (_Entree('file', "File d'impression", Icons.print_outlined), 'Impressions'),
  (
    _Entree('z', 'Clôturer la caisse (Z)', Icons.lock_clock_outlined),
    'Clôture Z',
  ),
  (_Entree('liaison', 'Liaison au cloud', Icons.cloud_outlined), 'Cloud'),
];

class _EtatCoquille extends State<CoquilleCaisse> {
  String _page = 'salle';
  final _clair = construireThemeClair();

  @override
  Widget build(BuildContext context) {
    final page = _pilotage.firstWhere((e) => e.id == _page);
    return Scaffold(
      body: Row(
        children: [
          _barre(context),
          // Les PAGES ont le thème clair du back-office ; la barre et l'écran
          // de vente gardent le thème sombre de la caisse en ligne.
          Expanded(
            // Une navigation PAR PAGE : ses sous-pages (Gestion → Carte…)
            // s'ouvrent ICI, barre latérale visible et thème clair conservé,
            // comme dans le back-office. Seul l'écran de vente passe par la
            // navigation racine, en plein écran.
            child: Theme(
              data: _clair,
              child: Navigator(
                key: ValueKey(_page),
                onGenerateRoute: (_) =>
                    MaterialPageRoute<void>(builder: (_) => page.page!()),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _barre(BuildContext context) {
    final s = ServicesScope.of(context);
    return Container(
      width: CaisseTokens.largeurBarre,
      color: CaisseTokens.barre,
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Logotype : « guesto » en blanc, le point orange de la marque.
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 10),
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: 'guesto'),
                  TextSpan(
                    text: '.',
                    style: TextStyle(color: CaisseTokens.accent),
                  ),
                ],
              ),
              style: TextStyle(
                color: Colors.white,
                fontSize: 26,
                fontWeight: FontWeight.w900,
                letterSpacing: -.5,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 2, 10, 0),
            child: Text(
              s.catalogue.restaurant?.nom ?? 'Caisse',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: CaisseTokens.barreTexte,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _section('PILOTAGE'),
                  for (final e in _pilotage)
                    _ligne(
                      e,
                      actif: e.id == _page,
                      onTap: () => setState(() => _page = e.id),
                    ),
                  _section('CAISSE'),
                  GridView.count(
                    crossAxisCount: 3,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 6,
                    crossAxisSpacing: 6,
                    childAspectRatio: 1.35,
                    children: [
                      for (final (e, court) in _caisse)
                        _tuile(e, court, () => actionCaisse(context, e.id)),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          _pied(context),
        ],
      ),
    );
  }

  Widget _section(String titre) => Padding(
    padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
    child: Text(
      titre,
      style: const TextStyle(
        color: CaisseTokens.barreSection,
        fontSize: 11,
        fontWeight: FontWeight.w600,
        letterSpacing: 1,
      ),
    ),
  );

  /// Une entrée, au gabarit du back-office : active = fond orange + ombre.
  Widget _ligne(_Entree e, {bool actif = false, required VoidCallback onTap}) {
    return Padding(
      padding: const EdgeInsets.only(top: 2),
      child: Material(
        color: actif ? CaisseTokens.accent : Colors.transparent,
        borderRadius: BorderRadius.circular(CaisseTokens.rayonNav),
        shadowColor: CaisseTokens.accent.withValues(alpha: .5),
        elevation: actif ? 4 : 0,
        child: InkWell(
          key: Key('nav-${e.id}'),
          borderRadius: BorderRadius.circular(CaisseTokens.rayonNav),
          onTap: onTap,
          child: ConstrainedBox(
            // Cible tactile : 44 px, comme le back-office en ligne (~41 px).
            constraints: const BoxConstraints(minHeight: 44),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: Row(
                children: [
                  Icon(
                    e.icone,
                    size: 19,
                    color: actif ? Colors.white : CaisseTokens.barreTexte,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      e.libelle,
                      style: TextStyle(
                        color: actif ? Colors.white : CaisseTokens.barreTexte,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Une tuile de geste de caisse : icône + libellé court, comme une touche.
  Widget _tuile(_Entree e, String court, VoidCallback onTap) => Tooltip(
    message: e.libelle,
    child: Material(
      color: CaisseTokens.barrePied,
      borderRadius: BorderRadius.circular(CaisseTokens.rayonNav),
      child: InkWell(
        key: Key('nav-${e.id}'),
        borderRadius: BorderRadius.circular(CaisseTokens.rayonNav),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(e.icone, size: 20, color: CaisseTokens.barreTexte),
              const SizedBox(height: 3),
              Text(
                court,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: CaisseTokens.barreTexte,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  /// La personne connectée, la synchro et le verrou — le bloc du bas de la
  /// barre en ligne (nom du restaurant + bouton de déconnexion).
  Widget _pied(BuildContext context) {
    final s = ServicesScope.of(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: CaisseTokens.barrePied,
        borderRadius: BorderRadius.circular(14),
      ),
      child: ValueListenableBuilder(
        valueListenable: s.acteur,
        builder: (_, a, _) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // État de la synchro sur sa propre ligne : « Hors ligne · 3 en
            // attente » ne tiendrait pas à côté du nom.
            const PastilleSync(),
            Row(
              children: [
                CircleAvatar(
                  radius: 19,
                  backgroundColor: CaisseTokens.accent,
                  child: Text(
                    (a?.nom.isNotEmpty ?? false)
                        ? a!.nom[0].toUpperCase()
                        : '?',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        a?.nom ?? '',
                        key: const Key('acteur'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        a?.roleCaisse.libelle ?? '',
                        style: const TextStyle(
                          color: Color(0xFF8B8490),
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  key: const Key('verrouiller'),
                  tooltip: 'Verrouiller',
                  style: IconButton.styleFrom(
                    backgroundColor: CaisseTokens.surfaceTouche,
                    foregroundColor: CaisseTokens.barreTexte,
                    minimumSize: const Size(40, 40),
                  ),
                  icon: const Icon(Icons.lock_outline, size: 19),
                  onPressed: () => s.acteur.value = null,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
