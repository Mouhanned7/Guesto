import 'package:flutter/material.dart';
import 'package:app_serveur/models/models.dart';
import 'package:app_serveur/data/mock_data.dart';
import 'package:app_serveur/theme/app_colors.dart';
import 'package:app_serveur/theme/app_theme.dart';
import 'package:app_serveur/widgets/widgets.dart';
import 'package:app_serveur/screens/messages/chat_screen.dart';

/// Inbox of client & reservation conversations. Tapping a thread opens the
/// chat. Static demo data only.
class MessagesScreen extends StatelessWidget {
  const MessagesScreen({super.key});

  Widget _threadTile(BuildContext context, ChatThread t) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: SurfaceCard(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => ChatScreen(thread: t)),
        ),
        child: Row(
          children: [
            Avatar(url: t.avatar, name: t.name, size: 48),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          t.name,
                          style: AppText.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      SoftBadge(
                        label: t.tableLabel,
                        color: AppColors.info,
                        fontSize: 10,
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    t.lastMessage,
                    style: AppText.small,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(t.timeAgo, style: AppText.tiny),
                if (t.unread > 0) ...[
                  const SizedBox(height: 8),
                  Container(
                    constraints:
                        const BoxConstraints(minWidth: 22, minHeight: 22),
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                      color: AppColors.brand,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      '${t.unread}',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final threads = MockData.threads;
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const ScreenHeader(
                title: 'Messages',
                subtitle: 'Clients & réservations',
              ),
              const SizedBox(height: 20),

              // ---- Cosmetic search field --------------------------------
              const SurfaceCard(
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                child: Row(
                  children: [
                    Icon(Icons.search, size: 20, color: AppColors.textMuted),
                    SizedBox(width: 10),
                    Text(
                      'Rechercher une conversation…',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // ---- Threads ----------------------------------------------
              if (threads.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(top: 60),
                  child: EmptyState(
                    icon: Icons.chat_bubble_outline,
                    title: 'Aucun message',
                  ),
                )
              else
                ...threads.map((t) => _threadTile(context, t)),
            ],
          ),
        ),
      ),
    );
  }
}
