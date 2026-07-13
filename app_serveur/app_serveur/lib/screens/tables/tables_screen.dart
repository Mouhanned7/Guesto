import 'package:flutter/material.dart';
import 'package:app_serveur/data/app_images.dart';
import 'package:app_serveur/data/mock_data.dart';
import 'package:app_serveur/theme/app_colors.dart';
import 'package:app_serveur/widgets/widgets.dart';
import 'package:app_serveur/screens/orders/order_detail_screen.dart';

/// Onglet "Tables" — écran d'accueil du serveur (maquette « tables screen »).
class TablesScreen extends StatelessWidget {
  const TablesScreen({super.key});

  static const _tiles = [
    _TableTile('T1', 'Ali · 4p', true, Color(0xFF171C23)),
    _TableTile('T2', 'Sara · 2p', true, AppColors.amber),
    _TableTile('T3', 'Libre', false, AppColors.successDeep),
    _TableTile('T4', 'Omar · 6p', true, Color(0xFF171C23)),
    _TableTile('T5', 'Libre', false, AppColors.successDeep),
    _TableTile('T6', 'Libre', false, AppColors.successDeep),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgDeep,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ---- header : salutation + cloche + avatar --------------------
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 18, 24, 0),
                child: Row(
                  children: [
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Bonsoir, Karim', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.textWarm)),
                          SizedBox(height: 2),
                          Text('Tables', style: TextStyle(fontSize: 23, fontWeight: FontWeight.w700, color: Colors.white)),
                        ],
                      ),
                    ),
                    _bellButton(context),
                    const SizedBox(width: 10),
                    AppImage(Img.avatarOmar, width: 44, height: 44, radius: 14),
                  ],
                ),
              ),
              // ---- rangée de stats -----------------------------------------
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 18, 24, 0),
                child: Row(
                  children: [
                    _statCard('7', 'Occupées', highlight: true),
                    const SizedBox(width: 12),
                    _statCard('5', 'Libres'),
                    const SizedBox(width: 12),
                    _statCard('4', 'À servir'),
                  ],
                ),
              ),
              // ---- grille de tables ----------------------------------------
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
                child: GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  padding: EdgeInsets.zero,
                  itemCount: _tiles.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                  ),
                  itemBuilder: (context, i) => _tableCard(context, _tiles[i]),
                ),
              ),
              // ---- nommer la table -----------------------------------------
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 22, 24, 0),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(color: AppColors.surfaceOnDeep, borderRadius: BorderRadius.circular(20)),
                  child: const Row(
                    children: [
                      Icon(Icons.person_outline, size: 22, color: AppColors.brand),
                      SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Nommer la table T2', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.white)),
                            SizedBox(height: 1),
                            Text('Associer un client / réservation', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: AppColors.textWarm)),
                          ],
                        ),
                      ),
                      Icon(Icons.chevron_right, size: 22, color: AppColors.textWarm),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _bellButton(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        SquareIconBox(
          Icons.notifications_none,
          size: 44,
          radius: 14,
          background: AppColors.surfaceOnDeep,
          onTap: () => Navigator.pushNamed(context, '/notifications'),
        ),
        Positioned(
          top: -3,
          right: -3,
          child: Container(
            constraints: const BoxConstraints(minWidth: 16),
            height: 16,
            padding: const EdgeInsets.symmetric(horizontal: 3),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.brand,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.bgDeep, width: 2),
            ),
            child: const Text('4', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: Colors.white, height: 1)),
          ),
        ),
      ],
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
            Text(value, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: Colors.white)),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: highlight ? Colors.white.withValues(alpha: 0.85) : AppColors.textWarm,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tableCard(BuildContext context, _TableTile t) {
    return Material(
      color: t.occupied ? AppColors.brand : AppColors.surfaceOnDeep,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: t.occupied
            ? () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => OrderDetailScreen(order: MockData.orders.first)),
                )
            : null,
        child: Padding(
          padding: const EdgeInsets.all(11),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Icon(Icons.table_restaurant_outlined, size: 18, color: t.occupied ? Colors.white : const Color(0xFF5D574F)),
                  Container(width: 8, height: 8, decoration: BoxDecoration(shape: BoxShape.circle, color: t.dot)),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(t.label, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700, color: Colors.white)),
                  Text(
                    t.sub,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: t.occupied ? Colors.white.withValues(alpha: 0.85) : AppColors.textWarm,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TableTile {
  final String label;
  final String sub;
  final bool occupied;
  final Color dot;
  const _TableTile(this.label, this.sub, this.occupied, this.dot);
}
