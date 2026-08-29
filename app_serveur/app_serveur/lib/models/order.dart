import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

/// The 6-status order lifecycle (+cancelled). Never short-circuited:
/// nothing reaches the kitchen before the server confirms in the room.
enum OrderStatus {
  selection,
  pendingConfirmation,
  confirmed,
  preparing,
  served,
  paid,
  cancelled,
}

extension OrderStatusX on OrderStatus {
  String get label => switch (this) {
    OrderStatus.selection => 'Sélection',
    OrderStatus.pendingConfirmation => 'À confirmer',
    OrderStatus.confirmed => 'Confirmée',
    OrderStatus.preparing => 'En préparation',
    OrderStatus.served => 'Prête',
    OrderStatus.paid => 'Payée',
    OrderStatus.cancelled => 'Annulée',
  };

  Color get color => switch (this) {
    OrderStatus.selection => AppColors.textMuted,
    OrderStatus.pendingConfirmation => AppColors.amber,
    OrderStatus.confirmed => AppColors.info,
    OrderStatus.preparing => AppColors.violet,
    OrderStatus.served => AppColors.success,
    OrderStatus.paid => AppColors.teal,
    OrderStatus.cancelled => AppColors.danger,
  };

  IconData get icon => switch (this) {
    OrderStatus.selection => Icons.touch_app_outlined,
    OrderStatus.pendingConfirmation => Icons.notifications_active_outlined,
    OrderStatus.confirmed => Icons.check_circle_outline,
    OrderStatus.preparing => Icons.local_fire_department_outlined,
    OrderStatus.served => Icons.room_service_outlined,
    OrderStatus.paid => Icons.payments_outlined,
    OrderStatus.cancelled => Icons.cancel_outlined,
  };

  /// The next action a server can take, or null if terminal.
  OrderStatus? get next => switch (this) {
    OrderStatus.pendingConfirmation => OrderStatus.confirmed,
    OrderStatus.confirmed => OrderStatus.preparing,
    OrderStatus.preparing => OrderStatus.served,
    OrderStatus.served => OrderStatus.paid,
    _ => null,
  };

  String get actionLabel => switch (this) {
    OrderStatus.pendingConfirmation => 'Confirmer la commande',
    OrderStatus.confirmed => 'Envoyer en cuisine',
    OrderStatus.preparing => 'Marquer comme prête',
    OrderStatus.served => 'Confirmer le paiement',
    _ => '',
  };
}

enum PaymentStatus { unpaid, partial, paid }

extension PaymentStatusX on PaymentStatus {
  String get label => switch (this) {
    PaymentStatus.unpaid => 'Non payée',
    PaymentStatus.partial => 'Partielle',
    PaymentStatus.paid => 'Payée',
  };
  Color get color => switch (this) {
    PaymentStatus.unpaid => AppColors.danger,
    PaymentStatus.partial => AppColors.amber,
    PaymentStatus.paid => AppColors.success,
  };
}

/// A single line in an order, attributed to a diner (participant).
class OrderItem {
  /// Id de la LIGNE `order_items` en base. Vide pour une ligne construite
  /// localement (affichage optimiste) pas encore relue depuis le serveur.
  ///
  /// C'est lui qui permet de modifier ou retirer UNE ligne précise du panier :
  /// deux lignes du même produit avec des notes différentes (« Fraise » /
  /// « Chocolat ») ne doivent jamais être confondues.
  final String id;

  /// Produit du menu à l'origine de la ligne.
  ///
  /// Nécessaire pour relier une ligne de commande à la fiche produit affichée
  /// dans le menu du serveur : le nom seul ne suffit pas (deux produits
  /// peuvent porter le même libellé dans deux catégories).
  final String productId;

  final String name;
  final int qty;
  final double price;
  final String image;
  final String? note;
  final String dinerName;

  /// État d'un ajout fait par le client APRÈS la confirmation
  /// (patch supabase/ajouts-a-valider.sql) :
  ///   accepted = article normal · pending = attend la décision du serveur ·
  ///   rejected = refusé (le client a reçu la cause par notification).
  final String itemStatus;

  const OrderItem({
    this.id = '',
    this.productId = '',
    required this.name,
    required this.qty,
    required this.price,
    required this.image,
    required this.dinerName,
    this.note,
    this.itemStatus = 'accepted',
  });

  bool get isPending => itemStatus == 'pending';
  bool get isRejected => itemStatus == 'rejected';

  double get total => price * qty;

  /// Même ligne avec une autre quantité — pour l'affichage optimiste du
  /// panier (l'écriture réseau suit, l'écran répond tout de suite).
  OrderItem copyWithQty(int qty) => OrderItem(
    id: id,
    productId: productId,
    name: name,
    qty: qty,
    price: price,
    image: image,
    dinerName: dinerName,
    note: note,
    itemStatus: itemStatus,
  );
}

/// A diner at the table. `isGuest` = ordered without an account (anonymous).
class Participant {
  final String name;
  final String? avatar;
  final bool isGuest;
  final int? points; // solde fidélité affiché sur la commande (compte lié)
  const Participant({
    required this.name,
    this.avatar,
    this.isGuest = false,
    this.points,
  });
}

class Order {
  final String id;
  final int number;
  final String tableLabel;

  /// Commentaire libre transmis par le client avec sa commande
  /// (« sans oignons », « allergie arachide »…). Vide si absent.
  final String note;
  final int seatCount;
  final OrderStatus status;
  final PaymentStatus paymentStatus;
  final List<OrderItem> items;
  final List<Participant> participants;
  final DateTime placedAt;
  final bool hot; // needs urgent attention (just arrived)

  const Order({
    required this.id,
    required this.number,
    required this.tableLabel,
    this.note = '',
    required this.seatCount,
    required this.status,
    required this.paymentStatus,
    required this.items,
    required this.participants,
    required this.placedAt,
    this.hot = false,
  });

  /// Même commande, avec une autre liste d'articles.
  ///
  /// Sert à refléter localement un ajout ou un retrait sans relire la commande
  /// depuis le réseau : à chaque appui sur + ou −, une relecture complète
  /// faisait clignoter l'écran de saisie.
  Order copyWithItems(List<OrderItem> items) => Order(
    id: id,
    number: number,
    tableLabel: tableLabel,
    note: note,
    seatCount: seatCount,
    status: status,
    paymentStatus: paymentStatus,
    items: items,
    participants: participants,
    placedAt: placedAt,
    hot: hot,
  );

  /// Les articles REFUSÉS ne comptent ni dans l'addition ni dans le compteur
  /// (le trigger SQL les exclut aussi de orders.total_amount).
  double get subtotal =>
      items.where((i) => !i.isRejected).fold(0, (s, i) => s + i.total);
  int get itemCount =>
      items.where((i) => !i.isRejected).fold(0, (s, i) => s + i.qty);

  /// Ajouts du client en attente de validation par le serveur.
  int get pendingCount =>
      items.where((i) => i.isPending).fold(0, (s, i) => s + i.qty);

  /// Items grouped by diner name, preserving participant order.
  Map<String, List<OrderItem>> get byDiner {
    final map = <String, List<OrderItem>>{};
    for (final p in participants) {
      map[p.name] = items.where((i) => i.dinerName == p.name).toList();
    }
    return map;
  }
}

/// Une table déjà servie et encaissée, agrégée sur ses commandes réglées.
///
/// Alimente « Historique des tables » (profil serveur) : l'écran d'une table du
/// plan de salle ne montre plus que le service en cours.
class TableHistoryEntry {
  final String tableId;
  final String label;

  /// Nombre de commandes réglées sur cette table.
  final int orders;

  /// Somme encaissée, articles refusés exclus.
  final double total;

  /// Date de la commande réglée la plus récente.
  final DateTime lastAt;

  const TableHistoryEntry({
    required this.tableId,
    required this.label,
    required this.orders,
    required this.total,
    required this.lastAt,
  });
}
