import 'package:flutter/material.dart';
import 'package:app_serveur/models/models.dart';
import 'package:app_serveur/data/mock_data.dart';
import 'package:app_serveur/theme/app_colors.dart';
import 'package:app_serveur/theme/app_theme.dart';
import 'package:app_serveur/util/format.dart';
import 'package:app_serveur/widgets/widgets.dart';

/// Menu the server browses to add items to a table's order.
/// Static demo data — a local cart drives the sticky "Envoyer à la table" bar.
class ServerMenuScreen extends StatefulWidget {
  const ServerMenuScreen({super.key});

  @override
  State<ServerMenuScreen> createState() => _ServerMenuScreenState();
}

class _ServerMenuScreenState extends State<ServerMenuScreen> {
  final Map<String, int> _cart = {};
  int _cat = 0;

  static const _cats = ['Tous', 'Plats', 'Entrées', 'Boissons', 'Desserts'];

  int get _totalItems => _cart.values.fold(0, (a, b) => a + b);

  double get _totalPrice {
    var t = 0.0;
    for (final item in MockData.menu) {
      t += item.price * (_cart[item.name] ?? 0);
    }
    return t;
  }

  void _inc(String name) =>
      setState(() => _cart[name] = (_cart[name] ?? 0) + 1);

  void _dec(String name) => setState(() {
        final q = (_cart[name] ?? 0) - 1;
        if (q <= 0) {
          _cart.remove(name);
        } else {
          _cart[name] = q;
        }
      });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 12, 20, 12),
              child: ScreenHeader(
                title: 'Menu serveur',
                subtitle: 'Ajouter des articles à la table',
              ),
            ),
            _categories(),
            const SizedBox(height: 12),
            Expanded(
              child: GridView.builder(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                itemCount: MockData.menu.length,
                gridDelegate:
                    const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 14,
                  mainAxisSpacing: 14,
                  mainAxisExtent: 214,
                ),
                itemBuilder: (_, i) => _menuCard(MockData.menu[i]),
              ),
            ),
            if (_totalItems > 0) _cartBar(),
          ],
        ),
      ),
    );
  }

  Widget _categories() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          for (int i = 0; i < _cats.length; i++) ...[
            AppChip(_cats[i],
                selected: _cat == i, onTap: () => setState(() => _cat = i)),
            if (i != _cats.length - 1) const SizedBox(width: 8),
          ],
        ],
      ),
    );
  }

  Widget _menuCard(OrderItem item) {
    final qty = _cart[item.name] ?? 0;
    return SurfaceCard(
      padding: const EdgeInsets.all(10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppImage(item.image, width: double.infinity, height: 92, radius: 14),
          const SizedBox(height: 10),
          Text(item.name,
              style: AppText.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis),
          const SizedBox(height: 2),
          Text(money(item.price),
              style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: AppColors.brand)),
          const Spacer(),
          qty == 0
              ? Align(
                  alignment: Alignment.centerRight,
                  child: CircleIconButton(
                    icon: Icons.add,
                    size: 34,
                    background: AppColors.brand,
                    iconColor: Colors.white,
                    onPressed: () => _inc(item.name),
                  ),
                )
              : _qtyStepper(item.name, qty),
        ],
      ),
    );
  }

  Widget _qtyStepper(String name, int qty) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        CircleIconButton(
          icon: Icons.remove,
          size: 34,
          background: AppColors.surfaceAlt,
          onPressed: () => _dec(name),
        ),
        Text('$qty',
            style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary)),
        CircleIconButton(
          icon: Icons.add,
          size: 34,
          background: AppColors.brand,
          iconColor: Colors.white,
          onPressed: () => _inc(name),
        ),
      ],
    );
  }

  Widget _cartBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
      decoration: const BoxDecoration(
        color: AppColors.bg,
        border: Border(top: BorderSide(color: AppColors.line)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              '$_totalItems articles · ${money(_totalPrice)}',
              style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 12),
          PrimaryButton(
            label: 'Envoyer à la table',
            icon: Icons.send,
            expand: false,
            onPressed: () {
              final n = _totalItems;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('$n articles ajoutés à la commande')),
              );
              Navigator.pop(context);
            },
          ),
        ],
      ),
    );
  }
}
