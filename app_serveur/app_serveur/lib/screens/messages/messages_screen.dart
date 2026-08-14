import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;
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

  /// Temps réel : un message envoyé par un client pendant que le serveur a
  /// l'écran ouvert doit apparaître seul. Sans cette écoute, la liste restait
  /// celle du chargement initial jusqu'au prochain tirer-pour-rafraîchir.
  StreamSubscription<List<Map<String, dynamic>>>? _feed;

  @override
  void initState() {
    super.initState();
    var first = true;
    _feed = _repo.chatFeed().listen((_) {
      // La première émission est l'état courant, déjà affiché.
      if (first) {
        first = false;
        return;
      }
      if (mounted) _reload();
    });
  }

  @override
  void dispose() {
    _feed?.cancel();
    super.dispose();
  }

  Future<void> _reload() async {
    _repo.clearCache();
    final next = _repo.chatThreads();
    setState(() {
      _future = next;
    });
    await next;
  }

  /// « Nouveau message » : le serveur choisit une table, on ouvre (ou on
  /// reprend) le fil avec son client.
  ///
  /// Une table sans client identifié — personne n'a commandé depuis son
  /// téléphone — n'a pas d'interlocuteur : la fonction SQL le dit, et on relaie
  /// le message tel quel plutôt que d'ouvrir un fil vide.
  Future<void> _newConversation() async {
    final tables = await _repo.tables();
    if (!mounted) return;

    if (tables.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Aucune table ne vous est assignée.")),
      );
      return;
    }

    final picked = await showModalBottomSheet<TableModel>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 18, 24, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 5,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceHi,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                'Écrire à une table',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Seules les tables où un client a commandé depuis son téléphone peuvent recevoir un message.',
                style: TextStyle(
                  fontSize: 12.5,
                  height: 1.45,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 14),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: tables.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (_, i) {
                    final t = tables[i];
                    final free = t.status == TableStatus.free;
                    return Material(
                      color: AppColors.bg,
                      borderRadius: BorderRadius.circular(14),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () => Navigator.of(ctx).pop(t),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.table_restaurant_outlined,
                                size: 18,
                                color: free
                                    ? AppColors.textMuted
                                    : AppColors.brand,
                              ),
                              const SizedBox(width: 11),
                              Expanded(
                                child: Text(
                                  t.label,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ),
                              Text(
                                free ? 'Libre' : '${t.guests} couv.',
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (picked == null || !mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    try {
      final threadId = await _repo.openThreadForTable(picked.id);
      if (!mounted) return;
      await navigator.push(
        MaterialPageRoute(
          builder: (_) => ChatScreen(
            thread: ChatThread(
              id: threadId,
              name: picked.label,
              tableLabel: picked.label,
              lastMessage: '',
              timeAgo: '',
              unread: 0,
              messages: const [],
            ),
          ),
        ),
      );
      await _reload();
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(_humanize(e)),
          backgroundColor: AppColors.danger,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  /// Les exceptions PostgREST arrivent enrobées ; on n'affiche que le message
  /// métier levé par `server_open_thread`.
  String _humanize(Object e) {
    final raw = e is PostgrestException ? e.message : e.toString();
    final marker = raw.indexOf('Aucun client identifié');
    if (marker >= 0) return 'Aucun client identifié sur cette table.';
    return 'Conversation impossible : $raw';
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
            final shown = _filter == 1
                ? all.where((t) => t.unread > 0).toList()
                : all;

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
                            const Text(
                              'Messages',
                              style: TextStyle(
                                fontSize: 23,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${all.length} conversation${all.length > 1 ? 's' : ''} active${all.length > 1 ? 's' : ''}',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      // Le serveur prend l'initiative : prévenir d'un retard,
                      // d'une rupture, annoncer son arrivée.
                      SquareIconBox(
                        Icons.edit_outlined,
                        size: 44,
                        radius: 14,
                        iconColor: AppColors.brand,
                        onTap: _newConversation,
                      ),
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
                      ? const Center(
                          child: CircularProgressIndicator(
                            color: AppColors.brand,
                          ),
                        )
                      // Le rafraîchissement enveloppe AUSSI l'état vide : c'est
                      // le moment où l'on doute le plus des données affichées.
                      : RefreshIndicator(
                          color: AppColors.brand,
                          backgroundColor: AppColors.surface,
                          onRefresh: _reload,
                          child: shown.isEmpty
                              ? ListView(
                                  physics:
                                      const AlwaysScrollableScrollPhysics(),
                                  children: const [
                                    SizedBox(height: 40),
                                    EmptyState(
                                      icon: Icons.chat_bubble_outline,
                                      title: 'Aucune conversation',
                                      subtitle:
                                          "Les messages de vos tables apparaîtront ici. Vous pouvez aussi écrire le premier, avec le crayon en haut à droite.",
                                    ),
                                  ],
                                )
                              : ListView(
                                  physics:
                                      const AlwaysScrollableScrollPhysics(),
                                  padding: const EdgeInsets.fromLTRB(
                                    16,
                                    18,
                                    16,
                                    24,
                                  ),
                                  children: [
                                    for (final t in shown)
                                      _conversationRow(context, t),
                                  ],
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
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: active ? Colors.white : const Color(0xFF7A7A7A),
          ),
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
            await Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => ChatScreen(thread: t)),
            );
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
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: unread ? AppColors.brand : AppColors.textMuted,
                          borderRadius: BorderRadius.circular(7),
                          border: Border.all(
                            color: unread ? Colors.white : AppColors.bg,
                            width: 2,
                          ),
                        ),
                        child: Text(
                          t.tableLabel,
                          style: const TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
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
                          Text(
                            t.name,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: unread
                                  ? FontWeight.w700
                                  : FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          Text(
                            t.timeAgo,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              color: unread
                                  ? AppColors.brand
                                  : AppColors.textMuted,
                            ),
                          ),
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
                                fontWeight: unread
                                    ? FontWeight.w500
                                    : FontWeight.w400,
                                color: unread
                                    ? AppColors.textSecondary
                                    : AppColors.textMuted,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          if (unread)
                            Container(
                              constraints: const BoxConstraints(minWidth: 20),
                              height: 20,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                              ),
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: AppColors.brand,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                '${t.unread}',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                  height: 1,
                                ),
                              ),
                            )
                          else
                            const Icon(
                              Icons.done_all,
                              size: 16,
                              color: AppColors.success,
                            ),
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
