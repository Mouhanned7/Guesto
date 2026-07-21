import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart' hide Session;

import 'package:app_serveur/data/session.dart';
import 'package:app_serveur/models/models.dart';

/// Accès aux données de l'App Serveur, branché sur Supabase (base partagée).
///
/// Alimente les modèles existants (Order, TableModel, ServerProfile, …) à
/// partir des tables réelles, sous RLS « serveur actif du restaurant ».
class ServerRepo {
  ServerRepo._();
  static final ServerRepo instance = ServerRepo._();

  SupabaseClient get _db => Session.client;

  // Restaurant courant (premier lien actif) — mis en cache.
  String? _restaurantId;
  // Tables assignées au serveur par le back-office (vide = toutes les tables).
  List<String> _assignedTables = const [];

  /// Résout et met en cache le restaurant actif du serveur + ses tables assignées.
  Future<String?> restaurantId() async {
    if (_restaurantId != null) return _restaurantId;
    final me = Session.serverId;
    if (me == null) return null;
    final rows = await _db
        .from('server_restaurant_links')
        .select('restaurant_id, assigned_tables')
        .eq('server_id', me)
        .eq('status', 'active')
        .limit(1);
    if (rows.isEmpty) return null;
    _restaurantId = rows.first['restaurant_id'] as String;
    _assignedTables =
        ((rows.first['assigned_tables'] as List?) ?? const []).cast<String>();
    return _restaurantId;
  }

  void clearCache() {
    _restaurantId = null;
    _assignedTables = const [];
  }

  // ---------------------------------------------------------------------------
  // RESTAURANT
  // ---------------------------------------------------------------------------
  Future<Restaurant?> restaurant() async {
    final rid = await restaurantId();
    if (rid == null) return null;
    final r = await _db
        .from('restaurants')
        .select('id, name, cuisine, city, cover_url, accent_color')
        .eq('id', rid)
        .maybeSingle();
    if (r == null) return null;
    return Restaurant(
      id: r['id'] as String,
      name: (r['name'] ?? '') as String,
      cuisine: (r['cuisine'] ?? '') as String,
      city: (r['city'] ?? '') as String,
      cover: (r['cover_url'] ?? '') as String,
      accentColor: _hexToArgb(r['accent_color'] as String?) ?? 0xFFF4682E,
    );
  }

  // ---------------------------------------------------------------------------
  // MENU (catégories + produits du restaurant — lecture publique)
  // ---------------------------------------------------------------------------
  Future<List<MenuCategory>> menuCategories() async {
    final rid = await restaurantId();
    if (rid == null) return [];
    final rows = await _db
        .from('categories')
        .select('id, name, image_url')
        .eq('restaurant_id', rid)
        .eq('is_active', true)
        .order('sort_order') as List;
    return rows
        .map((c) => MenuCategory(
              id: c['id'] as String,
              name: (c['name'] ?? '') as String,
              imageUrl: c['image_url'] as String?,
            ))
        .toList();
  }

  Future<List<MenuItem>> menuProducts(String categoryId) async {
    final rows = await _db
        .from('products')
        .select('id, name, description, tagline, price, image_url')
        .eq('category_id', categoryId)
        .eq('is_available', true)
        .order('sort_order') as List;
    return rows
        .map((p) => MenuItem(
              id: p['id'] as String,
              name: (p['name'] ?? '') as String,
              description:
                  (p['description'] ?? p['tagline'] ?? '') as String,
              price: (p['price'] as num?)?.toDouble() ?? 0,
              imageUrl: p['image_url'] as String?,
            ))
        .toList();
  }

  /// Ajoute des produits (snapshots) à la commande d'une table.
  /// Nécessite une policy RLS autorisant le serveur actif à insérer des
  /// order_items du restaurant (cf. migration server-add-items.sql).
  /// Retourne `null` si OK, sinon un message d'erreur.
  Future<String?> addItemsToOrder(
    String orderId,
    List<({String productId, String name, double price, String? image, int qty})>
        lines,
  ) async {
    if (lines.isEmpty) return null;
    try {
      await _db.from('order_items').insert([
        for (final l in lines)
          {
            'order_id': orderId,
            'product_id': l.productId,
            'product_name': l.name,
            'unit_price': l.price,
            'image_url': l.image,
            'qty': l.qty,
          }
      ]);
      return null;
    } on PostgrestException catch (e) {
      return e.message;
    } catch (e) {
      return e.toString();
    }
  }

  /// Restaurants auxquels le serveur est (ou a été) lié — pour « Mes établissements ».
  Future<List<Restaurant>> linkedRestaurants() async {
    final me = Session.serverId;
    if (me == null) return [];
    final rows = await _db
        .from('server_restaurant_links')
        .select('status, restaurants(id, name, cuisine, city, cover_url, accent_color)')
        .eq('server_id', me);
    return rows
        .where((l) => l['restaurants'] != null)
        .map<Restaurant>((l) {
      final r = l['restaurants'] as Map;
      return Restaurant(
        id: r['id'] as String,
        name: (r['name'] ?? '') as String,
        cuisine: (r['cuisine'] ?? '') as String,
        city: (r['city'] ?? '') as String,
        cover: (r['cover_url'] ?? '') as String,
        accentColor: _hexToArgb(r['accent_color'] as String?) ?? 0xFFF4682E,
      );
    }).toList();
  }

  // ---------------------------------------------------------------------------
  // COMMANDES (avec convives + articles + table, en une requête)
  // ---------------------------------------------------------------------------
  static const _orderSelect =
      '*, tables(label, seats), order_participants(*), order_items(*)';

  Future<List<Order>> fetchOrders() async {
    final rid = await restaurantId();
    if (rid == null) return [];
    final rows = await _db
        .from('orders')
        .select(_orderSelect)
        .eq('restaurant_id', rid)
        .neq('status', 'selection')
        .order('created_at', ascending: false);
    return rows.map<Order>(_mapOrder).toList();
  }

  /// Compteurs pour l'écran Stats (activité du restaurant du serveur).
  Future<({int today, int week, int total, int served, int inProgress})>
      orderStats() async {
    final orders = await fetchOrders();
    final now = DateTime.now();
    final startOfWeek = DateTime(now.year, now.month, now.day)
        .subtract(Duration(days: now.weekday - 1));
    bool isToday(DateTime d) =>
        d.year == now.year && d.month == now.month && d.day == now.day;
    final served = orders
        .where((o) => o.status == OrderStatus.served || o.status == OrderStatus.paid)
        .length;
    final inProgress = orders
        .where((o) =>
            o.status == OrderStatus.pendingConfirmation ||
            o.status == OrderStatus.confirmed ||
            o.status == OrderStatus.preparing)
        .length;
    return (
      today: orders.where((o) => isToday(o.placedAt)).length,
      week: orders.where((o) => o.placedAt.isAfter(startOfWeek)).length,
      total: orders.length,
      served: served,
      inProgress: inProgress,
    );
  }

  Future<Order?> orderDetail(String id) async {
    final row =
        await _db.from('orders').select(_orderSelect).eq('id', id).maybeSingle();
    return row == null ? null : _mapOrder(row);
  }

  /// Flux temps réel des commandes du restaurant.
  Stream<List<Order>> ordersStream() => _liveStream(fetchOrders);

  /// Flux temps réel du plan de salle (occupation dérivée des commandes).
  Stream<List<TableModel>> tablesStream() => _liveStream(tables);

  /// Rejoue [fetch] au démarrage puis à chaque changement Realtime sur les
  /// commandes du restaurant (`orders` / `order_items`).
  Stream<T> _liveStream<T>(Future<T> Function() fetch) {
    late final StreamController<T> ctrl;
    RealtimeChannel? channel;

    Future<void> push() async {
      try {
        if (!ctrl.isClosed) ctrl.add(await fetch());
      } catch (_) {/* transitoire — on garde la dernière valeur */}
    }

    ctrl = StreamController<T>(
      onListen: () async {
        await push();
        final rid = await restaurantId();
        if (rid == null) return;
        channel = _db.channel('live-$rid-${identityHashCode(ctrl)}')
          ..onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: 'orders',
            filter: PostgresChangeFilter(
              type: PostgresChangeFilterType.eq,
              column: 'restaurant_id',
              value: rid,
            ),
            callback: (_) => push(),
          )
          ..onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: 'order_items',
            callback: (_) => push(),
          )
          ..subscribe();
      },
      onCancel: () async {
        if (channel != null) await _db.removeChannel(channel!);
      },
    );
    return ctrl.stream;
  }

  /// Fait avancer une commande dans le cycle de vie (transitions verrouillées
  /// côté base par le trigger enforce_order_transition).
  Future<void> advanceOrder(String id, OrderStatus to) async {
    final data = <String, dynamic>{'status': _statusToDb(to)};
    // Le serveur devient responsable de la commande dès la confirmation.
    if (to == OrderStatus.confirmed && Session.serverId != null) {
      data['server_id'] = Session.serverId;
    }
    await _db.from('orders').update(data).eq('id', id);
  }

  // ---------------------------------------------------------------------------
  // TABLES (plan de salle : occupation dérivée des commandes actives)
  // ---------------------------------------------------------------------------
  Future<List<TableModel>> tables() async {
    final rid = await restaurantId();
    if (rid == null) return [];
    final results = await Future.wait<dynamic>([
      _db.from('tables').select('id, label, seats').eq('restaurant_id', rid).order('label'),
      fetchOrders(),
    ]);
    var tableRows = results[0] as List;
    final orders = results[1] as List<Order>;

    // Ne garder que les tables assignées au serveur (si le back-office en a défini).
    if (_assignedTables.isNotEmpty) {
      final allowed = _assignedTables.toSet();
      tableRows = tableRows.where((t) => allowed.contains(t['id'])).toList();
    }

    // Dernière commande active par table.
    final activeByTable = <String, Order>{};
    for (final o in orders) {
      if (o.status == OrderStatus.paid || o.status == OrderStatus.cancelled) continue;
      activeByTable.putIfAbsent(o._tableId ?? '', () => o);
    }

    return tableRows.map<TableModel>((t) {
      final id = t['id'] as String;
      final o = activeByTable[id];
      final status = switch (o?.status) {
        null => TableStatus.free,
        OrderStatus.served => TableStatus.awaitingPayment,
        OrderStatus.pendingConfirmation ||
        OrderStatus.confirmed ||
        OrderStatus.preparing =>
          TableStatus.ordering,
        _ => TableStatus.seated,
      };
      return TableModel(
        id: id,
        label: (t['label'] ?? '') as String,
        seats: (t['seats'] ?? 2) as int,
        guests: o == null ? 0 : o.seatCount,
        status: status,
        activeOrderId: o?.id,
      );
    }).toList();
  }

  // ---------------------------------------------------------------------------
  // PROFIL SERVEUR + CV
  // ---------------------------------------------------------------------------
  Future<ServerProfile> myProfile() async {
    final me = Session.serverId!;
    final results = await Future.wait<dynamic>([
      _db.from('profiles').select('full_name, email, phone, avatar_url').eq('id', me).maybeSingle(),
      _db.from('servers').select('unique_server_id, verification_status, bio, years_experience').eq('id', me).maybeSingle(),
      _db.from('ratings').select('rating').eq('server_id', me).eq('target', 'server'),
      _db.from('orders').select('id').eq('server_id', me).inFilter('status', ['served', 'paid']).count(CountOption.exact),
    ]);
    final p = (results[0] as Map?) ?? const {};
    final s = (results[1] as Map?) ?? const {};
    final ratings = (results[2] as List).map((r) => (r['rating'] as num).toDouble()).toList();
    final served = (results[3] as PostgrestResponse).count;

    final avg = ratings.isEmpty ? 0.0 : ratings.reduce((a, b) => a + b) / ratings.length;
    return ServerProfile(
      name: (p['full_name'] ?? 'Serveur') as String,
      srvCode: (s['unique_server_id'] ?? '') as String,
      avatar: (p['avatar_url'] ?? '') as String,
      email: (p['email'] ?? '') as String,
      phone: (p['phone'] ?? '') as String,
      rating: double.parse(avg.toStringAsFixed(1)),
      reviewCount: ratings.length,
      ordersServed: served,
      yearsExperience: (s['years_experience'] ?? 0) as int,
      verification: switch (s['verification_status']) {
        'verified' => VerificationStatus.verified,
        'rejected' => VerificationStatus.rejected,
        _ => VerificationStatus.pending,
      },
      bio: (s['bio'] ?? '') as String,
    );
  }

  /// Établissements du CV (liens serveur↔restaurant, tous statuts).
  Future<List<CareerEntry>> career() async {
    final me = Session.serverId!;
    final rows = await _db
        .from('server_restaurant_links')
        .select('started_at, ended_at, restaurants(name, city, accent_color)')
        .eq('server_id', me)
        .order('started_at', ascending: false);
    return rows.map<CareerEntry>((l) {
      final r = (l['restaurants'] as Map?) ?? const {};
      return CareerEntry(
        restaurant: (r['name'] ?? '') as String,
        city: (r['city'] ?? '') as String,
        period: _period(l['started_at'] as String?, l['ended_at'] as String?),
        rating: 0,
        orders: 0,
        logoColor: _hexToArgb(r['accent_color'] as String?) ?? 0xFFF4682E,
      );
    }).toList();
  }

  /// Avis publics reçus par le serveur.
  Future<List<Review>> reviews() async {
    final me = Session.serverId!;
    final rows = await _db
        .from('ratings')
        .select('rating, comment, created_at, restaurants(name)')
        .eq('server_id', me)
        .eq('target', 'server')
        .not('comment', 'is', null)
        .order('created_at', ascending: false)
        .limit(20);
    return rows.map<Review>((r) {
      final resto = (r['restaurants'] as Map?) ?? const {};
      return Review(
        author: 'Client',
        avatar: null,
        rating: (r['rating'] as num).toDouble(),
        comment: (r['comment'] ?? '') as String,
        restaurant: (resto['name'] ?? '') as String,
        timeAgo: _timeAgo(DateTime.tryParse(r['created_at'] as String? ?? '')),
      );
    }).toList();
  }

  // ---------------------------------------------------------------------------
  // POINTS (ledger du serveur)
  // ---------------------------------------------------------------------------
  Future<int> pointsBalance() async {
    final me = Session.serverId!;
    final rows = await _db.from('points_transactions').select('points').eq('profile_id', me);
    return rows.fold<int>(0, (s, r) => s + (r['points'] as int));
  }

  Future<List<PointsEntry>> pointsHistory() async {
    final me = Session.serverId!;
    final rows = await _db
        .from('points_transactions')
        .select('type, points, label, created_at')
        .eq('profile_id', me)
        .order('created_at', ascending: false)
        .limit(30);
    return rows.map<PointsEntry>((t) {
      return PointsEntry(
        label: (t['label'] ?? _pointsLabel(t['type'] as String?)) as String,
        sublabel: _pointsLabel(t['type'] as String?),
        points: (t['points'] ?? 0) as int,
        timeAgo: _timeAgo(DateTime.tryParse(t['created_at'] as String? ?? '')),
        type: _pointsType(t['type'] as String?),
      );
    }).toList();
  }

  // ---------------------------------------------------------------------------
  // NOTIFICATIONS
  // ---------------------------------------------------------------------------
  Future<List<AppNotification>> notifications() async {
    final me = Session.serverId!;
    final rows = await _db
        .from('notifications')
        .select('kind, title, body, is_read, created_at')
        .eq('profile_id', me)
        .order('created_at', ascending: false)
        .limit(40);
    return rows.map<AppNotification>((n) {
      return AppNotification(
        title: (n['title'] ?? '') as String,
        body: (n['body'] ?? '') as String,
        timeAgo: _timeAgo(DateTime.tryParse(n['created_at'] as String? ?? '')),
        kind: switch (n['kind']) {
          'order' => NotifKind.order,
          'invitation' => NotifKind.invitation,
          'tip' => NotifKind.tip,
          'rating' => NotifKind.rating,
          _ => NotifKind.system,
        },
        unread: !((n['is_read'] ?? false) as bool),
      );
    }).toList();
  }

  Future<void> markAllNotificationsRead() async {
    final me = Session.serverId!;
    await _db.from('notifications').update({'is_read': true}).eq('profile_id', me).eq('is_read', false);
  }

  // ---------------------------------------------------------------------------
  // INVITATIONS (liens en attente)
  // ---------------------------------------------------------------------------
  Future<List<Invitation>> pendingInvitations() async {
    final me = Session.serverId!;
    final rows = await _db
        .from('server_restaurant_links')
        .select('id, created_at, assigned_tables, restaurants(name, city, cover_url, accent_color)')
        .eq('server_id', me)
        .eq('status', 'pending')
        .order('created_at', ascending: false);
    return rows.map<Invitation>((l) {
      final r = (l['restaurants'] as Map?) ?? const {};
      final tables = ((l['assigned_tables'] as List?) ?? const []);
      return Invitation(
        id: l['id'] as String,
        restaurantName: (r['name'] ?? '') as String,
        city: (r['city'] ?? '') as String,
        cover: (r['cover_url'] ?? '') as String,
        accentColor: _hexToArgb(r['accent_color'] as String?) ?? 0xFFF4682E,
        invitedBy: 'Propriétaire',
        timeAgo: _timeAgo(DateTime.tryParse(l['created_at'] as String? ?? '')),
        tableCount: tables.length,
      );
    }).toList();
  }

  Future<void> respondInvitation(String linkId, {required bool accept}) async {
    await _db.from('server_restaurant_links').update({
      'status': accept ? 'active' : 'declined',
      'responded_at': DateTime.now().toUtc().toIso8601String(),
    }).eq('id', linkId);
    clearCache();
  }

  // ---------------------------------------------------------------------------
  // CHAT
  // ---------------------------------------------------------------------------
  Future<List<ChatThread>> chatThreads() async {
    final me = Session.serverId!;
    final rows = await _db
        .from('chat_threads')
        .select('id, tables(label), chat_messages(body, sender_id, created_at, read_at)')
        .eq('server_id', me)
        .order('created_at', ascending: false);
    return rows.map<ChatThread>((t) {
      final tbl = (t['tables'] as Map?) ?? const {};
      final label = (tbl['label'] ?? '—') as String;
      final msgs = ((t['chat_messages'] as List?) ?? const [])
          .cast<Map>()
          .toList()
        ..sort((a, b) => (a['created_at'] as String).compareTo(b['created_at'] as String));
      final last = msgs.isEmpty ? null : msgs.last;
      final unread = msgs
          .where((m) => m['sender_id'] != me && m['read_at'] == null)
          .length;
      return ChatThread(
        id: t['id'] as String,
        name: 'Table $label',
        avatar: null,
        tableLabel: label,
        lastMessage: (last?['body'] ?? '') as String,
        timeAgo: _clock(DateTime.tryParse(last?['created_at'] as String? ?? '')),
        unread: unread,
        messages: msgs
            .map((m) => ChatMessage(
                  text: (m['body'] ?? '') as String,
                  fromMe: m['sender_id'] == me,
                  time: _clock(DateTime.tryParse(m['created_at'] as String? ?? '')),
                ))
            .toList(),
      );
    }).toList();
  }

  /// Flux temps réel des messages d'un fil (Supabase Realtime sur chat_messages).
  Stream<List<ChatMessage>> messagesStream(String threadId) {
    final me = Session.serverId;
    return _db
        .from('chat_messages')
        .stream(primaryKey: ['id'])
        .eq('thread_id', threadId)
        // ⚠️ .order() sur un stream Realtime supabase_flutter trie DESCENDANT
        // par défaut — on force ascendant pour l'ordre chronologique du chat.
        .order('created_at', ascending: true)
        .map((rows) => rows
            .map((m) => ChatMessage(
                  text: (m['body'] ?? '') as String,
                  fromMe: m['sender_id'] == me,
                  time: _clock(DateTime.tryParse(m['created_at'] as String? ?? '')),
                ))
            .toList());
  }

  Future<void> sendMessage(String threadId, String body) async {
    final me = Session.serverId!;
    await _db.from('chat_messages').insert({
      'thread_id': threadId,
      'sender_id': me,
      'body': body,
    });
  }

  // ---------------------------------------------------------------------------
  // MAPPING
  // ---------------------------------------------------------------------------
  Order _mapOrder(Map<String, dynamic> row) {
    final tbl = (row['tables'] as Map?) ?? const {};
    final parts = ((row['order_participants'] as List?) ?? const []).cast<Map>();
    final items = ((row['order_items'] as List?) ?? const []).cast<Map>();

    // participant_id -> nom d'affichage
    final nameById = <String, String>{};
    for (final p in parts) {
      nameById[p['id'] as String] = (p['display_name'] ?? 'Client') as String;
    }

    final participants = parts
        .map((p) => Participant(
              name: (p['display_name'] ?? 'Client') as String,
              isGuest: (p['is_guest'] ?? false) as bool,
            ))
        .toList();

    // Nom de secours pour les articles non rattachés à un convive.
    // L'App Client crée les commandes SANS order_participants
    // (participant_id null) — il faut quand même afficher ces articles.
    const orphanName = 'Client';
    final mappedItems = items.map((i) {
      final pid = i['participant_id'] as String?;
      return OrderItem(
        name: (i['product_name'] ?? '') as String,
        qty: (i['qty'] ?? 1) as int,
        price: (i['unit_price'] as num?)?.toDouble() ?? 0,
        image: (i['image_url'] ?? '') as String,
        dinerName: (pid != null ? nameById[pid] : null) ?? orphanName,
        note: i['note'] as String?,
      );
    }).toList();

    // Si des articles ne correspondent à aucun convive listé, on ajoute
    // un convive « Client » pour qu'ils s'affichent (sinon liste vide).
    final hasOrphanItems =
        mappedItems.any((it) => !participants.any((p) => p.name == it.dinerName));
    if (hasOrphanItems) {
      participants.add(const Participant(name: orphanName, isGuest: false));
    }

    final placed = DateTime.tryParse(
            (row['submitted_at'] ?? row['created_at']) as String? ?? '') ??
        DateTime.now();

    return Order(
      id: row['id'] as String,
      number: (row['order_number'] ?? 0) as int,
      tableLabel: (tbl['label'] ?? '—') as String,
      seatCount: (row['guest_count'] ?? participants.length) as int,
      status: _statusFromDb(row['status'] as String?),
      paymentStatus: switch (row['payment_status']) {
        'paid' => PaymentStatus.paid,
        'partial' => PaymentStatus.partial,
        _ => PaymentStatus.unpaid,
      },
      items: mappedItems,
      participants: participants,
      placedAt: placed,
      hot: row['status'] == 'pending_confirmation',
    ).._tableId = tbl.isEmpty ? row['table_id'] as String? : row['table_id'] as String?;
  }

  // ---- helpers --------------------------------------------------------------
  static OrderStatus _statusFromDb(String? s) => switch (s) {
        'selection' => OrderStatus.selection,
        'pending_confirmation' => OrderStatus.pendingConfirmation,
        'confirmed' => OrderStatus.confirmed,
        'preparing' => OrderStatus.preparing,
        'served' => OrderStatus.served,
        'paid' => OrderStatus.paid,
        _ => OrderStatus.cancelled,
      };

  static String _statusToDb(OrderStatus s) => switch (s) {
        OrderStatus.selection => 'selection',
        OrderStatus.pendingConfirmation => 'pending_confirmation',
        OrderStatus.confirmed => 'confirmed',
        OrderStatus.preparing => 'preparing',
        OrderStatus.served => 'served',
        OrderStatus.paid => 'paid',
        OrderStatus.cancelled => 'cancelled',
      };

  static PointsTxType _pointsType(String? t) => switch (t) {
        'tip' => PointsTxType.tip,
        'transfer' => PointsTxType.transfer,
        'conversion' || 'redeem' => PointsTxType.conversion,
        _ => PointsTxType.earned,
      };

  static String _pointsLabel(String? t) => switch (t) {
        'tip' => 'Pourboire reçu',
        'transfer' => 'Transfert de points',
        'conversion' => 'Conversion en TND',
        'redeem' => 'Récompense',
        'purchase' => 'Achat de points',
        _ => 'Commission de service',
      };

  static int? _hexToArgb(String? hex) {
    if (hex == null) return null;
    var h = hex.replaceAll('#', '').trim();
    if (h.length == 6) h = 'FF$h';
    final v = int.tryParse(h, radix: 16);
    return v;
  }

  static String _period(String? start, String? end) {
    final s = start == null ? '' : start.substring(0, 4);
    final e = end == null ? 'présent' : end.substring(0, 4);
    if (s.isEmpty) return e;
    return '$s — $e';
  }

  static String _timeAgo(DateTime? d) {
    if (d == null) return '';
    final diff = DateTime.now().difference(d);
    if (diff.inMinutes < 1) return "à l'instant";
    if (diff.inMinutes < 60) return 'il y a ${diff.inMinutes} min';
    if (diff.inHours < 24) return 'il y a ${diff.inHours} h';
    if (diff.inDays < 7) return 'il y a ${diff.inDays} j';
    return 'il y a ${diff.inDays ~/ 7} sem';
  }

  static String _clock(DateTime? d) {
    if (d == null) return '';
    final l = d.toLocal();
    return '${l.hour.toString().padLeft(2, '0')}:${l.minute.toString().padLeft(2, '0')}';
  }
}

/// Champ interne (table_id) attaché à Order pour le calcul d'occupation.
extension _OrderTableId on Order {
  static final _ids = Expando<String>();
  String? get _tableId => _ids[this];
  set _tableId(String? v) => _ids[this] = v;
}

/// Catégorie du menu (écran « Ouvrir le menu » du serveur).
class MenuCategory {
  final String id;
  final String name;
  final String? imageUrl;
  const MenuCategory({required this.id, required this.name, this.imageUrl});
}

/// Produit du menu, à ajouter à la commande d'une table.
class MenuItem {
  final String id;
  final String name;
  final String description;
  final double price;
  final String? imageUrl;
  const MenuItem({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    this.imageUrl,
  });
}
