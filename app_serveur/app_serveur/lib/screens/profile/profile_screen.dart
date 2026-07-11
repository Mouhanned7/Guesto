import 'package:flutter/material.dart';
import 'package:app_serveur/models/models.dart';
import 'package:app_serveur/data/mock_data.dart';
import 'package:app_serveur/theme/app_colors.dart';
import 'package:app_serveur/theme/app_theme.dart';
import 'package:app_serveur/util/format.dart';
import 'package:app_serveur/widgets/widgets.dart';
import 'cv_screen.dart';

/// "Profil" tab body / '/profile' route — the logged-in server's account hub.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = MockData.server;
    final restaurants = MockData.linkedRestaurants;

    return Scaffold(
      body: SafeArea(
        top: false,
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            _hero(s),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
              child: Row(
                children: [
                  Expanded(
                    child: StatTile(icon: Icons.receipt_long, value: '${s.ordersServed}', label: 'Commandes'),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: StatTile(icon: Icons.star, value: rating(s.rating), label: 'Note', color: AppColors.star),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: StatTile(
                        icon: Icons.workspace_premium, value: '${s.yearsExperience} ans', label: 'Expérience'),
                  ),
                ],
              ),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 10, 20, 0),
              child: SectionHeader('Mes établissements'),
            ),
            SizedBox(
              height: 92,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                itemCount: restaurants.length,
                separatorBuilder: (_, _) => const SizedBox(width: 12),
                itemBuilder: (_, i) => _establishmentCard(restaurants[i]),
              ),
            ),
            const SizedBox(height: 22),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                children: [
                  _menuRow(
                    context,
                    Icons.badge_outlined,
                    'Mon CV public',
                    AppColors.brand,
                    () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CvScreen())),
                  ),
                  const SizedBox(height: 10),
                  _menuRow(
                    context,
                    Icons.stars,
                    'Points & pourboires',
                    AppColors.star,
                    () => Navigator.pushNamed(context, '/points'),
                  ),
                  const SizedBox(height: 10),
                  _menuRow(
                    context,
                    Icons.chat_bubble_outline,
                    'Messages',
                    AppColors.info,
                    () => Navigator.pushNamed(context, '/messages'),
                  ),
                  const SizedBox(height: 10),
                  _menuRow(
                    context,
                    Icons.notifications_none,
                    'Notifications',
                    AppColors.violet,
                    () => Navigator.pushNamed(context, '/notifications'),
                  ),
                  const SizedBox(height: 10),
                  _menuRow(
                    context,
                    Icons.settings_outlined,
                    'Paramètres',
                    AppColors.textMuted,
                    () => ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Bientôt disponible')),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: GhostButton(
                label: 'Se déconnecter',
                icon: Icons.logout,
                color: AppColors.danger,
                onPressed: () => Navigator.pushNamedAndRemoveUntil(context, '/login', (r) => false),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _hero(ServerProfile s) {
    return GradientHeader(
      child: Column(
        children: [
          Avatar(url: MockData.serverAvatar, name: s.name, size: 78, ringColor: Colors.white),
          const SizedBox(height: 12),
          Text(s.name, style: AppText.h2.copyWith(color: Colors.white)),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .18),
                  borderRadius: BorderRadius.circular(AppRadii.pill),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.badge, size: 14, color: Colors.white),
                    const SizedBox(width: 5),
                    Text(
                      s.srvCode,
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.white),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const VerifiedChip(),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.star, size: 18, color: AppColors.star),
              const SizedBox(width: 6),
              Text(
                rating(s.rating),
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Colors.white),
              ),
              const SizedBox(width: 6),
              Text(
                '(${s.reviewCount} avis)',
                style: TextStyle(fontSize: 12.5, color: Colors.white.withValues(alpha: .85)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _establishmentCard(Restaurant r) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: SizedBox(
        width: 150,
        height: 92,
        child: Stack(
          fit: StackFit.expand,
          children: [
            AppImage(r.cover, width: 150, height: 92),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.transparent, Colors.black.withValues(alpha: .72)],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    r.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Colors.white),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    r.city,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w500, color: Colors.white.withValues(alpha: .85)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _menuRow(BuildContext context, IconData icon, String label, Color color, VoidCallback onTap) {
    return SurfaceCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.tint(color),
              borderRadius: BorderRadius.circular(AppRadii.sm),
            ),
            child: Icon(icon, size: 20, color: color),
          ),
          const SizedBox(width: 14),
          Expanded(child: Text(label, style: AppText.title)),
          const Icon(Icons.chevron_right, color: AppColors.textMuted),
        ],
      ),
    );
  }
}
