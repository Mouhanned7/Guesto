import 'package:flutter/material.dart';
import 'package:app_serveur/models/models.dart';
import 'package:app_serveur/theme/app_colors.dart';
import 'package:app_serveur/widgets/widgets.dart';
import 'server_menu_screen.dart';
import 'package:app_serveur/screens/messages/chat_screen.dart';
import 'package:app_serveur/data/mock_data.dart';

/// Commande entrante (maquette « incoming order ») — groupée par convive.
class OrderDetailScreen extends StatelessWidget {
  final Order order;
  const OrderDetailScreen({super.key, required this.order});

  static const _avatarColors = [AppColors.brand, AppColors.info, Color(0xFF8A4FBE)];

  String get _timeAgo {
    final m = DateTime.now().difference(order.placedAt).inMinutes;
    return m < 60 ? 'il y a $m min' : 'il y a ${m ~/ 60} h';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          // ---- header sombre -----------------------------------------------
          Container(
            width: double.infinity,
            padding: EdgeInsets.fromLTRB(24, MediaQuery.of(context).padding.top + 14, 24, 18),
            decoration: const BoxDecoration(
              color: AppColors.bgDeep,
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
            ),
            child: Row(
              children: [
                InkWell(
                  onTap: () => Navigator.of(context).maybePop(),
                  child: const Icon(Icons.arrow_back_ios_new, size: 20, color: Colors.white),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Table ${order.tableLabel.replaceFirst('T', '')} · ${order.seatCount} convives',
                        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: Colors.white),
                      ),
                      Text(
                        'Commande #${order.number} · $_timeAgo',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: AppColors.textMuted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          // ---- articles groupés par convive --------------------------------
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
              children: [
                for (final (i, p) in order.participants.indexed) ...[
                  _dinerHeader(p, i),
                  const SizedBox(height: 9),
                  for (final item in order.byDiner[p.name] ?? <OrderItem>[]) ...[
                    _itemCard(item, dashed: p.isGuest),
                    const SizedBox(height: 9),
                  ],
                  const SizedBox(height: 7),
                ],
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Text('Total · ${order.itemCount} articles',
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textMuted)),
                      Text('\$${order.subtotal.toStringAsFixed(2)}',
                          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.brand)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          // ---- actions ------------------------------------------------------
          Padding(
            padding: EdgeInsets.fromLTRB(24, 0, 24, MediaQuery.of(context).padding.bottom + 16),
            child: Column(
              children: [
                Material(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ServerMenuScreen())),
                    child: Container(
                      height: 48,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.surfaceHi),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: const [
                          Icon(Icons.restaurant_menu, size: 18, color: AppColors.brand),
                          SizedBox(width: 9),
                          Text('Ouvrir le menu · ajouter des produits',
                              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Material(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(18),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(18),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => ChatScreen(thread: MockData.threads.first)),
                        ),
                        child: const SizedBox(
                          width: 56,
                          height: 56,
                          child: Icon(Icons.chat_bubble_outline, size: 22, color: AppColors.textPrimary),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Material(
                        color: AppColors.brand,
                        borderRadius: BorderRadius.circular(18),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(18),
                          onTap: () {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Commande confirmée — envoyée en cuisine')),
                            );
                            Navigator.of(context).maybePop();
                          },
                          child: const SizedBox(
                            height: 56,
                            child: Center(
                              child: Text('Accepter la commande',
                                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white)),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _dinerHeader(Participant p, int index) {
    return Row(
      children: [
        Container(
          width: 26,
          height: 26,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: p.isGuest ? const Color(0xFF2A3038) : _avatarColors[index % _avatarColors.length],
          ),
          child: p.isGuest
              ? const Icon(Icons.person_outline, size: 14, color: AppColors.textMuted)
              : Text(p.name.characters.first.toUpperCase(),
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white)),
        ),
        const SizedBox(width: 9),
        Text(p.name, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
        const SizedBox(width: 9),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: p.isGuest ? AppColors.tint(AppColors.textMuted, 0.14) : AppColors.tint(AppColors.success, 0.15),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            p.isGuest ? 'Sans compte' : 'Compte · ${_fmtPts(p.points ?? 0)} pts',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: p.isGuest ? AppColors.textMuted : AppColors.success,
            ),
          ),
        ),
      ],
    );
  }

  static String _fmtPts(int v) {
    final s = v.toString();
    return s.length > 3 ? '${s.substring(0, s.length - 3)} ${s.substring(s.length - 3)}' : s;
  }

  Widget _itemCard(OrderItem item, {bool dashed = false}) {
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: dashed ? Border.all(color: AppColors.surfaceHi) : null,
      ),
      child: Row(
        children: [
          AppImage(item.image, width: 54, height: 54, radius: 13),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.name, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                if (item.note != null)
                  Text(item.note!, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: AppColors.textMuted)),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('×${item.qty}', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
              const SizedBox(height: 2),
              Text('\$${item.total.toStringAsFixed(2)}',
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.brand)),
            ],
          ),
        ],
      ),
    );
  }
}
