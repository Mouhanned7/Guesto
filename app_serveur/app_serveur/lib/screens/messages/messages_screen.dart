import 'package:flutter/material.dart';
import 'package:app_serveur/data/server_repository.dart';
import 'package:app_serveur/models/models.dart';
import 'package:app_serveur/theme/app_colors.dart';
import 'package:app_serveur/widgets/widgets.dart';
import 'chat_screen.dart';

/// Onglet « Messages » — boîte de réception réelle (fils client↔serveur Supabase).
class MessagesScreen extends StatefulWidget {
  const MessagesScreen({super.key});

  @override
  State<MessagesScreen> createState() => _MessagesScreenState();
}

class _MessagesScreenState extends State<MessagesScreen> {
  final _repo = ServerRepo.instance;
  late Future<List<ChatThread>> _future = _repo.chatThreads();
  int _filter = 0; // 0=toutes, 1=non lues, 2=tables

  Future<void> _reload() async {
    setState(() => _future = _repo.chatThreads());
    await _future;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: FutureBuilder<List<ChatThread>>(
          future: _future,
          builder: (context, snap) {
            final all = snap.data ?? const <ChatThread>[];
            final unreadCount = all.where((t) => t.unread > 0).length;
            final shown = _filter == 1 ? all.where((t) => t.unread > 0).toList() : all;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 18, 24, 0),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Messages', style: TextStyle(fontSize: 23, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                            const SizedBox(height: 2),
                            Text('${all.length} conversation${all.length > 1 ? 's' : ''} active${all.length > 1 ? 's' : ''}',
                                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: AppColors.textMuted)),
                          ],
                        ),
                      ),
                      SquareIconBox(Icons.edit_outlined, size: 44, radius: 14, iconColor: AppColors.textMuted),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
                  child: Row(
                    children: [
                      _chip('Toutes', 0),
                      const SizedBox(width: 10),
                      _chip('Non lues · $unreadCount', 1),
                      const SizedBox(width: 10),
                      _chip('Tables', 2),
                    ],
                  ),
                ),
                Expanded(
                  child: snap.connectionState == ConnectionState.waiting
                      ? const Center(child: CircularProgressIndicator(color: AppColors.brand))
                      : shown.isEmpty
                          ? const EmptyState(
                              icon: Icons.chat_bubble_outline,
                              title: 'Aucune conversation',
                              subtitle: 'Les messages de vos tables apparaîtront ici.',
                            )
                          : RefreshIndicator(
                              color: AppColors.brand,
                              onRefresh: _reload,
                              child: ListView(
                                padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
                                children: [for (final t in shown) _conversationRow(context, t)],
                              ),
                            ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _chip(String label, int value) {
    final active = _filter == value;
    return GestureDetector(
      onTap: () => setState(() => _filter = value),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: active ? AppColors.brand : AppColors.surface,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Text(
          label,
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: active ? Colors.white : const Color(0xFF7A7A7A)),
        ),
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
          onTap: () async {
            await Navigator.push(context, MaterialPageRoute(builder: (_) => ChatScreen(thread: t)));
            _reload();
          },
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Avatar(url: t.avatar, name: t.name, size: 50),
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
