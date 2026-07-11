import 'package:flutter/material.dart';
import 'package:app_serveur/models/models.dart';
import 'package:app_serveur/data/mock_data.dart';
import 'package:app_serveur/theme/app_colors.dart';
import 'package:app_serveur/theme/app_theme.dart';
import 'package:app_serveur/util/format.dart';
import 'package:app_serveur/widgets/widgets.dart';

/// Points & tips wallet for the server: balance hero, quick actions and
/// a signed ledger of points transactions. Static demo data only.
class PointsScreen extends StatelessWidget {
  const PointsScreen({super.key});

  void _snack(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  /// Maps a transaction type to its (icon, color) presentation.
  (IconData, Color) _typeStyle(PointsTxType type) {
    switch (type) {
      case PointsTxType.earned:
        return (Icons.add_circle_outline, AppColors.success);
      case PointsTxType.tip:
        return (Icons.volunteer_activism, AppColors.amber);
      case PointsTxType.transfer:
        return (Icons.send, AppColors.info);
      case PointsTxType.conversion:
        return (Icons.account_balance_wallet, AppColors.violet);
    }
  }

  Widget _entryRow(PointsEntry e) {
    final (icon, color) = _typeStyle(e.type);
    final positive = e.points >= 0;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: SurfaceCard(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.tint(color),
                borderRadius: BorderRadius.circular(AppRadii.sm),
              ),
              child: Icon(icon, size: 20, color: color),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(e.label,
                      style: AppText.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 2),
                  Text(e.sublabel,
                      style: AppText.small,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  points(e.points),
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: positive ? AppColors.success : AppColors.danger,
                  ),
                ),
                const SizedBox(height: 2),
                Text(e.timeAgo, style: AppText.tiny),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const ScreenHeader(title: 'Points & pourboires'),
              const SizedBox(height: 20),

              // ---- Hero balance card ------------------------------------
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  gradient: AppColors.brandGradient,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: AppShadows.brand,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Solde de points',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.8),
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${MockData.pointsBalance} pts',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 34,
                        fontWeight: FontWeight.w800,
                        height: 1.05,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '= ${money(MockData.pointsBalance * 0.01)}',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.85),
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 18),
                    Container(
                      height: 1,
                      color: Colors.white.withValues(alpha: 0.22),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Icon(Icons.volunteer_activism,
                            size: 18,
                            color: Colors.white.withValues(alpha: 0.9)),
                        const SizedBox(width: 8),
                        Text(
                          'Pourboires cumulés',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.9),
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          money(MockData.tipsBalance),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // ---- Quick actions ----------------------------------------
              Row(
                children: [
                  Expanded(
                    child: PrimaryButton(
                      label: 'Convertir en TND',
                      icon: Icons.account_balance_wallet,
                      expand: false,
                      onPressed: () =>
                          _snack(context, 'Conversion — bientôt disponible'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: GhostButton(
                      label: 'Envoyer à un client',
                      icon: Icons.send,
                      expand: false,
                      onPressed: () =>
                          _snack(context, 'Sélectionnez un client'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // ---- Info card --------------------------------------------
              SurfaceCard(
                color: AppColors.tint(AppColors.brand, 0.10),
                border: Border.all(color: AppColors.tint(AppColors.brand, 0.22)),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.info_outline,
                        size: 20, color: AppColors.brand),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text(
                        'Sur chaque vente (commission de 8 %), vous recevez 25 %. '
                        '1 point = 0,01 TND.',
                        style: AppText.small,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // ---- History ----------------------------------------------
              const SectionHeader('Historique'),
              ...MockData.pointsEntries.map(_entryRow),
            ],
          ),
        ),
      ),
    );
  }
}
