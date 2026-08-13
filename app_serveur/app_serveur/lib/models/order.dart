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
    OrderStatus.served => 'Servie',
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
    OrderStatus.preparing => 'Marquer comme servie',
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
    required this.seatCount,
    required this.status,
    required this.paymentStatus,
    required this.items,
    required this.participants,
    required this.placedAt,
    this.hot = false,
  });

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
