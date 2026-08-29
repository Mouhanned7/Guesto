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

  /// Libellé du statut, ajusté au parcours du restaurant.
  ///
  /// Dès qu'il ne reste que le paiement, la commande s'annonce « À encaisser » :
  /// afficher « En préparation » à côté d'un bouton « Confirmer le paiement »
  /// disait deux choses contraires. On la nomme par ce qu'il reste à faire.
  ///
  /// « Prête » n'aurait pas convenu : la cuisine cuisine toujours, l'annoncer
  /// ferait chercher une assiette qui n'existe pas encore.
  String labelFor(OrderWorkflow workflow) =>
      workflow.readyToCash(this) && this != OrderStatus.served
      ? 'À encaisser'
      : label;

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

  /// Consigne libre du CONVIVE pour ce plat (« sans oignons », une allergie),
  /// saisie par appui long dans son panier — colonne `client_note`, patch
  /// supabase/order-item-client-note.sql. Vide si le patch n'est pas joué.
  final String clientNote;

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
    this.clientNote = '',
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
    clientNote: clientNote,
    itemStatus: itemStatus,
  );

  /// Même ligne avec une autre note — le serveur vient d'y écrire une consigne
  /// (« sans oignons »), et l'écran doit l'afficher avant que l'écriture ne
  /// soit revenue du réseau.
  OrderItem copyWithNote(String? note) => OrderItem(
    id: id,
    productId: productId,
    name: name,
    qty: qty,
    price: price,
    image: image,
    dinerName: dinerName,
    note: note,
    clientNote: clientNote,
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

  /// Numéro laissé par le convive pour être rappelé — commandes passées depuis
  /// la table « En ligne », où personne n'est dans la salle. Vide s'il est sur
  /// place, ou tant que le patch commande-en-ligne-telephone.sql n'est pas joué
  /// (le select est `*`, la colonne est alors simplement absente).
  final String contactPhone;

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
    this.contactPhone = '',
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
    contactPhone: contactPhone,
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

/// Le cycle de vie, dans l'ordre. Il ne change JAMAIS en base : c'est lui qu'on
/// parcourt pour franchir une étape retirée sans jamais sauter de transition.
const kOrderStages = <OrderStatus>[
  OrderStatus.pendingConfirmation,
  OrderStatus.confirmed,
  OrderStatus.preparing,
  OrderStatus.served,
  OrderStatus.paid,
];

/// Parcours de commande d'un restaurant — quelles étapes il tient réellement.
///
/// Réglé depuis le back-office (Paramètres → Parcours de commande). Le
/// cycle en base ne change JAMAIS : c'est l'interface qui cesse de proposer
/// l'étape, et l'application qui la franchit pour rester dans une transition
/// légale (cf. supabase/parcours-commande.sql).
///
/// Les trois interrupteurs sont indépendants — huit parcours possibles. D'où
/// [nextManualStep] et [readyToCash] : la règle est écrite UNE fois ici, au
/// lieu d'être redémontrée par des conditions dans chaque écran.
class OrderWorkflow {
  const OrderWorkflow({
    required this.skipConfirmation,
    required this.skipPreparing,
    required this.skipReady,
  });

  /// L'envoi du client part directement en cuisine — personne ne confirme.
  final bool skipConfirmation;

  /// Pas d'étape « En préparation ».
  final bool skipPreparing;

  /// Pas d'étape « Prête » : après la préparation, on encaisse.
  final bool skipReady;

  /// Les six étapes — la valeur par défaut, et le repli quand le patch SQL
  /// n'a pas encore été joué.
  static const full = OrderWorkflow(
    skipConfirmation: false,
    skipPreparing: false,
    skipReady: false,
  );

  /// L'étape suivante que ce restaurant fait poser À LA MAIN, ou `null` s'il
  /// n'en reste aucune avant l'encaissement.
  OrderStatus? nextManualStep(OrderStatus status) {
    final prete = skipReady ? null : OrderStatus.served;
    return switch (status) {
      OrderStatus.confirmed => skipPreparing ? prete : OrderStatus.preparing,
      // Une commande DÉJÀ en préparation garde sa suite, même si l'étape vient
      // d'être retirée : elle ne doit pas se retrouver sans issue.
      OrderStatus.preparing => prete,
      _ => null,
    };
  }

  /// Reste-t-il seulement à encaisser ?
  bool readyToCash(OrderStatus status) =>
      (status == OrderStatus.confirmed ||
          status == OrderStatus.preparing ||
          status == OrderStatus.served) &&
      nextManualStep(status) == null;
}
