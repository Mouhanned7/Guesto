import 'package:flutter/material.dart';
import 'package:app_serveur/data/app_images.dart';
import 'package:app_serveur/data/server_repository.dart';
import 'package:app_serveur/models/models.dart';
import 'package:app_serveur/theme/app_colors.dart';
import 'package:app_serveur/widgets/widgets.dart';

/// CV public du serveur (maquette « CV du serveur »), branché sur Supabase.
class CvScreen extends StatefulWidget {
  const CvScreen({super.key});

  @override
  State<CvScreen> createState() => _CvScreenState();
}

class _CvScreenState extends State<CvScreen> {
  late final Future<_CvData> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<_CvData> _load() async {
    final results = await Future.wait([
      ServerRepo.instance.myProfile(),
      ServerRepo.instance.career(),
      ServerRepo.instance.reviews(),
    ]);
    return _CvData(
      profile: results[0] as ServerProfile,
      career: results[1] as List<CareerEntry>,
      reviews: results[2] as List<Review>,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: FutureBuilder<_CvData>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.brand),
            );
          }
          final data = snap.data;
          if (data == null) return _body(context, null);
          return _body(context, data);
        },
      ),
    );
  }

  Widget _body(BuildContext context, _CvData? data) {
    final profile = data?.profile;
    final career = data?.career ?? const <CareerEntry>[];
    final reviews = data?.reviews ?? const <Review>[];

    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ---- couverture + avatar ----------------------------------------
          Stack(
            clipBehavior: Clip.none,
            children: [
              SizedBox(
                height: 210,
                width: double.infinity,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    AppImage(Img.cvCover),
                    Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            AppColors.bg.withValues(alpha: 0.4),
                            AppColors.bg.withValues(alpha: 0.95),
                          ],
                        ),
                      ),
                    ),
                    Positioned(
                      top: MediaQuery.of(context).padding.top + 10,
                      left: 24,
                      child: InkWell(
                        onTap: () => Navigator.of(context).maybePop(),
                        child: const Icon(
                          Icons.arrow_back_ios_new,
                          size: 20,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Positioned(
                left: 24,
                bottom: -56,
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: AppColors.bg, width: 3),
                  ),
                  child: Avatar(
                    url: profile?.avatar,
                    name: profile?.name ?? '',
                    size: 86,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 66),
          // ---- nom + note --------------------------------------------------
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        profile?.name ?? '',
                        style: const TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Serveur · ${profile?.srvCode ?? ''}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.star, size: 15, color: AppColors.star),
                      const SizedBox(width: 5),
                      Text(
                        (profile?.rating ?? 0).toStringAsFixed(1),
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          // ---- segments (maquette : Commandes / Expérience / Avis) ---------
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
            child: Row(
              children: [
                _segment('Commandes', active: true),
                const SizedBox(width: 10),
                _segment('Expérience'),
                const SizedBox(width: 10),
                _segment('Avis'),
              ],
            ),
          ),
          // ---- expériences -------------------------------------------------
          if (career.isNotEmpty) ...[
            const Padding(
              padding: EdgeInsets.fromLTRB(24, 22, 24, 12),
              child: Text(
                'Expériences',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                children: [
                  for (var i = 0; i < career.length; i++) ...[
                    if (i > 0) const SizedBox(height: 14),
                    _experience(career[i]),
                  ],
                ],
              ),
            ),
          ],
          // ---- avis reçus --------------------------------------------------
          if (reviews.isNotEmpty) ...[
            const Padding(
              padding: EdgeInsets.fromLTRB(24, 22, 24, 12),
              child: Text(
                'Avis reçus',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                children: [
                  for (var i = 0; i < reviews.length; i++) ...[
                    if (i > 0) const SizedBox(height: 11),
                    _review(reviews[i]),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _segment(String label, {bool active = false}) {
    return Expanded(
      child: Container(
        height: 44,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: active ? AppColors.tint(AppColors.brand) : AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: active
              ? Border.all(color: AppColors.brand.withValues(alpha: 0.5))
              : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: active ? AppColors.brand : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }

  Widget _experience(CareerEntry entry) {
    final letter = entry.restaurant.isEmpty
        ? '?'
        : entry.restaurant.characters.first.toUpperCase();
    return Row(
      children: [
        Container(
          width: 44,
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(13),
          ),
          child: Text(
            letter,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: Color(entry.logoColor),
            ),
          ),
        ),
        const SizedBox(width: 13),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      entry.restaurant,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    entry.period,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textFaint,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                entry.city,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _review(Review review) {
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
              Avatar(url: review.avatar, name: review.author, size: 32),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      review.author,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      review.restaurant,
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                _stars(review.rating),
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
            '« ${review.comment} »',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w400,
              height: 1.5,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  static String _stars(double rating) {
    final filled = rating.round().clamp(0, 5);
    return '★' * filled + '☆' * (5 - filled);
  }
}

class _CvData {
  final ServerProfile profile;
  final List<CareerEntry> career;
  final List<Review> reviews;
  const _CvData({
    required this.profile,
    required this.career,
    required this.reviews,
  });
}
