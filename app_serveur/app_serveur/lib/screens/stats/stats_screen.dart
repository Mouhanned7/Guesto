import 'package:flutter/material.dart';
import 'package:app_serveur/theme/app_colors.dart';
import 'package:app_serveur/widgets/widgets.dart';
import 'package:app_serveur/models/models.dart';
import 'package:app_serveur/data/server_repository.dart';
import 'package:app_serveur/screens/orders/history_screen.dart';

/// Données agrégées de l'écran Stats (profil + compteurs + avis).
typedef _StatsData = ({
  ServerProfile? profile,
  ({int today, int week, int total, int served, int inProgress}) stats,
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

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  /// Charge le profil, les compteurs de commandes et les avis. Toute erreur est
  /// absorbée silencieusement (valeurs à 0 / listes vides).
  Future<_StatsData> _load() async {
    final repo = ServerRepo.instance;
    final results = await Future.wait([
      repo.myProfile().then<ServerProfile?>((p) => p).catchError((_) => null),
      repo.orderStats().then<({int today, int week, int total, int served, int inProgress})>(
        (s) => s,
      ).catchError(
        (_) => (today: 0, week: 0, total: 0, served: 0, inProgress: 0),
      ),
      repo.reviews().then<List<Review>>((r) => r).catchError((_) => <Review>[]),
    ]);
    return (
      profile: results[0] as ServerProfile?,
      stats: results[1] as ({int today, int week, int total, int served, int inProgress}),
      reviews: results[2] as List<Review>,
    );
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
                children: const [
                  Text('Performance', style: TextStyle(fontSize: 23, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                  Row(
                    children: [
                      Text('Cette semaine', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.textMuted)),
                      SizedBox(width: 5),
                      Icon(Icons.keyboard_arrow_down, size: 17, color: AppColors.textMuted),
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
                  final stats = data?.stats ??
                      (today: 0, week: 0, total: 0, served: 0, inProgress: 0);
                  final profile = data?.profile;
                  final reviews = data?.reviews ?? const <Review>[];
                  return SingleChildScrollView(
                    padding: const EdgeInsets.only(bottom: 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _revenueCard(),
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
                                  if (r != reviews.take(3).last) const SizedBox(height: 11),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ],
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

  // ---- carte revenu + mini bar chart (décoratif) --------------------------
  Widget _revenueCard() {
    const bars = [
      (0.42, false), (0.58, false), (0.50, false), (0.74, true), (0.64, false), (0.88, true), (1.0, true),
    ];
    return Container(
      margin: const EdgeInsets.fromLTRB(24, 16, 24, 0),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      decoration: BoxDecoration(color: AppColors.bgDeep, borderRadius: BorderRadius.circular(24)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Revenu généré', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.textMuted)),
          const SizedBox(height: 4),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: const [
              Text('\$4,820', style: TextStyle(fontSize: 34, fontWeight: FontWeight.w800, color: Colors.white, height: 1.1)),
              SizedBox(width: 9),
              Padding(
                padding: EdgeInsets.only(bottom: 5),
                child: Text('+18%', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.success)),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 64,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final (h, hot) in bars) ...[
                  Expanded(
                    child: Container(
                      height: 64 * h,
                      decoration: BoxDecoration(
                        color: hot ? AppColors.brand : const Color(0xFF252C35),
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                  ),
                  if ((h, hot) != bars.last) const SizedBox(width: 9),
                ],
              ],
            ),
          ),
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
          const Text('Mes commandes', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textMuted)),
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
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const HistoryScreen())),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                child: Row(
                  children: [
                    Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(color: AppColors.tint(AppColors.success, 0.15), borderRadius: BorderRadius.circular(9)),
                      child: const Icon(Icons.check, size: 16, color: AppColors.success),
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Text('${stats.served} servies · ${stats.inProgress} en cours', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                    ),
                    const Text('Voir', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.brand)),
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
            Text(value, style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: gradient ? Colors.white : AppColors.textPrimary, height: 1.1)),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: gradient ? Colors.white.withValues(alpha: 0.9) : AppColors.textMuted),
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
              decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(18)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.star, size: 16, color: AppColors.star),
                      const SizedBox(width: 5),
                      Text(rating, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                    ],
                  ),
                  const SizedBox(height: 2),
                  const Text('Note moyenne', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: AppColors.textMuted)),
                ],
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
              decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(18)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('$reviewCount', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                  const SizedBox(height: 2),
                  const Text('Avis clients', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: AppColors.textMuted)),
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
          Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
          Text(action, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.brand)),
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
        : (review.restaurant.isEmpty ? review.timeAgo : '${review.restaurant} · ${review.timeAgo}');
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(16)),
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
                    Text(review.author, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                    Text(sub, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: AppColors.textMuted)),
                  ],
                ),
              ),
              Text(_starsFor(review.rating), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.star)),
            ],
          ),
          const SizedBox(height: 8),
          Text(review.comment, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w400, color: AppColors.textSecondary, height: 1.45)),
        ],
      ),
    );
  }
}
