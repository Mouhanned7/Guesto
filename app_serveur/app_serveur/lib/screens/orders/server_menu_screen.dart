import 'package:flutter/material.dart';
import 'package:app_serveur/data/app_images.dart';
import 'package:app_serveur/theme/app_colors.dart';
import 'package:app_serveur/widgets/widgets.dart';

/// Menu ouvert depuis la commande — choix de catégorie (maquette
/// « menu · catégories »), puis produits (maquette « menu · produits »).
class ServerMenuScreen extends StatelessWidget {
  const ServerMenuScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          const DeepHeader(title: 'Menu · Table 4', subtitle: 'Choisissez une catégorie'),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
              child: GridView.count(
                crossAxisCount: 2,
                crossAxisSpacing: 14,
                mainAxisSpacing: 14,
                childAspectRatio: 157 / 130,
                padding: EdgeInsets.zero,
                children: [
                  _categoryCard(context, Img.catEntrees, 'Entrées'),
                  _categoryCard(context, Img.catPlats, 'Plats', selected: true),
                  _categoryCard(context, Img.catBoissons, 'Boissons'),
                  _categoryCard(context, Img.catDesserts, 'Desserts'),
                ],
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.only(bottom: MediaQuery.of(context).padding.bottom + 32),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: const [
                Icon(Icons.arrow_forward, size: 15, color: AppColors.textHint),
                SizedBox(width: 8),
                Text('Sélectionnez « Plats » pour voir les produits',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: AppColors.textHint)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _categoryCard(BuildContext context, String image, String label, {bool selected = false}) {
    return InkWell(
      borderRadius: BorderRadius.circular(22),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => MenuProductsScreen(category: label)),
      ),
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          border: selected ? Border.all(color: AppColors.brand, width: 2) : null,
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            AppImage(image),
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppColors.bgDeep.withValues(alpha: 0.1),
                    AppColors.bgDeep.withValues(alpha: 0.75),
                  ],
                ),
              ),
            ),
            Positioned(
              left: 14,
              bottom: 12,
              child: Text(label, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Colors.white)),
            ),
            if (selected)
              Positioned(
                top: 10,
                right: 10,
                child: Container(
                  width: 22,
                  height: 22,
                  decoration: const BoxDecoration(shape: BoxShape.circle, color: AppColors.brand),
                  child: const Icon(Icons.check, size: 13, color: Colors.white),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Produits d'une catégorie, à ajouter à la commande de la table.
class MenuProductsScreen extends StatelessWidget {
  final String category;
  const MenuProductsScreen({super.key, this.category = 'Plats'});

  static final _products = [
    (Img.biryani, 'Hyderabadi Biryani', 'Riz épicé, poulet, raita', 12.00),
    (Img.noodles, 'Shrimp Noodles', 'Nouilles sautées, crevettes', 7.50),
    (Img.papad, 'Crispy Papad', 'Galette croustillante', 1.00),
    (Img.butterChicken, 'Butter Chicken', 'Sauce tomate crémeuse', 14.00),
    (Img.tandooriWrap, 'Tandoori Wrap', 'Poulet grillé, legumes', 9.50),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          DeepHeader(
            title: category,
            subtitle: 'Table 4 · ajouter à la commande',
            trailing: const SquareIconBox(Icons.search, iconColor: AppColors.textMuted),
          ),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
              itemCount: _products.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, i) {
                final (image, name, desc, price) = _products[i];
                return Container(
                  padding: const EdgeInsets.all(11),
                  decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(18)),
                  child: Row(
                    children: [
                      AppImage(image, width: 54, height: 54, radius: 13),
                      const SizedBox(width: 13),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(name, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                            Text(desc, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: AppColors.textMuted)),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text('\$${price.toStringAsFixed(2)}',
                              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                          const SizedBox(height: 6),
                          Container(
                            width: 28,
                            height: 28,
                            decoration: BoxDecoration(color: AppColors.brand, borderRadius: BorderRadius.circular(9)),
                            child: const Icon(Icons.add, size: 15, color: Colors.white),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(24, 0, 24, MediaQuery.of(context).padding.bottom + 16),
            child: Material(
              color: AppColors.brand,
              borderRadius: BorderRadius.circular(18),
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () => Navigator.of(context).maybePop(),
                child: const SizedBox(
                  height: 56,
                  width: double.infinity,
                  child: Center(
                    child: Text(
                      'Ajouter 2 produits à la commande · \$21.00',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
