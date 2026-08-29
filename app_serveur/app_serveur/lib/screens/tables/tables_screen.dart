import 'package:flutter/material.dart';
import 'package:app_serveur/data/server_repository.dart';
import 'package:app_serveur/models/models.dart';
import 'package:app_serveur/theme/app_colors.dart';
import 'package:app_serveur/widgets/widgets.dart';
import 'package:app_serveur/screens/orders/table_orders_screen.dart';

/// Onglet « Tables » — plan de salle temps réel du serveur (données Supabase).
class TablesScreen extends StatefulWidget {
  const TablesScreen({super.key});

  @override
  State<TablesScreen> createState() => _TablesScreenState();
}

class _TablesScreenState extends State<TablesScreen> {
  final _repo = ServerRepo.instance;
  final _stream = ServerRepo.instance.tablesStream();
  String _greetingName = '';
  String _avatarUrl = '';

  @override
  void initState() {
    super.initState();
    _loadHeader();
  }

  Future<void> _loadHeader() async {
    try {
      final p = await _repo.myProfile();
      if (!mounted) return;
      setState(() {
        _greetingName = p.name.split(' ').first;
        _avatarUrl = p.avatar;
      });
    } catch (_) {
      /* header reste générique */
    }
  }

  /// Tirer pour rafraîchir : recharge le plan de salle ET l'en-tête.
  ///
  /// L'écran est branché sur Realtime, mais un websocket tombé laisse des
  /// données figées sans le signaler. Ce geste est le recours du serveur.
  Future<void> _refresh() async {
    await Future.wait([_repo.refreshAll(), _loadHeader()]);
  }

  String get _greeting {
    final h = DateTime.now().hour;
    final period = (h >= 18 || h < 5) ? 'Bonsoir' : 'Bonjour';
    return _greetingName.isEmpty ? period : '$period, $_greetingName';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgDeep,
      body: SafeArea(
        child: StreamBuilder<List<TableModel>>(
          stream: _stream,
          builder: (context, snap) {
            final tables = snap.data ?? const <TableModel>[];
            final occupied = tables
                .where((t) => t.status != TableStatus.free)
                .length;
            final free = tables.length - occupied;
            final toServe = tables
                .where(
                  (t) =>
                      t.status == TableStatus.ordering ||
                      t.status == TableStatus.awaitingPayment,
                )
                .length;

            return RefreshIndicator(
              color: AppColors.brand,
              backgroundColor: AppColors.surface,
              onRefresh: _refresh,
              child: SingleChildScrollView(
                // `always` : sans contenu débordant (salle vide, 3 tables), un
                // ScrollView non défilable ne déclencherait jamais le geste.
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.only(bottom: 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _header(),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 18, 24, 0),
                      child: Row(
                        children: [
                          _statCard('$occupied', 'Occupées', highlight: true),
                          const SizedBox(width: 12),
                          _statCard('$free', 'Libres'),
                          const SizedBox(width: 12),
                          _statCard('$toServe', 'À servir'),
                        ],
                      ),
                    ),
                    if (snap.connectionState == ConnectionState.waiting)
                      const Padding(
                        padding: EdgeInsets.only(top: 80),
                        child: Center(
                          child: CircularProgressIndicator(
                            color: AppColors.brand,
                          ),
                        ),
                      )
                    else if (tables.isEmpty)
                      const Padding(
                        padding: EdgeInsets.fromLTRB(24, 60, 24, 0),
                        child: EmptyState(
                          icon: Icons.table_restaurant_outlined,
                          title: 'Aucune table',
                          subtitle:
                              "Vous n'êtes assigné à aucune salle pour le moment.",
                        ),
                      )
                    else
                      Padding(
                        padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
                        child: GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          padding: EdgeInsets.zero,
                          itemCount: tables.length,
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 3,
                                crossAxisSpacing: 12,
                                mainAxisSpacing: 12,
                              ),
                          itemBuilder: (context, i) => _tableCard(tables[i]),
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _header() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 18, 24, 0),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _greeting,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textWarm,
                  ),
                ),
                const SizedBox(height: 2),
                const Text(
                  'Tables',
                  style: TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
          SquareIconBox(
            Icons.notifications_none,
            size: 44,
            radius: 14,
            background: AppColors.surfaceOnDeep,
            onTap: () => Navigator.pushNamed(context, '/notifications'),
          ),
          const SizedBox(width: 10),
          InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => Navigator.pushNamed(context, '/profile'),
            child: Avatar(
              url: _avatarUrl,
              name: _greetingName.isEmpty ? 'S' : _greetingName,
              size: 44,
            ),
          ),
        ],
      ),
    );
  }

  Widget _statCard(String value, String label, {bool highlight = false}) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
        decoration: BoxDecoration(
          color: highlight ? AppColors.brand : AppColors.surfaceOnDeep,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: highlight
                    ? Colors.white.withValues(alpha: 0.85)
                    : AppColors.textWarm,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Vignette d'une table occupée : deux moitiés séparées d'un trait
  /// horizontal — en HAUT le nombre d'articles des commandes en cours, en BAS
  /// le numéro de la table. Une table LIBRE reste sobre : le numéro seul,
  /// sans trait ni compteur. Orange = occupée, gris = libre.
  Widget _tableCard(TableModel t) {
    final occupied = t.status != TableStatus.free;
    final mutedOnCard = Colors.white.withValues(alpha: 0.75);
    return Material(
      color: occupied ? AppColors.brand : AppColors.surfaceOnDeep,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        // Une table s'ouvre TOUJOURS sur la liste de ses commandes (avec
        // filtres) — y compris libre, pour consulter son historique.
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) =>
                TableOrdersScreen(tableId: t.id, tableLabel: t.label),
          ),
        ),
        child: Stack(
          children: [
            if (!occupied)
              // Table libre : le numéro seul, plein cadre.
              Positioned.fill(
                child: Center(
                  child: Text(
                    t.label,
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              )
            else
              Column(
                children: [
                  // Moitié haute : les articles en cours sur la table.
                  Expanded(
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '${t.itemsCount}',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              height: 1.1,
                              color: t.itemsCount > 0
                                  ? Colors.white
                                  : mutedOnCard,
                            ),
                          ),
                          Text(
                            'produit${t.itemsCount > 1 ? 's' : ''}',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: mutedOnCard,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  // Le trait horizontal qui coupe la vignette en deux.
                  Container(
                    height: 1,
                    margin: const EdgeInsets.symmetric(horizontal: 12),
                    color: Colors.white.withValues(alpha: 0.35),
                  ),
                  // Moitié basse : le numéro de la table.
                  Expanded(
                    child: Center(
                      child: Text(
                        t.label,
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
