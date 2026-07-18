import 'package:flutter/material.dart';
import 'package:app_serveur/models/models.dart';
import 'package:app_serveur/data/mock_data.dart';
import 'package:app_serveur/theme/app_colors.dart';
import 'package:app_serveur/widgets/widgets.dart';
import 'chat_screen.dart';

/// Onglet "Messages" — boîte de réception (maquette « boîte de réception »).
class MessagesScreen extends StatelessWidget {
  const MessagesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final threads = MockData.threads;
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ---- header ---------------------------------------------------
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 18, 24, 0),
                child: Row(
                  children: [
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Messages', style: TextStyle(fontSize: 23, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                          SizedBox(height: 2),
                          Text('4 conversations actives', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: AppColors.textMuted)),
                        ],
                      ),
                    ),
                    SquareIconBox(Icons.edit_outlined, size: 44, radius: 14, iconColor: AppColors.textMuted),
                  ],
                ),
              ),
              // ---- filtres --------------------------------------------------
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
                child: Row(
                  children: [
                    _chip('Toutes', active: true),
                    const SizedBox(width: 10),
                    _chip('Non lues · 2'),
                    const SizedBox(width: 10),
                    _chip('Tables'),
                  ],
                ),
              ),
              // ---- conversations -------------------------------------------
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
                child: Column(
                  children: [for (final t in threads) _conversationRow(context, t)],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _chip(String label, {bool active = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: active ? AppColors.brand : AppColors.surface,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: active ? Colors.white : const Color(0xFF7A7A7A)),
      ),
    );
  }

  Widget _conversationRow(BuildContext context, ChatThread t) {
    final unread = t.unread > 0;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: unread ? AppColors.surface : Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ChatScreen(thread: t))),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                // avatar + badge table
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    AppImage(t.avatar ?? '', width: 50, height: 50, radius: 15),
                    Positioned(
                      bottom: -2,
                      right: -2,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                        decoration: BoxDecoration(
                          color: unread ? AppColors.brand : AppColors.textMuted,
                          borderRadius: BorderRadius.circular(7),
                          border: Border.all(color: unread ? Colors.white : AppColors.bg, width: 2),
                        ),
                        child: Text(t.tableLabel, style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: Colors.white)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(t.name, style: TextStyle(fontSize: 14, fontWeight: unread ? FontWeight.w700 : FontWeight.w600, color: AppColors.textPrimary)),
                          Text(t.timeAgo, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: unread ? AppColors.brand : AppColors.textMuted)),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              t.lastMessage,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: unread ? FontWeight.w500 : FontWeight.w400,
                                color: unread ? AppColors.textSecondary : AppColors.textMuted,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          if (unread)
                            Container(
                              constraints: const BoxConstraints(minWidth: 20),
                              height: 20,
                              padding: const EdgeInsets.symmetric(horizontal: 6),
                              alignment: Alignment.center,
                              decoration: BoxDecoration(color: AppColors.brand, borderRadius: BorderRadius.circular(10)),
                              child: Text('${t.unread}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Colors.white, height: 1)),
                            )
                          else
                            const Icon(Icons.done_all, size: 16, color: AppColors.success),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
