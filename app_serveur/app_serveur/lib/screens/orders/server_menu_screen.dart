import 'package:flutter/material.dart';
import 'package:app_serveur/data/server_repository.dart';
import 'package:app_serveur/theme/app_colors.dart';
import 'package:app_serveur/widgets/widgets.dart';

/// Menu ouvert depuis la commande — catégories réelles du restaurant (base),
/// puis produits d'une catégorie à ajouter à la commande de la table.
class ServerMenuScreen extends StatelessWidget {
  final String? orderId;
  final String tableLabel;
  const ServerMenuScreen({super.key, this.orderId, this.tableLabel = ''});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgDeep,
      body: Column(
        children: [
          DeepHeader(
            title: tableLabel.isEmpty
                ? 'Menu'
                : 'Menu · ${_tableTitle(tableLabel)}',
            subtitle: 'Choisissez une catégorie',
          ),
          Expanded(
            child: FutureBuilder<List<MenuCategory>>(
              future: ServerRepo.instance.menuCategories(),
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(color: AppColors.brand),
                  );
                }
                final cats = snap.data ?? const [];
                if (cats.isEmpty) {
                  return const Center(
                    child: Text(
                      'Aucune catégorie au menu',
                      style: TextStyle(color: AppColors.textMuted),
                    ),
                  );
                }
                return Padding(
                  padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
                  child: GridView.count(
                    crossAxisCount: 2,
                    crossAxisSpacing: 14,
                    mainAxisSpacing: 14,
                    childAspectRatio: 157 / 130,
                    padding: EdgeInsets.zero,
                    children: [for (final c in cats) _categoryCard(context, c)],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  String _tableTitle(String label) =>
      label.startsWith('T') ? 'Table ${label.substring(1)}' : 'Table $label';

  Widget _categoryCard(BuildContext context, MenuCategory c) {
    return InkWell(
      borderRadius: BorderRadius.circular(22),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => MenuProductsScreen(
            category: c,
            orderId: orderId,
            tableLabel: tableLabel,
          ),
        ),
      ),
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(22)),
        child: Stack(
          fit: StackFit.expand,
          children: [
            AppImage(c.imageUrl ?? ''),
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppColors.bgDeep.withValues(alpha: 0.1),
                    AppColors.bgDeep.withValues(alpha: 0.78),
                  ],
                ),
              ),
            ),
            Positioned(
              left: 14,
              bottom: 12,
              child: Text(
                c.name,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Produits d'une catégorie (base), avec sélection de quantités à ajouter à
/// la commande de la table.
class MenuProductsScreen extends StatefulWidget {
  final MenuCategory category;
  final String? orderId;
  final String tableLabel;
  const MenuProductsScreen({
    super.key,
    required this.category,
    this.orderId,
    this.tableLabel = '',
  });

  @override
  State<MenuProductsScreen> createState() => _MenuProductsScreenState();
}

class _MenuProductsScreenState extends State<MenuProductsScreen> {
  final Map<String, int> _qty = {}; // productId -> quantité choisie
  List<MenuItem> _products = const [];
  bool _adding = false;

  int get _count => _qty.values.fold(0, (s, q) => s + q);
  double get _total =>
      _products.fold(0, (s, p) => s + p.price * (_qty[p.id] ?? 0));

  Future<void> _submit() async {
    if (_count == 0 || _adding) return;
    // Sans commande cible (menu ouvert hors commande) : on retourne juste.
    if (widget.orderId == null) {
      Navigator.of(context).maybePop();
      return;
    }
    setState(() => _adding = true);
    final lines = [
      for (final p in _products)
        if ((_qty[p.id] ?? 0) > 0)
          (
            productId: p.id,
            name: p.name,
            price: p.price,
            image: p.imageUrl,
            qty: _qty[p.id]!,
          ),
    ];
    final err = await ServerRepo.instance.addItemsToOrder(
      widget.orderId!,
      lines,
    );
    if (!mounted) return;
    setState(() => _adding = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          err == null
              ? '$_count produit(s) ajouté(s) à la commande'
              : 'Ajout impossible : $err',
        ),
      ),
    );
    if (err == null) Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgDeep,
      body: Column(
        children: [
          DeepHeader(
            title: widget.category.name,
            subtitle: widget.tableLabel.isEmpty
                ? 'Ajouter à la commande'
                : '${_tableTitle(widget.tableLabel)} · ajouter à la commande',
            trailing: const SquareIconBox(
              Icons.search,
              iconColor: AppColors.textMuted,
            ),
          ),
          Expanded(
            child: FutureBuilder<List<MenuItem>>(
              future: ServerRepo.instance.menuProducts(widget.category.id),
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(color: AppColors.brand),
                  );
                }
                _products = snap.data ?? const [];
                if (_products.isEmpty) {
                  return const Center(
                    child: Text(
                      'Aucun produit dans cette catégorie',
                      style: TextStyle(color: AppColors.textMuted),
                    ),
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
                  itemCount: _products.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, i) => _productRow(_products[i]),
                );
              },
            ),
          ),
          if (_count > 0)
            Padding(
              padding: EdgeInsets.fromLTRB(
                24,
                0,
                24,
                MediaQuery.of(context).padding.bottom + 16,
              ),
              child: Material(
                color: AppColors.brand,
                borderRadius: BorderRadius.circular(18),
                child: InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: _submit,
                  child: SizedBox(
                    height: 56,
                    width: double.infinity,
                    child: Center(
                      child: _adding
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.4,
                                color: Colors.white,
                              ),
                            )
                          : Text(
                              'Ajouter $_count produit${_count > 1 ? 's' : ''} · \$${_total.toStringAsFixed(2)}',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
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

  String _tableTitle(String label) =>
      label.startsWith('T') ? 'Table ${label.substring(1)}' : 'Table $label';

  Widget _productRow(MenuItem p) {
    final qty = _qty[p.id] ?? 0;
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          AppImage(p.imageUrl ?? '', width: 54, height: 54, radius: 13),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  p.name,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                if (p.description.isNotEmpty)
                  Text(
                    p.description,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textMuted,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '\$${p.price.toStringAsFixed(2)}',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              qty == 0
                  ? _plusButton(() => setState(() => _qty[p.id] = 1))
                  : _stepper(p, qty),
            ],
          ),
        ],
      ),
    );
  }

  Widget _plusButton(VoidCallback onTap) => InkWell(
    borderRadius: BorderRadius.circular(9),
    onTap: onTap,
    child: Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        color: AppColors.brand,
        borderRadius: BorderRadius.circular(9),
      ),
      child: const Icon(Icons.add, size: 15, color: Colors.white),
    ),
  );

  Widget _stepper(MenuItem p, int qty) => Row(
    children: [
      _miniBtn(Icons.remove, () {
        setState(() {
          final n = qty - 1;
          if (n <= 0) {
            _qty.remove(p.id);
          } else {
            _qty[p.id] = n;
          }
        });
      }),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Text(
          '$qty',
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
      ),
      _miniBtn(Icons.add, () => setState(() => _qty[p.id] = qty + 1)),
    ],
  );

  Widget _miniBtn(IconData icon, VoidCallback onTap) => InkWell(
    borderRadius: BorderRadius.circular(8),
    onTap: onTap,
    child: Container(
      width: 26,
      height: 26,
      decoration: BoxDecoration(
        color: AppColors.brand,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(icon, size: 14, color: Colors.white),
    ),
  );
}
