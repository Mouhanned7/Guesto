part of 'server_repository.dart';

/// MODE SALLE HORS LIGNE : les mêmes données que [ServerRepo], lues sur la
/// CAISSE LOCALE (réseau local, sans Internet) au lieu de Supabase.
///
/// ── Pourquoi une sous-classe ───────────────────────────────────────────────
/// Les écrans lisent `ServerRepo.instance` et ne savent pas d'où viennent les
/// données. En basculant l'instance sur un [DepotLan], le serveur garde les
/// MÊMES écrans, le même design et les mêmes gestes qu'en ligne : le mode hors
/// ligne n'a pas une fonction de moins. Ce fichier est une `part` de
/// `server_repository.dart` : il réutilise le mapping et les champs internes
/// (`_tableId`, `_selfCreatedOrders`) au lieu de les recopier.
///
/// ── Ce qui ne peut exister qu'en ligne ─────────────────────────────────────
/// Vérification d'identité, invitations, CV et avis, points, discussions avec
/// les clients (leur application est sur Internet) et support Guesto : ces
/// lectures rendent une liste vide, ces gestes répondent « Disponible quand
/// Internet revient ». Ce n'est pas un choix : ces données n'existent pas sur
/// la caisse.
///
/// ── Les deux règles de la caisse, traduites dans le vocabulaire de l'app ───
/// * Une commande dont RIEN n'est parti en cuisine s'affiche « À confirmer » :
///   confirmer = envoyer en cuisine. Rien n'atteint la cuisine sans le serveur.
/// * Sur une commande DÉJÀ en cuisine, un ajout du serveur y part tout seul —
///   comme en ligne, où la cuisine le voit aussitôt. Les appuis sur « + » sont
///   regroupés ([_delaiEnvoi]) pour que l'imprimante ne sorte pas un bon par
///   appui.
class DepotLan extends ServerRepo {
  DepotLan({
    required this.client,
    required this.acteur,
    required this.nomRestaurant,
  }) : super._();

  final ClientLan client;
  final LanActeur acteur;
  final String nomRestaurant;

  static const _horsLigne = 'Disponible quand Internet revient.';

  /// Délai de regroupement des ajouts avant l'envoi en cuisine.
  static const _delaiEnvoi = Duration(seconds: 4);

  @override
  bool get enLocal => true;

  // ── Restaurant, parcours, carte ──────────────────────────────────────────

  LanCarte? _carte;
  Future<LanCarte> _laCarte() async => _carte ??= await client.carte();

  @override
  Future<String?> restaurantId() async => 'caisse-locale';

  @override
  Future<OrderWorkflow> workflow() async {
    if (_workflow != null) return _workflow!;
    try {
      final r = await client.restaurant();
      _workflow = OrderWorkflow(
        skipConfirmation: r.sansConfirmationServeur,
        skipPreparing: r.sansPreparation,
        skipReady: r.sansPrete,
      );
    } catch (_) {
      _workflow = OrderWorkflow.full;
    }
    return _workflow!;
  }

  @override
  void clearCache() {
    _workflow = null;
    _carte = null;
  }

  @override
  Future<Restaurant?> restaurant() async => Restaurant(
    id: 'caisse-locale',
    name: nomRestaurant,
    cuisine: '',
    city: '',
    cover: '',
    accentColor: 0xFFF4682E,
  );

  @override
  Future<List<Restaurant>> linkedRestaurants() async => [(await restaurant())!];

  @override
  Future<List<MenuCategory>> menuCategories() async => [
    for (final c in (await _laCarte()).categories)
      MenuCategory(id: c.id, name: c.nom),
  ];

  @override
  Future<List<MenuItem>> menuProducts(String categoryId) async {
    // Toujours relue : un plat mis en rupture par un collègue disparaît.
    _carte = null;
    return [
      for (final p in (await _laCarte()).produits)
        if (p.categorieId == categoryId)
          MenuItem(
            id: p.id,
            name: p.nom,
            description: p.variantes.isEmpty ? '' : p.variantes.join(' · '),
            price: p.prix / 1000,
          ),
    ];
  }

  /// Le QR du passe-plat porte des SLUGS, que la caisse ne connaît pas : rien
  /// n'est résolu, et l'écran le dit (aucun plat n'est ajouté en silence).
  @override
  Future<Map<String, MenuItem>> produitsParSlugs(List<String> slugs) async =>
      const {};

  // ── Ruptures ─────────────────────────────────────────────────────────────

  @override
  Future<String?> marquerRupture(
    String productId, {
    bool rupture = true,
  }) async {
    try {
      await client.marquerRupture(productId, rupture: rupture);
      _carte = null;
      return null;
    } on ErreurLan catch (e) {
      return e.message;
    }
  }

  @override
  Future<List<ProduitEnRupture>> produitsEnRupture() async {
    try {
      return [
        for (final p in await client.ruptures())
          ProduitEnRupture(
            id: p.id,
            nom: p.nom,
            categorie: p.categorie,
            depuis: null,
            par: '',
          ),
      ];
    } catch (_) {
      return const [];
    }
  }

  @override
  Future<int> leverToutesRuptures() async {
    try {
      final n = await client.leverRuptures();
      _carte = null;
      return n;
    } catch (_) {
      return -1;
    }
  }

  // ── Saisie : quantités, notes, ajouts ────────────────────────────────────

  /// La caisse n'a qu'un champ de consigne par ligne : celle du passe-plat
  /// n'a pas d'existence propre hors ligne.
  @override
  Future<void> poserConsigneClient(
    String orderId, {
    required String productId,
    required String note,
    required String consigne,
  }) async {}

  Iterable<LanLigne> _lignesDe(LanCommande c, String productId, String note) =>
      c.lignes.where(
        (l) =>
            !l.rejetee &&
            l.produitId == productId &&
            (l.note ?? '').trim() == note.trim(),
      );

  @override
  Future<String?> setOrderItemQty(
    String orderId, {
    required String productId,
    required int qty,
    required String name,
    required double price,
    String? image,
    String note = '',
  }) async {
    try {
      final c = await client.commande(orderId);
      final lignes = _lignesDe(c, productId, note).toList();
      if (qty <= 0) {
        for (final l in lignes) {
          await client.annulerLigne(l.id, 'Retiré à la saisie');
        }
      } else if (lignes.isEmpty) {
        await client.ajouterArticle(
          orderId,
          productId,
          quantite: qty,
          note: note.trim().isEmpty ? null : note.trim(),
        );
      } else {
        await client.changerQuantite(lignes.first.id, qty);
        for (final l in lignes.skip(1)) {
          await client.annulerLigne(l.id, 'Ligne regroupée');
        }
      }
      _planifierEnvoi(orderId, c);
      return null;
    } on ErreurLan catch (e) {
      return e.message;
    }
  }

  @override
  Future<String?> setOrderItemNote(
    String orderId, {
    required String productId,
    required String from,
    required String to,
  }) async {
    try {
      final c = await client.commande(orderId);
      for (final l in _lignesDe(c, productId, from)) {
        await client.changerNote(l.id, to.trim().isEmpty ? null : to.trim());
      }
      return null;
    } on ErreurLan catch (e) {
      return e.message;
    }
  }

  @override
  Future<String?> setOrderLineQty(String itemId, int qty) async {
    try {
      final c = qty <= 0
          ? await client.annulerLigne(itemId, 'Retiré à la saisie')
          : await client.changerQuantite(itemId, qty);
      _planifierEnvoi(c.id, c);
      return null;
    } on ErreurLan catch (e) {
      return e.message;
    }
  }

  @override
  Future<String?> addItemsToOrder(
    String orderId,
    List<
      ({String productId, String name, double price, String? image, int qty})
    >
    lines,
  ) async {
    if (lines.isEmpty) return null;
    try {
      LanCommande? c;
      for (final l in lines) {
        c = await client.ajouterArticle(orderId, l.productId, quantite: l.qty);
      }
      _planifierEnvoi(orderId, c!);
      return null;
    } on ErreurLan catch (e) {
      return e.message;
    }
  }

  /// Envois en cuisine en attente, par commande (regroupement des appuis).
  final Map<String, Timer> _envois = {};

  /// Une commande DÉJÀ en cuisine reçoit ses ajouts sans geste de plus ; une
  /// commande encore « À confirmer » attend la confirmation du serveur.
  void _planifierEnvoi(String orderId, LanCommande avant) {
    final dejaEnCuisine = avant.lignes.any((l) => l.quantiteEnvoyee > 0);
    if (!dejaEnCuisine) return;
    _envois[orderId]?.cancel();
    _envois[orderId] = Timer(_delaiEnvoi, () async {
      _envois.remove(orderId);
      try {
        await client.envoyerEnCuisine(orderId);
      } catch (_) {
        // Rien de nouveau à envoyer, ou poste absent : la caisse l'affiche.
      }
      _recharger();
    });
  }

  // ── Commandes ────────────────────────────────────────────────────────────

  /// Commande de la caisse → modèle de l'app.
  ///
  /// Statut : une commande dont rien n'est encore parti en cuisine est
  /// « À confirmer » ; la confirmer l'envoie. Les montants passent des
  /// millimes de la caisse aux dinars de l'app.
  Order _versOrder(LanCommande c) {
    final actives = c.lignes.where((l) => !l.rejetee);
    final rienEnvoye = actives.every((l) => l.quantiteEnvoyee == 0);
    final statut = switch (c.statut) {
      'confirmed' when rienEnvoye => OrderStatus.pendingConfirmation,
      _ => ServerRepo._statusFromDb(c.statut),
    };
    const anonyme = 'client_anonyme';
    final items = [
      for (final l in c.lignes)
        OrderItem(
          id: l.id,
          productId: l.produitId ?? '',
          name: l.nom,
          qty: l.quantite,
          price: (l.offert ? 0 : l.prixUnitaire) / 1000,
          image: '',
          dinerName: l.convive ?? anonyme,
          note: l.note,
          itemStatus: l.rejetee ? 'rejected' : 'accepted',
        ),
    ];
    final convives = {for (final i in items) i.dinerName};
    return Order(
      id: c.id,
      number: c.numeroEntier,
      tableLabel: c.tableLabel,
      seatCount: c.couverts,
      status: statut,
      paymentStatus: switch (c.statutPaiement) {
        'paid' => PaymentStatus.paid,
        'partial' => PaymentStatus.partial,
        _ => PaymentStatus.unpaid,
      },
      items: items,
      participants: [
        for (final n in convives) Participant(name: n, isGuest: n == anonyme),
      ],
      placedAt: (c.soumisLe ?? c.creeLe ?? DateTime.now()).toLocal(),
      hot: statut == OrderStatus.pendingConfirmation,
    ).._tableId = c.tableId;
  }

  @override
  Future<List<Order>> fetchOrders() async => [
    for (final c in await client.commandes()) _versOrder(c),
  ].where((o) => o.itemCount > 0).toList();

  @override
  Future<Order?> orderDetail(String id) async {
    try {
      return _versOrder(await client.commande(id));
    } catch (_) {
      return null;
    }
  }

  @override
  Future<List<Order>> ordersForTable(
    String tableId, {
    bool onlyOpen = true,
  }) async => [
    for (final c in await client.commandes(tableId: tableId)) _versOrder(c),
  ].where((o) => o.itemCount > 0).toList();

  /// Pas d'ajout « du client » à trancher : les convives ne sont pas sur le
  /// réseau local.
  @override
  Future<void> decidePendingAdditions(
    String orderId, {
    required bool accept,
    String? reason,
  }) async {}

  @override
  Future<String> createOrderForTable(String tableId, {int guests = 1}) async {
    try {
      final c = await client.ouvrirCommande(
        tableId,
        couverts: guests < 1 ? 1 : guests,
      );
      _selfCreatedOrders.add(c.id);
      return c.id;
    } on ErreurLan catch (e) {
      throw _Refus(e.message);
    }
  }

  @override
  Future<void> advanceOrder(String id, OrderStatus to) async {
    try {
      switch (to) {
        case OrderStatus.confirmed:
          // Confirmer = envoyer en cuisine (la caisse ouvre ses notes déjà
          // « confirmées » ; c'est l'envoi qui fait foi).
          try {
            await client.envoyerEnCuisine(id);
          } on ErreurLan catch (e) {
            if (!e.message.contains('Rien à envoyer')) rethrow;
          }
        case OrderStatus.preparing || OrderStatus.served:
          await client.avancer(id, ServerRepo._statusToDb(to));
        case OrderStatus.paid:
          await client.demanderEncaissement(id);
          throw _Refus(
            "Demande d'encaissement envoyée : le règlement se fait à la caisse.",
          );
        case OrderStatus.cancelled:
          await cancelOrder(id, 'Autre motif');
        case OrderStatus.selection || OrderStatus.pendingConfirmation:
          break;
      }
    } on ErreurLan catch (e) {
      throw _Refus(e.message);
    } finally {
      _recharger();
    }
  }

  @override
  Future<void> cancelOrder(String id, String reason) async {
    try {
      _envois.remove(id)?.cancel();
      await client.annulerCommande(id, reason);
    } on ErreurLan catch (e) {
      throw _Refus(
        e.droit
            ? "Un plat est déjà en cuisine : l'annulation se fait à la caisse, "
                  "avec le code d'un responsable."
            : e.message,
      );
    } finally {
      _recharger();
    }
  }

  // ── Salle ────────────────────────────────────────────────────────────────

  @override
  Future<List<TableModel>> tables() async {
    final salle = await client.salle();
    final commandes = await fetchOrders();
    final active = <String, Order>{};
    final articles = <String, int>{};
    for (final o in commandes) {
      if (o.status == OrderStatus.paid || o.status == OrderStatus.cancelled) {
        continue;
      }
      final tid = o._tableId ?? '';
      active.putIfAbsent(tid, () => o);
      articles[tid] = (articles[tid] ?? 0) + o.itemCount;
    }
    return [
      for (final t in salle)
        TableModel(
          id: t.id,
          label: t.label,
          guests: active[t.id]?.seatCount ?? 0,
          status: switch (active[t.id]?.status) {
            null => TableStatus.free,
            OrderStatus.served => TableStatus.awaitingPayment,
            OrderStatus.pendingConfirmation ||
            OrderStatus.confirmed ||
            OrderStatus.preparing => TableStatus.ordering,
            _ => TableStatus.seated,
          },
          activeOrderId: active[t.id]?.id,
          itemsCount: articles[t.id] ?? 0,
        ),
    ];
  }

  @override
  Future<List<TableHistoryEntry>> tableHistory({DateTime? since}) async {
    final parTable = <String, TableHistoryEntry>{};
    for (final c in await client.historique(depuis: since)) {
      final avant = parTable[c.tableId];
      parTable[c.tableId] = TableHistoryEntry(
        tableId: c.tableId,
        label: c.tableLabel,
        orders: (avant?.orders ?? 0) + 1,
        total: (avant?.total ?? 0) + c.total / 1000,
        lastAt: avant?.lastAt ?? c.payeLe.toLocal(),
      );
    }
    return parTable.values.toList()
      ..sort((a, b) => b.lastAt.compareTo(a.lastAt));
  }

  /// Même calcul qu'en ligne, sur les commandes encaissées de CE serveur.
  @override
  Future<RevenueStats> revenueStats({int days = 7}) async {
    final now = DateTime.now();
    final debut = DateTime(
      now.year,
      now.month,
      now.day,
    ).subtract(Duration(days: days - 1));
    final avant = debut.subtract(Duration(days: days));
    double courant = 0;
    double precedent = 0;
    final parJour = List<double>.filled(days, 0);
    try {
      for (final c in await client.historique(depuis: avant, moi: true)) {
        final p = c.payeLe.toLocal();
        final jour = DateTime(p.year, p.month, p.day);
        final montant = c.total / 1000;
        if (!jour.isBefore(debut)) {
          courant += montant;
          final i = jour.difference(debut).inDays;
          if (i >= 0 && i < days) parJour[i] += montant;
        } else {
          precedent += montant;
        }
      }
    } catch (_) {
      return RevenueStats.empty(days);
    }
    return RevenueStats(
      total: courant,
      changePct: precedent == 0
          ? (courant > 0 ? 100.0 : 0.0)
          : ((courant - precedent) / precedent) * 100,
      perDay: parJour,
      days: days,
    );
  }

  // ── Temps réel : la caisse prévient, l'écran relit ───────────────────────

  final Set<Future<void> Function()> _rechargeurs = {};
  StreamSubscription<LanEvenement>? _evenements;
  Timer? _reconnexion;
  bool _ferme = false;

  void _recharger() {
    for (final r in _rechargeurs.toList()) {
      r();
    }
  }

  /// Une connexion d'événements pour tout l'appareil (et non une par écran) :
  /// « salle » (quelque chose a changé) relit les écrans ouverts,
  /// « notification » alimente les alertes et leurs sons.
  void _ecouter() {
    if (_evenements != null || _ferme) return;
    _evenements = client.evenements().listen(
      (e) {
        if (e.type == 'notification') _ajouterNotification(e);
        _recharger();
      },
      onError: (_) {},
      onDone: () {
        _evenements = null;
        if (_ferme) return;
        _reconnexion?.cancel();
        _reconnexion = Timer(const Duration(seconds: 3), _ecouter);
      },
    );
  }

  /// Relit [lire] au démarrage, à chaque événement de la caisse, et toutes les
  /// 5 secondes (filet si le Wi-Fi de salle a perdu un événement).
  Stream<T> _flux<T>(Future<T> Function() lire) {
    late final StreamController<T> ctrl;
    Timer? minuteur;
    Future<void> pousser() async {
      try {
        final v = await lire();
        if (!ctrl.isClosed) ctrl.add(v);
      } catch (_) {
        // Caisse injoignable un instant : on garde la dernière valeur.
      }
    }

    ctrl = StreamController<T>(
      onListen: () async {
        _rechargeurs.add(pousser);
        _ecouter();
        await pousser();
        minuteur = Timer.periodic(const Duration(seconds: 5), (_) => pousser());
      },
      onCancel: () {
        _rechargeurs.remove(pousser);
        minuteur?.cancel();
      },
    );
    return ctrl.stream;
  }

  @override
  Stream<List<Order>> ordersStream() => _flux(fetchOrders);

  @override
  Stream<List<TableModel>> tablesStream() => _flux(tables);

  @override
  Stream<Order?> orderDetailStream(String orderId) =>
      _flux(() => orderDetail(orderId));

  @override
  Stream<List<Order>> tableOrdersStream(String tableId) =>
      _flux(() => ordersForTable(tableId));

  @override
  Future<void> refreshAll() async {
    clearCache();
    await Future.wait(_rechargeurs.map((r) => r()));
  }

  /// Coupe les événements et les envois en attente (déconnexion).
  void fermer() {
    _ferme = true;
    _reconnexion?.cancel();
    _evenements?.cancel();
    _evenements = null;
    for (final t in _envois.values) {
      t.cancel();
    }
    _envois.clear();
    _rechargeurs.clear();
  }

  // ── Notifications (poussées par la caisse) ───────────────────────────────

  /// Lignes au format de la table `notifications`, pour que les alertes et
  /// les SONS de l'app (choisis d'après le titre) marchent à l'identique.
  final List<Map<String, dynamic>> _notifs = [];
  final _fluxNotifs = StreamController<List<Map<String, dynamic>>>.broadcast();
  var _compteurNotifs = 0;

  void _ajouterNotification(LanEvenement e) {
    _notifs.insert(0, {
      'id': 'lan-${++_compteurNotifs}',
      'kind': 'order',
      'title': e.titre ?? '',
      'body': e.corps ?? '',
      'is_read': false,
      'created_at': DateTime.now().toUtc().toIso8601String(),
      'meta': {if (e.commandeId != null) 'order_id': e.commandeId},
    });
    if (_notifs.length > 40) _notifs.removeLast();
    _fluxNotifs.add(List.of(_notifs));
  }

  AppNotification _versNotification(Map<String, dynamic> n) => AppNotification(
    title: n['title'] as String,
    body: n['body'] as String,
    timeAgo: ServerRepo._timeAgo(DateTime.tryParse(n['created_at'] as String)),
    kind: NotifKind.order,
    unread: !(n['is_read'] as bool),
    orderId: (n['meta'] as Map)['order_id'] as String?,
  );

  Stream<T> _avecInitiale<T>(T initiale, Stream<T> suite) async* {
    yield initiale;
    yield* suite;
  }

  @override
  Future<List<AppNotification>> notifications() async =>
      _notifs.map(_versNotification).toList();

  @override
  Stream<List<Map<String, dynamic>>> notificationRowsStream() {
    _ecouter();
    return _avecInitiale(List.of(_notifs), _fluxNotifs.stream);
  }

  @override
  Stream<List<AppNotification>> notificationsStream() {
    _ecouter();
    return _avecInitiale(
      List.of(_notifs),
      _fluxNotifs.stream,
    ).map((l) => l.map(_versNotification).toList());
  }

  @override
  Future<void> markAllNotificationsRead() async {
    for (final n in _notifs) {
      n['is_read'] = true;
    }
    _fluxNotifs.add(List.of(_notifs));
  }

  // ── Profil : la personne connectée par PIN ───────────────────────────────

  @override
  Future<ServerProfile> myProfile() async => ServerProfile(
    name: acteur.nom,
    srvCode: '',
    avatar: '',
    email: '',
    phone: '',
    rating: 0,
    reviewCount: 0,
    ordersServed: 0,
    yearsExperience: 0,
    verification: VerificationStatus.verified,
    bio: '',
  );

  static const _verifie = ServerVerification(
    exists: true,
    status: VerificationStatus.verified,
    code: '',
    cin: '',
    hasRecto: true,
    hasVerso: true,
    hasSelfie: true,
  );

  @override
  Future<ServerVerification> myVerification() async => _verifie;

  @override
  Stream<ServerVerification> verificationStream({
    Duration every = const Duration(seconds: 6),
  }) => Stream.value(_verifie);

  // ── En ligne seulement ───────────────────────────────────────────────────

  @override
  Future<String> uploadIdDocument({
    required String kind,
    required Uint8List bytes,
    String extension = 'jpg',
  }) => throw _Refus(_horsLigne);

  @override
  Future<String> updateMyAvatar({
    required Uint8List bytes,
    String extension = 'jpg',
  }) => throw _Refus(_horsLigne);

  @override
  Future<void> submitVerification({
    required String rectoPath,
    required String versoPath,
    required String selfiePath,
  }) => throw _Refus(_horsLigne);

  @override
  Future<List<CareerEntry>> career() async => const [];

  @override
  Future<List<Review>> reviews() async => const [];

  @override
  Future<int> pointsBalance() async => 0;

  @override
  Future<List<PointsEntry>> pointsHistory() async => const [];

  @override
  Future<List<Invitation>> pendingInvitations() async => const [];

  @override
  Future<void> respondInvitation(String linkId, {required bool accept}) =>
      throw _Refus(_horsLigne);

  @override
  Future<List<ChatThread>> chatThreads() async => const [];

  @override
  Stream<List<Map<String, dynamic>>> chatFeed() => Stream.value(const []);

  @override
  Stream<List<ChatMessage>> messagesStream(String threadId) =>
      Stream.value(const []);

  @override
  Future<String> openThreadForTable(String tableId) => throw _Refus(_horsLigne);

  @override
  Future<void> sendMessage(String threadId, String body) =>
      throw _Refus(_horsLigne);

  @override
  Stream<List<ChatMessage>> supportStream() => Stream.value(const []);

  @override
  Future<String?> sendSupportMessage(String body) async => _horsLigne;
}

/// Refus de la caisse, affiché tel quel : sans le préfixe « Exception: » que
/// l'écran montrerait sinon devant le message.
class _Refus implements Exception {
  const _Refus(this.message);
  final String message;
  @override
  String toString() => message;
}
