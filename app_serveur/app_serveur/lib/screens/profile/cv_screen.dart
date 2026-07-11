import 'package:flutter/material.dart';
import 'package:app_serveur/models/models.dart';
import 'package:app_serveur/data/mock_data.dart';
import 'package:app_serveur/theme/app_colors.dart';
import 'package:app_serveur/theme/app_theme.dart';
import 'package:app_serveur/util/format.dart';
import 'package:app_serveur/widgets/widgets.dart';

/// The server's public "CV" — what restaurants see: stats, career, reviews.
class CvScreen extends StatelessWidget {
  const CvScreen({super.key});

  void _copied(BuildContext context) => ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lien du CV copié')),
      );

  @override
  Widget build(BuildContext context) {
    final s = MockData.server;
    final career = MockData.career;
    final reviews = MockData.reviews;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ScreenHeader(
                title: 'CV public',
                subtitle: 'Ce que voient les restaurants',
                actions: [
                  CircleIconButton(icon: Icons.share_outlined, onPressed: () => _copied(context)),
                ],
              ),
              const SizedBox(height: 20),
              SurfaceCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Avatar(url: MockData.serverAvatar, name: s.name, size: 64),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(s.name, style: AppText.h2),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 8,
                                runSpacing: 6,
                                children: [
                                  SoftBadge(label: s.srvCode, color: AppColors.brand, icon: Icons.badge),
                                  const VerifiedChip(),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  const Icon(Icons.star, size: 16, color: AppColors.star),
                                  const SizedBox(width: 4),
                                  Text(
                                    rating(s.rating),
                                    style: const TextStyle(
                                        fontSize: 13.5, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                                  ),
                                  const SizedBox(width: 6),
                                  Text('(${s.reviewCount} avis)', style: AppText.small),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text(s.bio, style: AppText.body),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: StatTile(icon: Icons.receipt_long, value: '${s.ordersServed}', label: 'Commandes'),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: StatTile(
                        icon: Icons.star, value: rating(s.rating), label: 'Note moyenne', color: AppColors.star),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: StatTile(
                        icon: Icons.workspace_premium,
                        value: '${s.yearsExperience} ans',
                        label: 'Expérience',
                        color: AppColors.violet),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: StatTile(
                        icon: Icons.reviews_outlined,
                        value: '${s.reviewCount}',
                        label: 'Avis',
                        color: AppColors.info),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              const SectionHeader('Parcours'),
              for (int i = 0; i < career.length; i++) ...[
                _careerRow(career[i]),
                if (i != career.length - 1) const SizedBox(height: 10),
              ],
              const SizedBox(height: 24),
              const SectionHeader('Avis clients'),
              for (int i = 0; i < reviews.length; i++) ...[
                _reviewCard(reviews[i]),
                if (i != reviews.length - 1) const SizedBox(height: 12),
              ],
              const SizedBox(height: 22),
              PrimaryButton(label: 'Partager mon CV', icon: Icons.share, onPressed: () => _copied(context)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _stars(double r, {double size = 14}) => Row(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(
          5,
          (i) => Icon(i < r ? Icons.star : Icons.star_border, size: size, color: AppColors.star),
        ),
      );

  Widget _careerRow(CareerEntry e) {
    return SurfaceCard(
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Color(e.logoColor),
              borderRadius: BorderRadius.circular(AppRadii.sm),
            ),
            child: Text(
              e.restaurant.substring(0, 1),
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Colors.white),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(e.restaurant, style: AppText.title),
                const SizedBox(height: 2),
                Text(e.city, style: AppText.small),
                const SizedBox(height: 2),
                Text(e.period, style: AppText.tiny),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.star, size: 14, color: AppColors.star),
                  const SizedBox(width: 3),
                  Text(
                    rating(e.rating),
                    style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text('${e.orders} cmd', style: AppText.tiny),
            ],
          ),
        ],
      ),
    );
  }

  Widget _reviewCard(Review r) {
    return SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Avatar(url: r.avatar, name: r.author, size: 38),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      r.author,
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                    ),
                    const SizedBox(height: 2),
                    Text(r.timeAgo, style: AppText.tiny),
                  ],
                ),
              ),
              _stars(r.rating, size: 15),
            ],
          ),
          const SizedBox(height: 10),
          Text(r.comment, style: AppText.body),
          const SizedBox(height: 8),
          Text(
            r.restaurant,
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.brand),
          ),
        ],
      ),
    );
  }
}
