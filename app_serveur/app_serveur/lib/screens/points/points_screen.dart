import 'package:flutter/material.dart';
import 'package:app_serveur/theme/app_colors.dart';
import 'package:app_serveur/models/models.dart';
import 'package:app_serveur/data/server_repository.dart';
import 'package:app_serveur/widgets/widgets.dart';

/// Onglet "Points" — solde & transferts (maquette « points serveur »).
class PointsScreen extends StatefulWidget {
  const PointsScreen({super.key});

  @override
  State<PointsScreen> createState() => _PointsScreenState();
}

class _PointsScreenState extends State<PointsScreen> {
  late Future<(int, List<PointsEntry>)> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<(int, List<PointsEntry>)> _load() async {
    int balance = 0;
    List<PointsEntry> history = const [];
    try {
      balance = await ServerRepo.instance.pointsBalance();
    } catch (_) {
      balance = 0;
    }
    try {
      history = await ServerRepo.instance.pointsHistory();
    } catch (_) {
      history = const [];
    }
    return (balance, history);
  }

  /// Tirer pour rafraîchir. Le `await` porte sur le nouveau Future : l'anneau
  /// de rafraîchissement disparaît quand les données sont vraiment là.
  Future<void> _refresh() async {
    ServerRepo.instance.clearCache();
    final next = _load();
    setState(() => _future = next);
    await next;
  }

  /// Formate un entier avec séparateur de milliers (ex. 12450 → « 12,450 »).
  String _thousands(int value) {
    final s = value.abs().toString();
    final buf = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buf.write(',');
      buf.write(s[i]);
    }
    return (value < 0 ? '-' : '') + buf.toString();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgDeep,
      body: SafeArea(
        child: FutureBuilder<(int, List<PointsEntry>)>(
          future: _future,
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done) {
              return const Center(
                child: CircularProgressIndicator(color: AppColors.brand),
              );
            }
            final balance = snap.data?.$1 ?? 0;
            final history = snap.data?.$2 ?? const <PointsEntry>[];
            return RefreshIndicator(
              color: AppColors.brand,
              backgroundColor: AppColors.surface,
              onRefresh: _refresh,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.only(bottom: 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ---- titre ----------------------------------------------------
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 18, 24, 0),
                      child: Row(
                        children: [
                          if (Navigator.of(context).canPop())
                            InkWell(
                              onTap: () => Navigator.of(context).maybePop(),
                              child: const Padding(
                                padding: EdgeInsets.only(right: 12),
                                child: Icon(
                                  Icons.arrow_back_ios_new,
                                  size: 20,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          const Text(
                            'Points',
                            style: TextStyle(
                              fontSize: 21,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                    // ---- carte solde ----------------------------------------------
                    Container(
                      margin: const EdgeInsets.fromLTRB(24, 18, 24, 0),
                      decoration: BoxDecoration(
                        gradient: AppColors.brandGradient,
                        borderRadius: BorderRadius.circular(26),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Stack(
                        children: [
                          Positioned(
                            right: -14,
                            bottom: -18,
                            child: Icon(
                              Icons.star_rounded,
                              size: 130,
                              color: Colors.white.withValues(alpha: 0.25),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 22,
                              vertical: 20,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Solde du restaurant',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                    color: Colors.white.withValues(alpha: 0.9),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      _thousands(balance),
                                      style: const TextStyle(
                                        fontSize: 38,
                                        fontWeight: FontWeight.w800,
                                        color: Colors.white,
                                        height: 1.05,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Padding(
                                      padding: const EdgeInsets.only(bottom: 6),
                                      child: Text(
                                        'pts',
                                        style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w600,
                                          color: Colors.white.withValues(
                                            alpha: 0.9,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  '≈ ${(balance * 0.01).toStringAsFixed(2)} DT en récompenses',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                    color: Colors.white.withValues(alpha: 0.85),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    // ---- actions --------------------------------------------------
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 18, 24, 0),
                      child: Row(
                        children: [
                          _action(Icons.send_outlined, 'Envoyer'),
                          const SizedBox(width: 12),
                          _action(Icons.download_outlined, 'Prendre'),
                          const SizedBox(width: 12),
                          _action(Icons.autorenew, 'Convertir'),
                        ],
                      ),
                    ),
                    // ---- formulaire d'envoi ---------------------------------------
                    Container(
                      margin: const EdgeInsets.fromLTRB(24, 20, 24, 0),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceOnDeep,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Envoyer des points à un client',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 13),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 11,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.bgDeep,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Row(
                              children: const [
                                Icon(
                                  Icons.search,
                                  size: 18,
                                  color: AppColors.textWarm,
                                ),
                                SizedBox(width: 10),
                                Text(
                                  'Table 4 · Omar',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                    color: AppColors.textWarm,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 11),
                          Container(
                            padding: const EdgeInsets.fromLTRB(16, 6, 8, 6),
                            decoration: BoxDecoration(
                              color: AppColors.bgDeep,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Row(
                              children: [
                                const Expanded(
                                  child: Text.rich(
                                    TextSpan(
                                      text: '250',
                                      style: TextStyle(
                                        fontSize: 24,
                                        fontWeight: FontWeight.w700,
                                        color: Colors.white,
                                      ),
                                      children: [
                                        TextSpan(
                                          text: ' pts',
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w500,
                                            color: AppColors.textWarm,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                _stepBtn(Icons.remove, AppColors.surfaceOnDeep),
                                const SizedBox(width: 8),
                                _stepBtn(Icons.add, AppColors.brand),
                              ],
                            ),
                          ),
                          const SizedBox(height: 13),
                          SizedBox(
                            width: double.infinity,
                            height: 50,
                            child: GestureDetector(
                              onTap: () =>
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Bientôt disponible'),
                                    ),
                                  ),
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: AppColors.brand,
                                  borderRadius: BorderRadius.circular(15),
                                ),
                                child: const Center(
                                  child: Text(
                                    'Envoyer 250 pts',
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    // ---- historique -----------------------------------------------
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
                      child: history.isEmpty
                          ? const EmptyState(
                              icon: Icons.history,
                              title: 'Aucune transaction',
                              subtitle: 'Vos points apparaîtront ici.',
                            )
                          : Column(
                              children: [
                                for (var i = 0; i < history.length; i++) ...[
                                  if (i > 0) const SizedBox(height: 11),
                                  _ledgerRowFor(history[i]),
                                ],
                              ],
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

  Widget _action(IconData icon, String label) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 15),
        decoration: BoxDecoration(
          color: AppColors.surfaceOnDeep,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: AppColors.tint(AppColors.brand),
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(icon, size: 21, color: AppColors.brand),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _stepBtn(IconData icon, Color bg) {
    return Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(11),
      ),
      child: Icon(icon, size: 16, color: Colors.white),
    );
  }

  Widget _ledgerRowFor(PointsEntry e) {
    final positive = e.points >= 0;
    final IconData icon = switch (e.type) {
      PointsTxType.tip => Icons.volunteer_activism,
      PointsTxType.transfer => Icons.arrow_upward,
      PointsTxType.conversion => Icons.autorenew,
      PointsTxType.earned =>
        positive ? Icons.arrow_downward : Icons.arrow_upward,
    };
    final Color iconColor = positive ? AppColors.success : AppColors.brand;
    final String amount = (positive ? '+' : '−') + e.points.abs().toString();
    final Color amountColor = positive ? AppColors.success : AppColors.textWarm;
    return _ledgerRow(icon, iconColor, e.label, e.timeAgo, amount, amountColor);
  }

  Widget _ledgerRow(
    IconData icon,
    Color iconColor,
    String title,
    String time,
    String amount,
    Color amountColor,
  ) {
    return Row(
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: AppColors.tint(iconColor, 0.15),
            borderRadius: BorderRadius.circular(11),
          ),
          child: Icon(icon, size: 17, color: iconColor),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 1),
              Text(
                time,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textWarm,
                ),
              ),
            ],
          ),
        ),
        Text(
          amount,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: amountColor,
          ),
        ),
      ],
    );
  }
}
