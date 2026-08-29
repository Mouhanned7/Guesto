// Restaurants the server is linked to, team invitations, and table state.

class Restaurant {
  final String id;
  final String name;
  final String cuisine;
  final String city;
  final String cover; // image url
  final int accentColor; // ARGB int for the restaurant chip
  const Restaurant({
    required this.id,
    required this.name,
    required this.cuisine,
    required this.city,
    required this.cover,
    required this.accentColor,
  });
}

enum InvitationStatus { pending, accepted, declined }

/// A team invitation an owner sent to this server (by SRV code).
class Invitation {
  final String id;
  final String restaurantName;
  final String city;
  final String cover;
  final int accentColor;
  final String invitedBy; // owner name
  final String timeAgo;
  final int tableCount;
  final InvitationStatus status;
  const Invitation({
    required this.id,
    required this.restaurantName,
    required this.city,
    required this.cover,
    required this.accentColor,
    required this.invitedBy,
    required this.timeAgo,
    required this.tableCount,
    this.status = InvitationStatus.pending,
  });
}

/// `toRelease` : tout est réglé, mais la table n'a PAS encore été rendue.
/// Les clients sont encore assis — c'est le serveur (ou la caisse) qui décide
/// quand la table redevient disponible.
enum TableStatus { free, seated, ordering, awaitingPayment, toRelease }

extension TableStatusX on TableStatus {
  String get label => switch (this) {
    TableStatus.free => 'Libre',
    TableStatus.seated => 'Occupée',
    TableStatus.ordering => 'Commande',
    TableStatus.awaitingPayment => 'À encaisser',
    TableStatus.toRelease => 'À libérer',
  };
}

class TableModel {
  final String id;
  final String label; // "T4"
  final int guests;
  final TableStatus status;
  final String? activeOrderId;

  /// Reste-t-il des commandes non réglées sur cette table ?
  ///
  /// Tant que c'est vrai, la table ne peut pas être rendue : l'addition n'est
  /// pas soldée.
  final bool hasUnpaid;

  /// Nombre d'articles des commandes EN COURS de la table (payées et annulées
  /// exclues) — la moitié haute de la vignette du plan de salle.
  final int itemsCount;

  const TableModel({
    required this.id,
    required this.label,
    required this.guests,
    required this.status,
    this.activeOrderId,
    this.hasUnpaid = false,
    this.itemsCount = 0,
  });

  bool get canRelease => status != TableStatus.free && !hasUnpaid;
}
