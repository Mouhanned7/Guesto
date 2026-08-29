// Loyalty points ledger, chat threads, and notifications for the server.

enum PointsTxType { earned, tip, transfer, conversion }

class PointsEntry {
  final String label;
  final String sublabel; // restaurant / table / client
  final int points; // signed (+earned / -converted)
  final String timeAgo;
  final PointsTxType type;
  const PointsEntry({
    required this.label,
    required this.sublabel,
    required this.points,
    required this.timeAgo,
    required this.type,
  });
}

class ChatMessage {
  final String text;
  final bool fromMe;
  final String time;
  const ChatMessage({
    required this.text,
    required this.fromMe,
    required this.time,
  });
}

class ChatThread {
  final String id;
  final String name; // client or table
  final String? avatar;
  final String tableLabel;
  final String lastMessage;
  final String timeAgo;
  final int unread;
  final List<ChatMessage> messages;
  const ChatThread({
    required this.id,
    required this.name,
    this.avatar,
    required this.tableLabel,
    required this.lastMessage,
    required this.timeAgo,
    required this.unread,
    required this.messages,
  });
}

enum NotifKind { order, invitation, tip, rating, system }

class AppNotification {
  final String title;
  final String body;
  final String timeAgo;
  final NotifKind kind;
  final bool unread;

  /// Commande concernée (colonne `meta->>order_id`), quand la notification en
  /// vise une : permet d'ouvrir directement le détail pour confirmer vite.
  final String? orderId;

  /// Fil de discussion concerné (`meta->>thread_id`) : un message notifié
  /// ouvre la conversation, pas l'écran d'accueil.
  final String? threadId;

  /// Réponse de l'équipe Guesto sur le fil SUPPORT (`meta->>audience` =
  /// 'server') : la carte ouvre l'écran « Contacter Guesto ».
  final bool isSupport;

  const AppNotification({
    required this.title,
    required this.body,
    required this.timeAgo,
    required this.kind,
    this.unread = false,
    this.orderId,
    this.threadId,
    this.isSupport = false,
  });

  /// Une action « Voir la commande » a-t-elle un sens ici ?
  bool get hasOrder => orderId != null && orderId!.isNotEmpty;

  /// Le fil de discussion visé est-il connu ?
  bool get hasThread => threadId != null && threadId!.isNotEmpty;

  /// La notification mène-t-elle quelque part (carte cliquable) ?
  bool get isActionable =>
      hasOrder || hasThread || isSupport || kind == NotifKind.invitation;
}
