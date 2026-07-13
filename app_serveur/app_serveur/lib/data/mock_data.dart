import 'package:app_serveur/models/models.dart';
import 'app_images.dart';

/// Single source of static demo data for the serveur app (no backend yet).
class MockData {
  MockData._();

  // ---- Logged-in server -----------------------------------------------------
  static const server = ServerProfile(
    name: 'Sofiane Rahmani',
    srvCode: 'SRV-4827',
    avatar: '', // set below via avatar getter (network)
    email: 'sofiane.rahmani@guesto.tn',
    phone: '+216 24 118 407',
    rating: 4.9,
    reviewCount: 128,
    ordersServed: 1240,
    yearsExperience: 3,
    verification: VerificationStatus.verified,
    bio: "Serveur passionné, spécialisé en service de salle et cuisine du monde. "
        "Rapide, souriant et attentif aux détails.",
  );

  static String get serverAvatar => Img.man1;

  // ---- Today's dashboard KPIs ----------------------------------------------
  static const int ordersToday = 23;
  static const double salesToday = 486.50;
  static const double tipsToday = 38.20;
  static const int tablesActive = 5;

  // ---- Restaurants the server is linked to ---------------------------------
  static final linkedRestaurants = <Restaurant>[
    Restaurant(id: 'r1', name: 'Le Canari', cuisine: 'Indien', city: 'Tunis · La Marsa', cover: Img.coverCanari, accentColor: 0xFFF4682E),
    Restaurant(id: 'r2', name: 'Bistrot Nour', cuisine: 'Méditerranéen', city: 'Tunis · Lac 2', cover: Img.coverBistrot, accentColor: 0xFF4285F4),
  ];

  // ---- Pending team invitations --------------------------------------------
  static final invitations = <Invitation>[
    Invitation(id: 'i1', restaurantName: 'La Terrasse Dorée', city: 'Gammarth', cover: Img.coverTerrasse, accentColor: 0xFF1F9D5B, invitedBy: 'Karim Ben Salah', timeAgo: 'il y a 2 h', tableCount: 12),
    Invitation(id: 'i2', restaurantName: 'Saveurs du Sud', city: 'Sousse · Corniche', cover: Img.coverSaveur, accentColor: 0xFF8A4FBE, invitedBy: 'Leïla Trabelsi', timeAgo: 'hier', tableCount: 8),
  ];

  // ---- Tables (assigned to this server) ------------------------------------
  static final tables = <TableModel>[
    TableModel(id: 't1', label: 'T1', seats: 2, guests: 2, status: TableStatus.awaitingPayment, activeOrderId: 'o5'),
    TableModel(id: 't2', label: 'T2', seats: 4, guests: 3, status: TableStatus.ordering, activeOrderId: 'o2'),
    TableModel(id: 't3', label: 'T3', seats: 2, guests: 0, status: TableStatus.free),
    TableModel(id: 't4', label: 'T4', seats: 4, guests: 3, status: TableStatus.ordering, activeOrderId: 'o1'),
    TableModel(id: 't5', label: 'T5', seats: 6, guests: 5, status: TableStatus.seated),
    TableModel(id: 't6', label: 'T6', seats: 2, guests: 0, status: TableStatus.free),
    TableModel(id: 't7', label: 'T7', seats: 4, guests: 4, status: TableStatus.ordering, activeOrderId: 'o3'),
    TableModel(id: 't9', label: 'T9', seats: 2, guests: 2, status: TableStatus.ordering, activeOrderId: 'o6'),
  ];

  // ---- Orders across the 6-status lifecycle --------------------------------
  static final orders = <Order>[
    // Commande maquette « incoming order » : Table 4 · 3 convives · #2208.
    Order(
      id: 'o1', number: 2208, tableLabel: 'T4', seatCount: 3,
      status: OrderStatus.pendingConfirmation, paymentStatus: PaymentStatus.unpaid,
      placedAt: _ago(2), hot: true,
      participants: const [
        Participant(name: 'Omar', points: 1240),
        Participant(name: 'Leïla', points: 560),
        Participant(name: 'Invité', isGuest: true),
      ],
      items: [
        OrderItem(name: 'Hyderabadi Biryani', qty: 2, price: 12.00, image: Img.biryani, dinerName: 'Omar', note: '+ Extra Raita · Spicy'),
        OrderItem(name: 'Shrimp Noodles', qty: 1, price: 7.50, image: Img.noodles, dinerName: 'Leïla', note: '+ Boiled Egg'),
        OrderItem(name: 'Crispy Papad', qty: 3, price: 1.00, image: Img.papad, dinerName: 'Invité', note: 'Side · pas de points cumulés'),
      ],
    ),
    Order(
      id: 'o6', number: 143, tableLabel: 'T9', seatCount: 2,
      status: OrderStatus.pendingConfirmation, paymentStatus: PaymentStatus.unpaid,
      placedAt: _ago(1), hot: true,
      participants: const [
        Participant(name: 'Yassine', avatar: null),
        Participant(name: 'Nadia', avatar: null),
      ],
      items: [
        OrderItem(name: 'Pizza Margherita', qty: 1, price: 15.00, image: Img.pizza, dinerName: 'Yassine'),
        OrderItem(name: 'Salade César', qty: 1, price: 9.50, image: Img.salad, dinerName: 'Nadia'),
      ],
    ),
    Order(
      id: 'o2', number: 141, tableLabel: 'T2', seatCount: 3,
      status: OrderStatus.confirmed, paymentStatus: PaymentStatus.unpaid,
      placedAt: _ago(9),
      participants: const [
        Participant(name: 'Mehdi', avatar: null),
        Participant(name: 'Ines', avatar: null),
        Participant(name: 'Invité', isGuest: true),
      ],
      items: [
        OrderItem(name: 'Chicken Tikka', qty: 2, price: 13.00, image: Img.tikka, dinerName: 'Mehdi'),
        OrderItem(name: 'Shrimp Noodles', qty: 1, price: 16.00, image: Img.noodles, dinerName: 'Ines'),
        OrderItem(name: 'Veg Samosa', qty: 1, price: 3.00, image: Img.samosa, dinerName: 'Invité'),
      ],
    ),
    Order(
      id: 'o3', number: 140, tableLabel: 'T7', seatCount: 4,
      status: OrderStatus.preparing, paymentStatus: PaymentStatus.unpaid,
      placedAt: _ago(18),
      participants: const [
        Participant(name: 'Rania', avatar: null),
        Participant(name: 'Omar', avatar: null),
      ],
      items: [
        OrderItem(name: 'Butter Chicken', qty: 2, price: 14.00, image: Img.butterChicken, dinerName: 'Rania'),
        OrderItem(name: 'Cheeseburger', qty: 2, price: 11.50, image: Img.burger, dinerName: 'Omar'),
      ],
    ),
    Order(
      id: 'o4', number: 139, tableLabel: 'T1', seatCount: 2,
      status: OrderStatus.served, paymentStatus: PaymentStatus.unpaid,
      placedAt: _ago(34),
      participants: const [
        Participant(name: 'Selim', avatar: null),
      ],
      items: [
        OrderItem(name: 'Hyderabadi Biryani', qty: 1, price: 12.00, image: Img.biryani, dinerName: 'Selim'),
        OrderItem(name: 'Gulab Jamun', qty: 1, price: 5.00, image: Img.dessert, dinerName: 'Selim'),
      ],
    ),
    Order(
      id: 'o5', number: 138, tableLabel: 'T3', seatCount: 2,
      status: OrderStatus.paid, paymentStatus: PaymentStatus.paid,
      placedAt: _ago(52),
      participants: const [
        Participant(name: 'Amine', avatar: null),
        Participant(name: 'Farah', avatar: null),
      ],
      items: [
        OrderItem(name: 'Pizza Margherita', qty: 1, price: 15.00, image: Img.pizza, dinerName: 'Amine'),
        OrderItem(name: 'Mango Lassi', qty: 2, price: 4.50, image: Img.lassi, dinerName: 'Farah'),
      ],
    ),
  ];

  static List<Order> get incomingOrders =>
      orders.where((o) => o.status == OrderStatus.pendingConfirmation).toList();
  static List<Order> get activeOrders => orders
      .where((o) => o.status == OrderStatus.confirmed || o.status == OrderStatus.preparing || o.status == OrderStatus.served)
      .toList();
  static List<Order> get closedOrders =>
      orders.where((o) => o.status == OrderStatus.paid || o.status == OrderStatus.cancelled).toList();

  static Order orderById(String id) => orders.firstWhere((o) => o.id == id);

  // ---- Server menu (items a server can add on behalf of a table) -----------
  static final menu = <OrderItem>[
    OrderItem(name: 'Hyderabadi Biryani', qty: 1, price: 12.00, image: Img.biryani, dinerName: ''),
    OrderItem(name: 'Butter Chicken', qty: 1, price: 14.00, image: Img.butterChicken, dinerName: ''),
    OrderItem(name: 'Pizza Margherita', qty: 1, price: 15.00, image: Img.pizza, dinerName: ''),
    OrderItem(name: 'Shrimp Noodles', qty: 1, price: 16.00, image: Img.noodles, dinerName: ''),
    OrderItem(name: 'Chicken Tikka', qty: 1, price: 13.00, image: Img.tikka, dinerName: ''),
    OrderItem(name: 'Salade César', qty: 1, price: 9.50, image: Img.salad, dinerName: ''),
    OrderItem(name: 'Veg Samosa', qty: 1, price: 3.00, image: Img.samosa, dinerName: ''),
    OrderItem(name: 'Mango Lassi', qty: 1, price: 4.50, image: Img.lassi, dinerName: ''),
    OrderItem(name: 'Gulab Jamun', qty: 1, price: 5.00, image: Img.dessert, dinerName: ''),
  ];

  // ---- Reviews (public CV) --------------------------------------------------
  static final reviews = <Review>[
    Review(author: 'Sophia C.', avatar: Img.woman1, rating: 5, comment: 'Sofiane est très attentionné, service impeccable !', restaurant: 'Le Canari', timeAgo: 'il y a 3 j'),
    Review(author: 'Karim B.', avatar: Img.man2, rating: 5, comment: 'Rapide et souriant, il connaît parfaitement le menu.', restaurant: 'Le Canari', timeAgo: 'il y a 1 sem'),
    Review(author: 'Leïla T.', avatar: Img.woman2, rating: 4, comment: 'Très bon service, recommandations au top.', restaurant: 'Bistrot Nour', timeAgo: 'il y a 2 sem'),
    Review(author: 'Omar D.', avatar: Img.man3, rating: 5, comment: 'Un vrai professionnel, table servie en un clin d’œil.', restaurant: 'Le Canari', timeAgo: 'il y a 3 sem'),
  ];

  // ---- Career (establishments on the CV) -----------------------------------
  static const career = <CareerEntry>[
    CareerEntry(restaurant: 'Le Canari', city: 'Tunis · La Marsa', period: '2023 — présent', rating: 4.9, orders: 840, logoColor: 0xFFF4682E),
    CareerEntry(restaurant: 'Bistrot Nour', city: 'Tunis · Lac 2', period: '2022 — 2023', rating: 4.8, orders: 310, logoColor: 0xFF4285F4),
    CareerEntry(restaurant: 'Café Étoile', city: 'Sousse', period: '2021 — 2022', rating: 4.7, orders: 90, logoColor: 0xFF8A4FBE),
  ];

  // ---- Points ---------------------------------------------------------------
  static const int pointsBalance = 4820; // 1 point = 0,01 TND → 48,20 TND
  static const double tipsBalance = 126.40;
  static final pointsEntries = <PointsEntry>[
    PointsEntry(label: 'Commission de service', sublabel: 'Le Canari · T4', points: 60, timeAgo: 'il y a 12 min', type: PointsTxType.earned),
    PointsEntry(label: 'Pourboire reçu', sublabel: 'Sophia C. · T4', points: 200, timeAgo: 'il y a 1 h', type: PointsTxType.tip),
    PointsEntry(label: 'Commission de service', sublabel: 'Le Canari · T2', points: 45, timeAgo: 'il y a 2 h', type: PointsTxType.earned),
    PointsEntry(label: 'Points envoyés à un client', sublabel: 'Karim B.', points: -150, timeAgo: 'hier', type: PointsTxType.transfer),
    PointsEntry(label: 'Conversion en TND', sublabel: 'Virement Flouci', points: -500, timeAgo: 'il y a 3 j', type: PointsTxType.conversion),
  ];

  // ---- Chat threads (maquette « boîte de réception ») -----------------------
  static final threads = <ChatThread>[
    ChatThread(
      id: 'c1', name: 'Omar', avatar: Img.avatarOmar, tableLabel: 'T4', lastMessage: "Merci ! Et l'addition quand vous pouvez.", timeAgo: '10:34', unread: 2,
      messages: const [
        ChatMessage(text: "Bonjour, pouvez-vous ajouter du pain s'il vous plaît ?", fromMe: false, time: '10:32'),
        ChatMessage(text: "Bien sûr ! Je vous l'apporte tout de suite 🍞", fromMe: true, time: '10:33 · Lu'),
        ChatMessage(text: "Merci beaucoup ! Et l'addition quand vous pouvez.", fromMe: false, time: '10:34'),
        ChatMessage(text: 'Je prépare ça. Bon appétit 😊', fromMe: true, time: '10:34 · Envoyé'),
      ],
    ),
    ChatThread(
      id: 'c2', name: 'Leïla', avatar: Img.avatarLeila, tableLabel: 'T2', lastMessage: 'Est-ce que le biryani est épicé ?', timeAgo: '10:21', unread: 1,
      messages: const [
        ChatMessage(text: 'Est-ce que le biryani est épicé ?', fromMe: false, time: '10:21'),
      ],
    ),
    ChatThread(
      id: 'c3', name: 'Yanis', avatar: Img.avatarYanis, tableLabel: 'T7', lastMessage: 'Parfait, merci beaucoup 👍', timeAgo: '09:58', unread: 0,
      messages: const [
        ChatMessage(text: 'Parfait, merci beaucoup 👍', fromMe: false, time: '09:58'),
      ],
    ),
    ChatThread(
      id: 'c4', name: 'Sara', avatar: Img.avatarSara, tableLabel: 'T1', lastMessage: 'Vous : Avec plaisir, à bientôt !', timeAgo: 'Hier', unread: 0,
      messages: const [
        ChatMessage(text: 'Merci pour tout !', fromMe: false, time: 'Hier'),
        ChatMessage(text: 'Avec plaisir, à bientôt !', fromMe: true, time: 'Hier'),
      ],
    ),
  ];

  // ---- Notifications --------------------------------------------------------
  static final notifications = <AppNotification>[
    AppNotification(title: 'Nouvelle commande', body: 'Table 4 · 4 articles en attente de confirmation', timeAgo: '2 min', kind: NotifKind.order, unread: true),
    AppNotification(title: 'Nouvelle commande', body: 'Table 9 · 2 articles en attente de confirmation', timeAgo: '1 min', kind: NotifKind.order, unread: true),
    AppNotification(title: 'Invitation d’équipe', body: 'La Terrasse Dorée vous a invité à rejoindre l’équipe', timeAgo: '2 h', kind: NotifKind.invitation, unread: true),
    AppNotification(title: 'Pourboire reçu', body: 'Sophia C. vous a envoyé 2,00 TND de pourboire', timeAgo: '1 h', kind: NotifKind.tip),
    AppNotification(title: 'Nouvel avis 5★', body: 'Karim B. : « Rapide et souriant… »', timeAgo: 'hier', kind: NotifKind.rating),
  ];

  static int get unreadNotifications => notifications.where((n) => n.unread).length;

  static DateTime _ago(int minutes) =>
      DateTime.now().subtract(Duration(minutes: minutes));
}
