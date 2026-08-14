import 'package:flutter/material.dart';
import 'package:app_serveur/theme/app_colors.dart';
import 'package:app_serveur/widgets/widgets.dart';
import 'package:app_serveur/models/models.dart';
import 'package:app_serveur/data/server_repository.dart';
import 'package:app_serveur/screens/orders/history_screen.dart';

/// Données agrégées de l'écran Stats (profil + compteurs + revenu + avis).
typedef _StatsData = ({
  ServerProfile? profile,
  ({int today, int week, int total, int served, int inProgress}) stats,
  RevenueStats revenue,
  List<Review> reviews,
});

/// Onglet "Stats" — performance & avis (maquette « analytics & reviews »).
class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key});

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  late Future<_StatsData> _future;

  /// Période du revenu : 7 jours (semaine) ou 30 jours (mois).
  int _days = 7;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  /// Charge le profil, les compteurs, le revenu et les avis. Toute erreur est
  /// absorbée silencieusement (valeurs à 0 / listes vides).
  Future<_StatsData> _load() async {
    final repo = ServerRepo.instance;
    final results = await Future.wait([
      repo.myProfile().then<ServerProfile?>((p) => p).catchError((_) => null),
      repo
          .orderStats()
          .then<({int today, int week, int total, int served, int inProgress})>(
            (s) => s,
          )
          .catchError(
            (_) => (today: 0, week: 0, total: 0, served: 0, inProgress: 0),
          ),
      repo
          .revenueStats(days: _days)
          .then<RevenueStats>((r) => r)
          .catchError((_) => RevenueStats.empty(_days)),
      repo.reviews().then<List<Review>>((r) => r).catchError((_) => <Review>[]),
    ]);
    return (
      profile: results[0] as ServerProfile?,
      stats:
          results[1]
              as ({int today, int week, int total, int served, int inProgress}),
      revenue: results[2] as RevenueStats,
      reviews: results[3] as List<Review>,
    );
  }

  /// Tirer pour rafraîchir. `clearCache()` : une réaffectation de salle par le
  /// back-office change le périmètre des chiffres, pas seulement leur valeur.
  Future<void> _refresh() async {
    ServerRepo.instance.clearCache();
    final next = _load();
    setState(() {
      _future = next;
    });
    await next;
  }

  void _setPeriod(int days) {
    if (days == _days) return;
    setState(() {
      _days = days;
      _future = _load();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 18, 24, 0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Performance',
                    style: TextStyle(
                      fontSize: 23,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  // Sélecteur de période réel : recharge les chiffres.
                  Row(
                    children: [
                      _periodChip('7 j', 7),
                      const SizedBox(width: 7),
                      _periodChip('30 j', 30),
                    ],
                  ),
                ],
              ),
            ),
            Expanded(
              child: FutureBuilder<_StatsData>(
                future: _future,
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return const Center(
                      child: CircularProgressIndicator(color: AppColors.brand),
                    );
                  }
                  final data = snapshot.data;
                  final stats =
                      data?.stats ??
                      (today: 0, week: 0, total: 0, served: 0, inProgress: 0);
                  final profile = data?.profile;
                  final reviews = data?.reviews ?? const <Review>[];
                  final revenue = data?.revenue ?? RevenueStats.empty(_days);
                  return RefreshIndicator(
                    color: AppColors.brand,
                    backgroundColor: AppColors.surface,
                    onRefresh: _refresh,
                    child: SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.only(bottom: 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _revenueCard(revenue),
                          _myOrders(context, stats),
                          _smallStats(profile),
                          if (reviews.isNotEmpty) ...[
                            _sectionHeader('Avis récents', 'Voir tout'),
                            Padding(
                              padding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
                              child: Column(
                                children: [
                                  for (final r in reviews.take(3)) ...[
                                    _reviewCard(r),
                                    if (r != reviews.take(3).last)
                                      const SizedBox(height: 11),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Chip de période (7 j / 30 j) — recharge réellement les données.
  Widget _periodChip(String label, int days) {
    final on = days == _days;
    return Material(
      color: on ? AppColors.brand : AppColors.surface,
      borderRadius: BorderRadius.circular(11),
      child: InkWell(
        borderRadius: BorderRadius.circular(11),
        onTap: () => _setPeriod(days),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: on ? Colors.white : AppColors.textMuted,
            ),
          ),
        ),
      ),
    );
  }

  // ---- carte revenu : chiffres RÉELS du serveur + histogramme par jour -----
  Widget _revenueCard(RevenueStats revenue) {
    final bars = revenue.bars;
    final labels = revenue.dayLabels();
    final change = revenue.changePct;
    final positive = change >= 0;
    // Au-delà d'une semaine, l'axe des jours devient illisible : on le masque.
    final showLabels = bars.length <= 10;

    return Container(
      margin: const EdgeInsets.fromLTRB(24, 16, 24, 0),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      decoration: BoxDecoration(
        color: AppColors.bgDeep,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Revenu généré · ${revenue.days} derniers jours',
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: AppColors.textMuted,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${revenue.total.toStringAsFixed(revenue.total >= 1000 ? 0 : 2)} DT',
                style: const TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                  height: 1.1,
                ),
              ),
              const SizedBox(width: 9),
              if (revenue.total > 0 || change != 0)
                Padding(
                  padding: const EdgeInsets.only(bottom: 5),
                  child: Text(
                    '${positive ? '+' : ''}${change.toStringAsFixed(0)}%',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: positive ? AppColors.success : AppColors.danger,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          if (revenue.total == 0)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 18),
              child: Text(
                'Aucune commande encaissée sur la période.',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textFaint,
                ),
              ),
            )
          else ...[
            SizedBox(
              height: 64,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (var i = 0; i < bars.length; i++) ...[
                    Expanded(
                      child: Container(
                        // Hauteur minimale pour qu'un jour sans vente reste visible.
                        height: (64 * bars[i]).clamp(4.0, 64.0),
                        decoration: BoxDecoration(
                          // Le jour le plus fort de la période est mis en avant.
                          color: bars[i] >= 0.999
                              ? AppColors.brand
                              : const Color(0xFF252C35),
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                    ),
                    if (i < bars.length - 1) const SizedBox(width: 6),
                  ],
                ],
              ),
            ),
            if (showLabels) ...[
              const SizedBox(height: 7),
              Row(
                children: [
                  for (var i = 0; i < labels.length; i++) ...[
                    Expanded(
                      child: Text(
                        labels[i],
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textFaint,
                        ),
                      ),
                    ),
                    if (i < labels.length - 1) const SizedBox(width: 6),
                  ],
                ],
              ),
            ],
          ],
        ],
      ),
    );
  }

  // ---- mes commandes -------------------------------------------------------
  Widget _myOrders(
    BuildContext context,
    ({int today, int week, int total, int served, int inProgress}) stats,
  ) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Mes commandes',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.textMuted,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _orderStat('${stats.today}', "Aujourd'hui", gradient: true),
              const SizedBox(width: 10),
              _orderStat('${stats.week}', 'Cette semaine'),
              const SizedBox(width: 10),
              _orderStat('${stats.total}', 'Total'),
            ],
          ),
          const SizedBox(height: 10),
          Material(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const HistoryScreen()),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 11,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: AppColors.tint(AppColors.success, 0.15),
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: const Icon(
                        Icons.check,
                        size: 16,
                        color: AppColors.success,
                      ),
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Text(
                        '${stats.served} prêtes · ${stats.inProgress} en cours',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    const Text(
                      'Voir',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.brand,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _orderStat(String value, String label, {bool gradient = false}) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          gradient: gradient ? AppColors.brandGradient : null,
          color: gradient ? null : AppColors.surface,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w800,
                color: gradient ? Colors.white : AppColors.textPrimary,
                height: 1.1,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: gradient
                    ? Colors.white.withValues(alpha: 0.9)
                    : AppColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---- note moyenne / avis clients -----------------------------------------
  Widget _smallStats(ServerProfile? profile) {
    final rating = (profile?.rating ?? 0).toStringAsFixed(1);
    final reviewCount = profile?.reviewCount ?? 0;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 14, 24, 0),
      child: Row(
        children: [
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.star, size: 16, color: AppColors.star),
                      const SizedBox(width: 5),
                      Text(
                        rating,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  const Text(
                    'Note moyenne',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$reviewCount',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  const Text(
                    'Avis clients',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionHeader(String title, String action) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 22, 24, 0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          Text(
            action,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: AppColors.brand,
            ),
          ),
        ],
      ),
    );
  }

  /// Étoiles pleines/vides à partir d'une note (ex. 4.0 → ★★★★☆).
  String _starsFor(double rating) {
    final full = rating.round().clamp(0, 5);
    return '★' * full + '☆' * (5 - full);
  }

  Widget _reviewCard(Review review) {
    final sub = review.timeAgo.isEmpty
        ? review.restaurant
        : (review.restaurant.isEmpty
              ? review.timeAgo
              : '${review.restaurant} · ${review.timeAgo}');
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Avatar(url: review.avatar, name: review.author, size: 34),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      review.author,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      sub,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                _starsFor(review.rating),
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppColors.star,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            review.comment,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w400,
              color: AppColors.textSecondary,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}
