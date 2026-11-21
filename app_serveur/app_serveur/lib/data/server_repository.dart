import 'dart:async';
import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart' hide Session;

import 'package:guesto_lan/guesto_lan.dart';

import 'package:app_serveur/data/session.dart';
import 'package:app_serveur/models/models.dart';

part 'depot_lan.dart';

/// Accès aux données de l'App Serveur, branché sur Supabase (base partagée).
///
/// Alimente les modèles existants (Order, TableModel, ServerProfile, …) à
/// partir des tables réelles, sous RLS « serveur actif du restaurant ».
class ServerRepo {
  ServerRepo._();

  /// LA SOURCE ACTIVE. En ligne : Supabase. En salle sans Internet : la caisse
  /// locale ([DepotLan], qui reprend ces mêmes méthodes). Les écrans lisent
  /// toujours `ServerRepo.instance` : ils ne savent pas d'où viennent les
  /// données, donc le mode hors ligne a exactement les mêmes écrans.
  static ServerRepo get instance => _actif;
  static final ServerRepo _enLigne = ServerRepo._();
  static ServerRepo _actif = _enLigne;

  /// Bascule sur une autre source (la caisse locale), AVANT d'ouvrir les écrans.
  static void utiliser(ServerRepo source) => _actif = source;

  /// Retour à Supabase (déconnexion du mode salle hors ligne).
  static void revenirEnLigne() {
    final ancien = _actif;
    _actif = _enLigne;
    if (ancien is DepotLan) ancien.fermer();
  }

  /// Vrai quand les données viennent de la caisse locale, sans Internet.
  bool get enLocal => false;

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
    _assignedTables = ((rows.first['assigned_tables'] as List?) ?? const [])
        .cast<String>();
    return _restaurantId;
  }

  // Parcours de commande du restaurant (back-office → Paramètres).
  OrderWorkflow? _workflow;

  /// Les étapes que ce restaurant tient réellement.
  ///
  /// Deux d'entre elles sont facultatives — la confirmation en salle et
  /// l'étape « Prête ». Le cycle en base ne change pas pour autant : quand une
  /// étape est retirée, l'application l'ENCHAÎNE au lieu de l'omettre
  /// (cf. supabase/parcours-commande.sql).
  ///
  /// Lecture tolérante : tant que le patch n'est pas joué, les colonnes
  /// n'existent pas et tout le monde garde le parcours complet.
  Future<OrderWorkflow> workflow() async {
    if (_workflow != null) return _workflow!;
    final rid = await restaurantId();
    if (rid == null) return OrderWorkflow.full;
    try {
      final r = await _db
          .from('restaurants')
          .select(
            'skip_server_confirmation, skip_preparing_step, skip_ready_step',
          )
          .eq('id', rid)
          .maybeSingle();
      _workflow = OrderWorkflow(
        skipConfirmation: r?['skip_server_confirmation'] == true,
        skipPreparing: r?['skip_preparing_step'] == true,
        skipReady: r?['skip_ready_step'] == true,
      );
    } catch (_) {
      // Colonnes absentes : parcours complet, comme avant.
      _workflow = OrderWorkflow.full;
    }
    return _workflow!;
  }

  void clearCache() {
    _restaurantId = null;
    _assignedTables = const [];
    _workflow = null;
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
    final rows =
        await _db
                .from('categories')
                .select('id, name, image_url')
                .eq('restaurant_id', rid)
                .eq('is_active', true)
                .order('sort_order')
            as List;
    return rows
        .map(
          (c) => MenuCategory(
            id: c['id'] as String,
            name: (c['name'] ?? '') as String,
            imageUrl: c['image_url'] as String?,
          ),
        )
        .toList();
  }

  /// Prix réellement facturé d'une ligne `products` : le prix d'offre quand il
  /// existe ET qu'il est inférieur au prix normal.
  ///
  /// Le back-office refuse déjà une « offre » plus chère, mais une écriture SQL
  /// directe ne le sait pas — et on ne facture jamais plus que le prix affiché.
  static double _prixFacture(Map<String, dynamic> p) {
    final normal = (p['price'] as num?)?.toDouble() ?? 0;
    final promo = (p['promo_price'] as num?)?.toDouble();
    return (promo != null && promo > 0 && promo < normal) ? promo : normal;
  }

  /// Les PRIX EFFECTIFS de toute la carte : produit → prix à cet instant.
  ///
  /// ── Pourquoi ce n'est plus calculé ici ────────────────────────────────
  /// Un prix se lit à quatre endroits dans ce projet : l'app client, cette
  /// application, la caisse et le passe-plat QR. Chacun qui recalculerait la
  /// règle dans son coin finirait par diverger — et la même assiette
  /// coûterait deux prix à la même table.
  ///
  /// `prix_carte` (supabase/happy-hour.sql) tranche pour tout le monde : prix
  /// carte, prix d'offre ou happy hour, le plus bas des trois. En UN appel
  /// pour toute la carte — en interroger 600 fois serait absurde.
  ///
  /// Carte vide en cas d'échec : l'appelant retombe alors sur `_prixFacture`,
  /// c'est-à-dire exactement le comportement d'avant le patch.
  Future<Map<String, double>> _prixEffectifs() async {
    final rid = await restaurantId();
    if (rid == null) return const {};
    try {
      final rows =
          await _db.rpc('prix_carte', params: {'p_restaurant': rid}) as List;
      return {
        for (final r in rows)
          (r as Map<String, dynamic>)['product_id'] as String:
              (r['prix_effectif'] as num?)?.toDouble() ?? 0,
      };
    } catch (_) {
      // Patch non joué, réseau coupé : on ne bloque pas la prise de commande.
      return const {};
    }
  }

  Future<List<MenuItem>> menuProducts(String categoryId) async {
    // Les deux LANCÉES ensemble, attendues ensuite : la liste ne dépend pas
    // des prix, et les prix ne dépendent pas de la liste. `Future.wait` ne
    // convient pas ici — les deux types n'ont pas d'ancêtre commun, et
    // l'inférence de Dart s'y perd.
    final futRows = _db
        .from('products')
        .select(
          'id, name, description, tagline, price, promo_price, image_url, gallery, ingredients',
        )
        .eq('category_id', categoryId)
        .eq('is_available', true)
        .order('sort_order');
    final futPrix = _prixEffectifs();

    final rows = await futRows as List;
    final prix = await futPrix;

    return rows
        .map(
          (p) => MenuItem(
            id: p['id'] as String,
            name: (p['name'] ?? '') as String,
            description: (p['description'] ?? p['tagline'] ?? '') as String,
            // LE PRIX QUE LA BASE FACTURERA : carte, offre ou happy hour. Le
            // convive voit la remise sur son téléphone, elle doit valoir aussi
            // quand c'est le serveur qui saisit — sinon la même assiette coûte
            // deux prix à la même table.
            price: prix[p['id'] as String] ?? _prixFacture(p),
            imageUrl: p['image_url'] as String?,
            gallery: ((p['gallery'] as List?) ?? const []).cast<String>(),
            ingredients: ((p['ingredients'] as List?) ?? const [])
                .cast<String>(),
          ),
        )
        .toList();
  }

  /// Résout des SLUGS de produits en articles facturables — le passe-plat.
  ///
  /// Le QR du convive ne porte que des références (`pizza-margherita`), jamais
  /// de prix : c'est ici que le prix est relu, en base, avec la même règle
  /// d'offre que la saisie manuelle. Un QR modifié à la main ne peut donc pas
  /// offrir un plat — au pire il demande des produits réels, que le serveur
  /// voit à l'écran avant de confirmer.
  ///
  /// Les slugs inconnus ne sont PAS ignorés : ils manquent simplement de la
  /// carte renvoyée, et l'appelant doit le dire. Une commande amputée d'un plat
  /// sans que personne le remarque est le pire résultat possible.
  Future<Map<String, MenuItem>> produitsParSlugs(List<String> slugs) async {
    final rid = await restaurantId();
    if (rid == null || slugs.isEmpty) return const {};

    final futRows = _db
        .from('products')
        .select(
          'id, slug, name, description, tagline, price, promo_price, image_url, gallery, ingredients',
        )
        .eq('restaurant_id', rid)
        .eq('is_available', true)
        .inFilter('slug', slugs.toSet().toList());
    final futPrix = _prixEffectifs();

    final rows = await futRows as List;
    final prix = await futPrix;

    final parSlug = <String, MenuItem>{};
    for (final p in rows) {
      final slug = p['slug'] as String?;
      if (slug == null) continue;
      parSlug[slug] = MenuItem(
        id: p['id'] as String,
        name: (p['name'] ?? '') as String,
        description: (p['description'] ?? p['tagline'] ?? '') as String,
        // Même arbitre que partout : le QR ne porte aucun prix, et celui-ci
        // est relu à l'instant de la validation.
        price:
            prix[p['id'] as String] ?? _prixFacture(p as Map<String, dynamic>),
        imageUrl: p['image_url'] as String?,
        gallery: ((p['gallery'] as List?) ?? const []).cast<String>(),
        ingredients: ((p['ingredients'] as List?) ?? const []).cast<String>(),
      );
    }
    return parSlug;
  }

  // -------------------------------------------------------------------------
  // RUPTURES DE STOCK — « on n'a plus de loup »
  // -------------------------------------------------------------------------
  // Celui qui APPREND la rupture, c'est le serveur : la cuisine le lui dit au
  // passe, en plein coup de feu. S'il doit trouver le patron pour qu'il ouvre
  // le back-office, le plat continue d'être vendu vingt minutes de plus — et
  // vingt minutes plus tard, ce sont trois convives à qui il faut expliquer
  // que leur plat n'existe pas.
  //
  // Le nom de l'auteur passe par le PROFIL et non par la session : c'est lui
  // qui apparaîtra dans le journal, et « le compte du restaurant » n'aide
  // personne à savoir qui a retiré le plat.

  /// Nom affiché du serveur connecté, pour le journal. Vide si indisponible —
  /// une rupture ne doit jamais échouer parce qu'on n'a pas su lire un nom.
  Future<String?> _monNom() async {
    final me = Session.serverId;
    if (me == null) return null;
    try {
      final row = await _db
          .from('profiles')
          .select('full_name')
          .eq('id', me)
          .maybeSingle();
      return (row?['full_name'] as String?)?.trim();
    } catch (_) {
      return null;
    }
  }

  /// Marque un plat en rupture (ou le remet à la carte).
  ///
  /// Renvoie `null` si tout va bien, le message d'erreur sinon.
  Future<String?> marquerRupture(
    String productId, {
    bool rupture = true,
  }) async {
    try {
      await _db.rpc(
        'marquer_rupture',
        params: {
          'p_product': productId,
          'p_rupture': rupture,
          'p_server': Session.serverId,
          'p_nom': await _monNom(),
        },
      );
      return null;
    } on PostgrestException catch (e) {
      // 42883 : le patch rupture-de-stock.sql n'est pas joué. On le NOMME —
      // « fonction inconnue » n'aide personne au comptoir.
      if (e.code == '42883') {
        return 'Les ruptures ne sont pas activées en base (patch rupture-de-stock.sql).';
      }
      return e.message;
    } catch (e) {
      return e.toString();
    }
  }

  /// Les plats retirés PAR CE GESTE, pour l'écran qui les remet.
  ///
  /// Volontairement distinct des plats désactivés depuis la fiche produit : un
  /// plat d'hiver rangé en juin n'a rien à faire dans les ruptures du soir.
  Future<List<ProduitEnRupture>> produitsEnRupture() async {
    final rid = await restaurantId();
    if (rid == null) return const [];
    try {
      final rows =
          await _db.rpc('produits_en_rupture', params: {'p_restaurant': rid})
              as List;
      return rows.map((r) {
        final m = r as Map<String, dynamic>;
        return ProduitEnRupture(
          id: m['id'] as String,
          nom: (m['nom'] ?? '') as String,
          categorie: (m['categorie'] ?? '') as String,
          depuis: DateTime.tryParse((m['depuis'] ?? '') as String? ?? ''),
          par: (m['par'] ?? '') as String,
        );
      }).toList();
    } catch (_) {
      return const [];
    }
  }

  /// Tout remettre à la carte — le geste de début de service.
  ///
  /// Renvoie le nombre de plats remis, ou `-1` en cas d'échec.
  Future<int> leverToutesRuptures() async {
    final rid = await restaurantId();
    if (rid == null) return -1;
    try {
      final n = await _db.rpc(
        'lever_toutes_ruptures',
        params: {
          'p_restaurant': rid,
          'p_server': Session.serverId,
          'p_nom': await _monNom(),
        },
      );
      return (n as num?)?.toInt() ?? 0;
    } catch (_) {
      return -1;
    }
  }

  /// Pose la CONSIGNE DU CONVIVE sur une ligne — « sans oignons », une allergie.
  ///
  /// Distincte de `note`, qui porte le type et les suppléments : la cuisine les
  /// affiche séparément, et c'est la consigne qu'il ne faut jamais rater.
  ///
  /// Sert au passe-plat : le QR du convive transporte ses consignes, et sans
  /// cette écriture elles se perdraient entre son téléphone et la cuisine.
  ///
  /// ⚠️ ÉCHEC SILENCIEUX ASSUMÉ : `client_note` n'existe que si le patch
  /// order-item-client-note.sql a été joué. Faire échouer toute la prise de
  /// commande pour une consigne facultative serait pire — le serveur, lui, a la
  /// commande sous les yeux et peut la transmettre de vive voix.
  Future<void> poserConsigneClient(
    String orderId, {
    required String productId,
    required String note,
    required String consigne,
  }) async {
    final valeur = consigne.trim();
    if (valeur.isEmpty) return;
    try {
      final rows = await _db
          .from('order_items')
          .select('id, note')
          .eq('order_id', orderId)
          .eq('product_id', productId);
      final cible = note.trim();
      final ids = rows
          .where((r) => ((r['note'] ?? '') as String).trim() == cible)
          .map<String>((r) => r['id'] as String)
          .toList();
      if (ids.isEmpty) return;
      await _db
          .from('order_items')
          .update({'client_note': valeur})
          .inFilter('id', ids);
    } catch (_) {
      // Colonne absente : on continue. La commande est déjà enregistrée.
    }
  }

  /// Fixe la quantité d'UN produit sur la commande. `qty <= 0` le retire.
  ///
  /// Le serveur saisit produit par produit, en appuyant sur + et − : il n'y a
  /// plus d'étape « Ajouter la sélection », donc chaque appui doit être une
  /// écriture complète et idempotente. La quantité est ABSOLUE (et non un
  /// incrément) : deux appuis rapides ne peuvent pas se dédoubler.
  ///
  /// Les lignes en double pour un même produit (commande passée par le client,
  /// puis complétée par le serveur) sont consolidées en une seule.
  ///
  /// [note] désigne LA LIGNE visée : celle qui porte exactement cette note.
  /// Vide (le cas courant), c'est la ligne sans consigne. Ce paramètre existe
  /// parce que le serveur peut désormais écrire une note sur un produit
  /// ([setOrderItemNote]) : sans lui, le + suivant ne retrouverait plus « sa »
  /// ligne et en créerait une seconde, en double.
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
      // Pas de filtre sur `item_status` : la colonne n'existe que si le patch
      // ajouts-a-valider.sql a été appliqué.
      final rows = await _db
          .from('order_items')
          .select('id, qty, note')
          .eq('order_id', orderId)
          .eq('product_id', productId);
      // Les lignes portant une AUTRE note sont intouchables : la note porte le
      // TYPE choisi par le client (« Fraise »…) — consolider « Milkshake
      // fraise » et « Milkshake chocolat » fusionnerait deux parfums.
      final cible = note.trim();
      final ids = rows
          .where((r) => ((r['note'] ?? '') as String).trim() == cible)
          .map<String>((r) => r['id'] as String)
          .toList();

      if (qty <= 0) {
        if (ids.isNotEmpty) {
          await _db.from('order_items').delete().inFilter('id', ids);
        }
        return null;
      }

      if (ids.isEmpty) {
        await _db.from('order_items').insert({
          'order_id': orderId,
          'product_id': productId,
          'product_name': name,
          'unit_price': price,
          'image_url': image,
          'qty': qty,
          if (cible.isNotEmpty) 'note': cible,
        });
        return null;
      }

      await _db.from('order_items').update({'qty': qty}).eq('id', ids.first);
      if (ids.length > 1) {
        await _db.from('order_items').delete().inFilter('id', ids.sublist(1));
      }
      return null;
    } on PostgrestException catch (e) {
      return e.message;
    } catch (e) {
      return e.toString();
    }
  }

  /// Écrit la CONSIGNE du client sur un produit de la commande — « sans
  /// oignons », « bien cuit », « à part ». C'est le champ `note` de la ligne,
  /// celui que la cuisine et le back-office affichent déjà.
  ///
  /// La ligne visée est celle qui porte la note [from] (vide = la ligne sans
  /// consigne). On ne met JAMAIS à jour toutes les lignes du produit : si le
  /// client avait choisi un parfum (« Fraise »), l'écraser lui servirait autre
  /// chose que ce qu'il a commandé.
  ///
  /// Retourne `null` si OK — y compris quand aucune ligne ne correspond : il
  /// n'y a alors rien à annoter, ce n'est pas une erreur à montrer au serveur.
  Future<String?> setOrderItemNote(
    String orderId, {
    required String productId,
    required String from,
    required String to,
  }) async {
    try {
      final rows = await _db
          .from('order_items')
          .select('id, note')
          .eq('order_id', orderId)
          .eq('product_id', productId);
      final source = from.trim();
      final ids = rows
          .where((r) => ((r['note'] ?? '') as String).trim() == source)
          .map<String>((r) => r['id'] as String)
          .toList();
      if (ids.isEmpty) return null;

      final valeur = to.trim();
      await _db
          .from('order_items')
          .update({'note': valeur.isEmpty ? null : valeur})
          .inFilter('id', ids);
      return null;
    } on PostgrestException catch (e) {
      return e.message;
    } catch (e) {
      return e.toString();
    }
  }

  /// Quantité ABSOLUE d'une LIGNE précise du panier (par id `order_items`),
  /// 0 = suppression de la ligne.
  ///
  /// Contrairement à [setOrderItemQty], rien n'est consolidé : une ligne avec
  /// note (type ou suppléments choisis par le client) reste distincte des
  /// autres lignes du même produit.
  Future<String?> setOrderLineQty(String itemId, int qty) async {
    try {
      if (qty <= 0) {
        await _db.from('order_items').delete().eq('id', itemId);
      } else {
        await _db.from('order_items').update({'qty': qty}).eq('id', itemId);
      }
      return null;
    } on PostgrestException catch (e) {
      return e.message;
    } catch (e) {
      return e.toString();
    }
  }

  /// Ajoute des produits (snapshots) à la commande d'une table.
  /// Nécessite une policy RLS autorisant le serveur actif à insérer des
  /// order_items du restaurant (cf. migration server-add-items.sql).
  /// Retourne `null` si OK, sinon un message d'erreur.
  Future<String?> addItemsToOrder(
    String orderId,
    List<
      ({String productId, String name, double price, String? image, int qty})
    >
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
          },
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
        .select(
          'status, restaurants(id, name, cuisine, city, cover_url, accent_color)',
        )
        .eq('server_id', me);
    return rows.where((l) => l['restaurants'] != null).map<Restaurant>((l) {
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
      '*, tables(label), order_participants(*), order_items(*)';

  /// Commandes du restaurant, restreintes aux TABLES ASSIGNÉES au serveur.
  ///
  /// `assigned_tables` vide = aucune restriction (le serveur couvre toute la
  /// salle). Plusieurs serveurs peuvent se voir assigner LA MÊME table : le
  /// filtre est une simple appartenance, jamais une exclusivité.
  Future<List<Order>> fetchOrders() async {
    final rid = await restaurantId();
    if (rid == null) return [];
    var query = _db
        .from('orders')
        .select(_orderSelect)
        .eq('restaurant_id', rid)
        // `selection`  : panier encore en cours côté client, rien à servir.
        // `cancelled`  : commande abandonnée — elle n'a aucun article, donc
        //                s'affichait à « 0.00 DT » et polluait la salle.
        .neq('status', 'selection')
        .neq('status', 'cancelled');
    if (_assignedTables.isNotEmpty) {
      query = query.inFilter('table_id', _assignedTables);
    }
    final rows = await query.order('created_at', ascending: false);
    // Filet supplémentaire : une commande SANS article n'a rien à faire dans
    // le plan de salle (création interrompue, incident réseau…).
    return rows.map<Order>(_mapOrder).where((o) => o.itemCount > 0).toList();
  }

  /// Compteurs pour l'écran Stats (activité du restaurant du serveur).
  Future<({int today, int week, int total, int served, int inProgress})>
  orderStats() async {
    final orders = await fetchOrders();
    final now = DateTime.now();
    final startOfWeek = DateTime(
      now.year,
      now.month,
      now.day,
    ).subtract(Duration(days: now.weekday - 1));
    bool isToday(DateTime d) =>
        d.year == now.year && d.month == now.month && d.day == now.day;
    final served = orders
        .where(
          (o) => o.status == OrderStatus.served || o.status == OrderStatus.paid,
        )
        .length;
    final inProgress = orders
        .where(
          (o) =>
              o.status == OrderStatus.pendingConfirmation ||
              o.status == OrderStatus.confirmed ||
              o.status == OrderStatus.preparing,
        )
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
    final row = await _db
        .from('orders')
        .select(_orderSelect)
        .eq('id', id)
        .maybeSingle();
    return row == null ? null : _mapOrder(row);
  }

  /// Décide du sort des AJOUTS DU CLIENT en attente sur une commande déjà
  /// confirmée (item_status 'pending', patch supabase/ajouts-a-valider.sql).
  ///
  /// Accepter : les articles rejoignent la commande — même état, même
  /// addition. Refuser : ils sont marqués 'rejected' avec le motif ; dans les
  /// deux cas un trigger SQL notifie le client (push compris), avec la CAUSE
  /// en cas de refus.
  Future<void> decidePendingAdditions(
    String orderId, {
    required bool accept,
    String? reason,
  }) async {
    await _db
        .from('order_items')
        .update(
          accept
              ? {'item_status': 'accepted'}
              : {'item_status': 'rejected', 'reject_reason': reason},
        )
        .eq('order_id', orderId)
        .eq('item_status', 'pending');
  }

  /// Commandes EN COURS d'une table, de la plus récente à la plus ancienne.
  /// Alimente l'écran « commandes de la table ».
  ///
  /// `onlyOpen` (défaut) écarte tout ce qui est clos — payé et annulé. Devant
  /// la table, le serveur a besoin de ce qu'il lui reste à faire ; les
  /// commandes des services précédents s'accumulaient au-dessus et repoussaient
  /// l'addition en cours hors de l'écran. L'historique complet reste
  /// consultable depuis le profil (`tableHistory`).
  Future<List<Order>> ordersForTable(
    String tableId, {
    bool onlyOpen = true,
  }) async {
    var query = _db
        .from('orders')
        .select(_orderSelect)
        .eq('table_id', tableId)
        // Ni les paniers en cours du client, ni les commandes annulées
        // (sans article, elles s'affichaient à « 0.00 DT »).
        .neq('status', 'selection')
        .neq('status', 'cancelled');
    if (onlyOpen) query = query.neq('status', 'paid');
    final rows = await query.order('created_at', ascending: false);
    return rows.map<Order>(_mapOrder).where((o) => o.itemCount > 0).toList();
  }

  /// Flux temps réel des commandes EN COURS d'une table.
  Stream<List<Order>> tableOrdersStream(String tableId) =>
      _liveStream(() => ordersForTable(tableId));

  /// Historique des tables servies : une ligne par table, agrégée sur ses
  /// commandes CLOSES (payées).
  ///
  /// C'est le pendant de l'écran table, qui ne montre plus que le service en
  /// cours. Restreint aux tables assignées, comme le plan de salle.
  ///
  /// `since` borne la période. Le filtre est posé DANS la requête, pas sur le
  /// résultat : sinon les totaux affichés (« 3 commandes · 96 DT ») resteraient
  /// ceux de tout l'historique alors que l'écran annonce « 7 derniers jours ».
  Future<List<TableHistoryEntry>> tableHistory({DateTime? since}) async {
    final rid = await restaurantId();
    if (rid == null) return [];
    var query = _db
        .from('orders')
        .select(_orderSelect)
        .eq('restaurant_id', rid)
        .eq('status', 'paid');
    if (since != null) {
      query = query.gte('created_at', since.toUtc().toIso8601String());
    }
    if (_assignedTables.isNotEmpty) {
      query = query.inFilter('table_id', _assignedTables);
    }
    // 300 : de quoi couvrir plusieurs semaines de service sans rapatrier
    // l'intégralité de l'historique du restaurant sur un téléphone.
    final rows = await query.order('created_at', ascending: false).limit(300);

    final byTable = <String, TableHistoryEntry>{};
    for (final row in rows) {
      final o = _mapOrder(row);
      if (o.itemCount == 0) continue;
      final id = o._tableId ?? '';
      if (id.isEmpty) continue;
      final prev = byTable[id];
      byTable[id] = TableHistoryEntry(
        tableId: id,
        label: o.tableLabel,
        orders: (prev?.orders ?? 0) + 1,
        total: (prev?.total ?? 0) + o.subtotal,
        // Les lignes arrivent déjà de la plus récente à la plus ancienne : la
        // première vue pour une table est sa dernière commande.
        lastAt: prev?.lastAt ?? o.placedAt,
      );
    }

    final list = byTable.values.toList()
      ..sort((a, b) => b.lastAt.compareTo(a.lastAt));
    return list;
  }

  /// Ouvre une commande POUR une table, à l'initiative du serveur.
  ///
  /// Cas réel : le client commande de vive voix, ou n'a pas scanné le QR. Le
  /// serveur saisit alors la commande à sa place.
  ///
  /// Créée en `pending_confirmation` (jamais directement en cuisine) : le
  /// serveur devra la confirmer explicitement, comme n'importe quelle commande
  /// venue de l'App Client. C'est aussi le statut qui autorise l'ajout
  /// d'articles par le serveur.
  ///
  /// Nécessite la policy de `supabase/server-creates-order.sql`.
  /// Retourne l'id de la commande créée.
  /// Commandes ouvertes par CE serveur depuis cet appareil.
  ///
  /// Elles passent par `pending_confirmation` le temps de la saisie : sans ce
  /// repère, l'alerte « nouvelle commande » se déclencherait sur la commande
  /// que le serveur est en train de saisir lui-même.
  final Set<String> _selfCreatedOrders = {};

  bool isSelfCreated(String orderId) => _selfCreatedOrders.contains(orderId);

  Future<String> createOrderForTable(String tableId, {int guests = 1}) async {
    final me = Session.serverId;
    if (me == null) throw Exception('Session expirée — reconnectez-vous.');
    final rid = await restaurantId();
    if (rid == null) throw Exception('Aucun restaurant actif pour ce compte.');

    final row = await _db
        .from('orders')
        .insert({
          'restaurant_id': rid,
          'table_id': tableId,
          'server_id': me,
          'created_by': me,
          'status': 'pending_confirmation',
          'guest_count': guests < 1 ? 1 : guests,
          'submitted_at': DateTime.now().toUtc().toIso8601String(),
        })
        .select('id')
        .single();

    final id = row['id'] as String;
    _selfCreatedOrders.add(id);
    return id;
  }

  // ---------------------------------------------------------------------------
  // PERFORMANCE (écran Stats) — chiffres réels du serveur connecté
  // ---------------------------------------------------------------------------

  /// Revenu encaissé sur les commandes servies par CE serveur.
  ///
  /// - [total]   : somme des commandes payées sur les [days] derniers jours ;
  /// - [changePct] : évolution vs la période précédente de même durée ;
  /// - [bars]    : montant encaissé par jour (du plus ancien au plus récent),
  ///               normalisé pour l'histogramme.
  Future<RevenueStats> revenueStats({int days = 7}) async {
    final me = Session.serverId;
    if (me == null) return RevenueStats.empty(days);

    final now = DateTime.now();
    final startCurrent = DateTime(
      now.year,
      now.month,
      now.day,
    ).subtract(Duration(days: days - 1));
    final startPrevious = startCurrent.subtract(Duration(days: days));

    // On remonte les 2 périodes en une requête, puis on ventile côté client.
    final rows = await _db
        .from('orders')
        .select('total_amount, paid_at, created_at')
        .eq('server_id', me)
        .eq('status', 'paid')
        .gte('paid_at', startPrevious.toUtc().toIso8601String());

    double current = 0;
    double previous = 0;
    final perDay = List<double>.filled(days, 0);

    for (final r in rows) {
      final paid = DateTime.tryParse(
        (r['paid_at'] ?? r['created_at']) as String? ?? '',
      )?.toLocal();
      if (paid == null) continue;
      final amount = (r['total_amount'] as num?)?.toDouble() ?? 0;
      final day = DateTime(paid.year, paid.month, paid.day);

      if (!day.isBefore(startCurrent)) {
        current += amount;
        final i = day.difference(startCurrent).inDays;
        if (i >= 0 && i < days) perDay[i] += amount;
      } else if (!day.isBefore(startPrevious)) {
        previous += amount;
      }
    }

    final changePct = previous == 0
        ? (current > 0 ? 100.0 : 0.0)
        : ((current - previous) / previous) * 100;

    return RevenueStats(
      total: current,
      changePct: changePct,
      perDay: perDay,
      days: days,
    );
  }

  /// Flux temps réel des commandes du restaurant.
  Stream<List<Order>> ordersStream() => _liveStream(fetchOrders);

  /// Flux temps réel du plan de salle (occupation dérivée des commandes).
  Stream<List<TableModel>> tablesStream() => _liveStream(tables);

  /// Flux temps réel d'UNE commande (écran de détail) : le statut suit les
  /// avancements faits ailleurs — back-office, autre serveur, paiement du
  /// client — sans que le serveur ait à quitter l'écran.
  Stream<Order?> orderDetailStream(String orderId) =>
      _liveStream(() => orderDetail(orderId));

  /// Rechargements en attente de chaque flux live actuellement écouté.
  ///
  /// Le websocket Realtime peut tomber sans prévenir — wifi du restaurant,
  /// téléphone en veille, tunnel. L'écran affiche alors des données figées sans
  /// que le serveur le sache. [refreshAll] lui rend la main.
  final Set<Future<void> Function()> _liveReloaders = {};

  /// Recharge immédiatement tous les flux live (geste « tirer pour
  /// rafraîchir »). Le cache restaurant/tables assignées est vidé au passage :
  /// une réaffectation de salle par le back-office est ainsi prise en compte.
  ///
  /// Le Future ne se termine qu'une fois les flux republiés — l'indicateur de
  /// rafraîchissement reste donc affiché pendant la durée réelle du travail.
  Future<void> refreshAll() async {
    clearCache();
    await Future.wait(_liveReloaders.map((reload) => reload()));
  }

  /// Rejoue [fetch] au démarrage puis à chaque changement Realtime sur les
  /// commandes du restaurant (`orders` / `order_items`).
  Stream<T> _liveStream<T>(Future<T> Function() fetch) {
    late final StreamController<T> ctrl;
    RealtimeChannel? channel;
    Timer? poll;

    Future<void> push() async {
      try {
        if (!ctrl.isClosed) ctrl.add(await fetch());
      } catch (_) {
        /* transitoire — on garde la dernière valeur */
      }
    }

    ctrl = StreamController<T>(
      onListen: () async {
        _liveReloaders.add(push);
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
        // Filet de sécurité : le websocket Realtime peut tomber sans signal
        // (veille, wifi de salle) et laisser l'écran figé. Un rechargement
        // périodique garantit que plan de salle, commandes et détail restent
        // à jour même sans événement reçu.
        poll = Timer.periodic(const Duration(seconds: 20), (_) => push());
      },
      onCancel: () async {
        _liveReloaders.remove(push);
        poll?.cancel();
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

  /// Fait avancer une commande JUSQU'À [to], en franchissant une par une les
  /// étapes que le restaurant a retirées de son parcours.
  ///
  /// Une écriture par étape, et non un saut : `enforce_order_transition` refuse
  /// les sauts, et chaque horodatage (`preparing_at`, `served_at`) reste
  /// renseigné — les temps moyens du dashboard restent comparables d'un
  /// restaurant à l'autre.
  Future<void> advanceOrderTo(
    String id,
    OrderStatus from,
    OrderStatus to,
  ) async {
    final i = kOrderStages.indexOf(from);
    final j = kOrderStages.indexOf(to);
    if (i < 0 || j <= i) return; // déjà passée, ou transition illégale
    for (final etape in kOrderStages.sublist(i + 1, j + 1)) {
      await advanceOrder(id, etape);
    }
  }

  /// Motifs d'annulation côté salle. Ils remplissent `orders.cancel_reason`,
  /// exploité par les statistiques du back-office — d'où une liste fermée.
  static const cancelReasons = [
    'Erreur de saisie',
    'Client parti',
    'Produit indisponible',
    'Demande du client',
    'Autre motif',
  ];

  /// Annule une commande à n'importe quelle étape non encaissée.
  ///
  /// `cancelled_by` doit partir dans le MÊME update que `status` : le trigger
  /// `notify_order_cancelled` s'en sert pour ne pas notifier l'auteur de
  /// l'annulation, et il ne voit que la ligne telle qu'elle est écrite.
  Future<void> cancelOrder(String id, String reason) async {
    await _db
        .from('orders')
        .update({
          'status': 'cancelled',
          'cancelled_by': Session.serverId,
          'cancel_reason': reason,
        })
        .eq('id', id);
  }

  // ---------------------------------------------------------------------------
  // TABLES (plan de salle : occupation dérivée des commandes actives)
  // ---------------------------------------------------------------------------
  Future<List<TableModel>> tables() async {
    final rid = await restaurantId();
    if (rid == null) return [];
    final results = await Future.wait<dynamic>([
      _db
          .from('tables')
          .select('id, label')
          .eq('restaurant_id', rid)
          .order('label'),
      fetchOrders(),
    ]);
    var tableRows = results[0] as List;
    final orders = results[1] as List<Order>;

    // Ne garder que les tables assignées au serveur (si le back-office en a défini).
    if (_assignedTables.isNotEmpty) {
      final allowed = _assignedTables.toSet();
      tableRows = tableRows.where((t) => allowed.contains(t['id'])).toList();
    }

    // Dernière commande active par table — et nombre TOTAL d'articles en
    // cours sur la table (toutes commandes actives confondues), affiché sur
    // la vignette du plan de salle.
    final activeByTable = <String, Order>{};
    final itemsByTable = <String, int>{};
    for (final o in orders) {
      if (o.status == OrderStatus.paid || o.status == OrderStatus.cancelled) {
        continue;
      }
      final tid = o._tableId ?? '';
      activeByTable.putIfAbsent(tid, () => o);
      itemsByTable[tid] = (itemsByTable[tid] ?? 0) + o.itemCount;
    }

    return tableRows.map<TableModel>((t) {
      final id = t['id'] as String;
      final o = activeByTable[id];
      final status = switch (o?.status) {
        null => TableStatus.free,
        OrderStatus.served => TableStatus.awaitingPayment,
        OrderStatus.pendingConfirmation ||
        OrderStatus.confirmed ||
        OrderStatus.preparing => TableStatus.ordering,
        _ => TableStatus.seated,
      };
      return TableModel(
        id: id,
        label: (t['label'] ?? '') as String,
        guests: o == null ? 0 : o.seatCount,
        status: status,
        activeOrderId: o?.id,
        itemsCount: itemsByTable[id] ?? 0,
      );
    }).toList();
  }

  // ---------------------------------------------------------------------------
  // VÉRIFICATION D'IDENTITÉ (contrôlée par l'équipe Guesto / superadmin)
  // ---------------------------------------------------------------------------

  /// État de vérification du compte courant.
  /// `code` n'est renseigné qu'une fois l'identité `verified`.
  Future<ServerVerification> myVerification() async {
    final me = Session.serverId;
    if (me == null) return const ServerVerification.none();
    final row = await _db
        .from('servers')
        .select(
          'unique_server_id, verification_status, id_number_hash, id_card_url, id_card_back_url, selfie_url',
        )
        .eq('id', me)
        .maybeSingle();
    if (row == null) return const ServerVerification.none();

    final status = switch (row['verification_status']) {
      'verified' => VerificationStatus.verified,
      'rejected' => VerificationStatus.rejected,
      _ => VerificationStatus.pending,
    };
    return ServerVerification(
      exists: true,
      status: status,
      code: (row['unique_server_id'] ?? '') as String,
      cin: (row['id_number_hash'] ?? '') as String,
      hasRecto: row['id_card_url'] != null,
      hasVerso: row['id_card_back_url'] != null,
      hasSelfie: row['selfie_url'] != null,
    );
  }

  /// Flux de l'état de vérification : l'écran d'attente bascule tout seul dès
  /// que l'équipe Guesto approuve ou refuse.
  ///
  /// ⚠️ On n'utilise PAS `.stream()` sur `servers` : cette table n'est pas dans
  /// la publication `supabase_realtime` (cf. schema.sql), donc le flux
  /// n'émettrait jamais et l'écran resterait bloqué sur son indicateur de
  /// chargement. On émet donc une première valeur immédiatement, puis on
  /// interroge la fiche à intervalle régulier — robuste quelle que soit la
  /// configuration Realtime du projet.
  Stream<ServerVerification> verificationStream({
    Duration every = const Duration(seconds: 6),
  }) async* {
    yield await _safeVerification();
    while (true) {
      await Future<void>.delayed(every);
      final v = await _safeVerification();
      yield v;
      // Décision rendue : plus rien à surveiller.
      if (v.isVerified) return;
    }
  }

  /// `myVerification()` qui ne jette jamais (réseau coupé, RLS…) : l'écran
  /// d'attente doit toujours pouvoir s'afficher.
  Future<ServerVerification> _safeVerification() async {
    try {
      return await myVerification();
    } catch (_) {
      return const ServerVerification.none();
    }
  }

  /// Envoie une pièce dans le bucket privé `id-cards`.
  /// Le chemin DOIT commencer par l'uuid du serveur : la policy storage
  /// « id-cards : serveur upload dans son dossier » l'exige.
  /// [kind] ∈ {recto, verso, selfie}. Retourne le chemin stocké.
  Future<String> uploadIdDocument({
    required String kind,
    required Uint8List bytes,
    String extension = 'jpg',
  }) async {
    final me = Session.serverId;
    if (me == null) throw Exception('Session expirée — reconnectez-vous.');
    final path = '$me/$kind.$extension';
    await _db.storage
        .from('id-cards')
        .uploadBinary(
          path,
          bytes,
          fileOptions: const FileOptions(upsert: true),
        );
    return path;
  }

  /// Remplace la photo de profil du serveur.
  ///
  /// Par défaut, cette photo est le SELFIE de la vérification d'identité
  /// (trigger `sync_server_avatar`, cf. supabase/server-avatar.sql). Le serveur
  /// peut la changer ici : le selfie sert à prouver son identité, pas
  /// forcément à le représenter auprès des clients.
  ///
  /// Bucket `avatars` (public) et non `id-cards` (privé) : cette photo
  /// s'affiche dans le back-office, sur son CV public et sur les avis.
  ///
  /// Le nom de fichier est horodaté — un chemin fixe serait resservi depuis le
  /// cache et l'ancienne photo resterait affichée après le changement.
  Future<String> updateMyAvatar({
    required Uint8List bytes,
    String extension = 'jpg',
  }) async {
    final me = Session.serverId;
    if (me == null) throw Exception('Session expirée — reconnectez-vous.');

    final path =
        '$me/avatar-${DateTime.now().millisecondsSinceEpoch}.$extension';
    await _db.storage
        .from('avatars')
        .uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(
            upsert: true,
            contentType: extension == 'png' ? 'image/png' : 'image/jpeg',
          ),
        );

    final url = _db.storage.from('avatars').getPublicUrl(path);
    await _db.from('profiles').update({'avatar_url': url}).eq('id', me);
    return url;
  }

  /// Enregistre les documents sur la fiche serveur et (re)met la demande en
  /// attente de contrôle par l'équipe Guesto. Le statut lui-même n'est
  /// modifiable que par l'admin (trigger guard_server_verification) — on ne le
  /// repositionne à 'pending' que lors d'un renvoi après refus, ce que la base
  /// autorise puisque c'est l'admin qui l'avait passé à 'rejected'.
  Future<void> submitVerification({
    required String rectoPath,
    required String versoPath,
    required String selfiePath,
  }) async {
    final me = Session.serverId;
    if (me == null) throw Exception('Session expirée — reconnectez-vous.');
    await _db
        .from('servers')
        .update({
          'id_card_url': rectoPath,
          'id_card_back_url': versoPath,
          'selfie_url': selfiePath,
          'submitted_at': DateTime.now().toUtc().toIso8601String(),
        })
        .eq('id', me);
  }

  // ---------------------------------------------------------------------------
  // PROFIL SERVEUR + CV
  // ---------------------------------------------------------------------------
  Future<ServerProfile> myProfile() async {
    final me = Session.serverId!;
    final results = await Future.wait<dynamic>([
      _db
          .from('profiles')
          .select('full_name, email, phone, avatar_url')
          .eq('id', me)
          .maybeSingle(),
      _db
          .from('servers')
          .select(
            'unique_server_id, verification_status, bio, years_experience',
          )
          .eq('id', me)
          .maybeSingle(),
      _db
          .from('ratings')
          .select('rating')
          .eq('server_id', me)
          .eq('target', 'server'),
      _db
          .from('orders')
          .select('id')
          .eq('server_id', me)
          .inFilter('status', ['served', 'paid'])
          .count(CountOption.exact),
    ]);
    final p = (results[0] as Map?) ?? const {};
    final s = (results[1] as Map?) ?? const {};
    final ratings = (results[2] as List)
        .map((r) => (r['rating'] as num).toDouble())
        .toList();
    final served = (results[3] as PostgrestResponse).count;

    final avg = ratings.isEmpty
        ? 0.0
        : ratings.reduce((a, b) => a + b) / ratings.length;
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
    final rows = await _db
        .from('points_transactions')
        .select('points')
        .eq('profile_id', me);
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
        .select('kind, title, body, is_read, created_at, meta')
        .eq('profile_id', me)
        .order('created_at', ascending: false)
        .limit(40);
    return rows.map<AppNotification>((n) {
      // `meta` porte order_id/table_id pour les alertes de commande
      // (cf. supabase/order-notifications.sql).
      final meta = (n['meta'] as Map?) ?? const {};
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
        orderId: meta['order_id'] as String?,
        threadId: meta['thread_id'] as String?,
        // Fil support serveur ↔ équipe Guesto (support-chat-server.sql).
        isSupport: meta['audience'] == 'server',
      );
    }).toList();
  }

  /// Flux BRUT des notifications (lignes complètes : id, kind, title…) —
  /// alimente les jingles « un son par type d'événement »
  /// (cf. notification_sounds.dart), qui ont besoin de repérer chaque
  /// NOUVELLE ligne par son id.
  Stream<List<Map<String, dynamic>>> notificationRowsStream() {
    final me = Session.serverId;
    if (me == null) return Stream.value(const []);
    return _db
        .from('notifications')
        .stream(primaryKey: ['id'])
        .eq('profile_id', me);
  }

  /// Flux temps réel des notifications du serveur (la table `notifications`
  /// est publiée en Realtime — cf. schema.sql).
  Stream<List<AppNotification>> notificationsStream() {
    final me = Session.serverId;
    if (me == null) return Stream.value(const <AppNotification>[]);
    return _db
        .from('notifications')
        .stream(primaryKey: ['id'])
        .eq('profile_id', me)
        .asyncMap((_) => notifications());
  }

  Future<void> markAllNotificationsRead() async {
    final me = Session.serverId!;
    await _db
        .from('notifications')
        .update({'is_read': true})
        .eq('profile_id', me)
        .eq('is_read', false);
  }

  // ---------------------------------------------------------------------------
  // INVITATIONS (liens en attente)
  // ---------------------------------------------------------------------------
  Future<List<Invitation>> pendingInvitations() async {
    final me = Session.serverId!;
    final rows = await _db
        .from('server_restaurant_links')
        .select(
          'id, created_at, assigned_tables, restaurants(name, city, cover_url, accent_color)',
        )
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
    await _db
        .from('server_restaurant_links')
        .update({
          'status': accept ? 'active' : 'declined',
          'responded_at': DateTime.now().toUtc().toIso8601String(),
        })
        .eq('id', linkId);
    clearCache();
  }

  // ---------------------------------------------------------------------------
  // CHAT
  // ---------------------------------------------------------------------------
  Future<List<ChatThread>> chatThreads() async {
    final me = Session.serverId!;
    final rid = await restaurantId();
    if (rid == null) return const [];
    // Fils qui me sont attribués ET fils ENCORE SANS SERVEUR de mes tables :
    // un fil est créé sans destinataire tant qu'aucun serveur n'est nommé, et
    // le filtrer sur `server_id = moi` faisait disparaître ces messages alors
    // que la notification, elle, arrivait bien. La RLS reste l'arbitre (cf.
    // supabase/chat-unassigned-threads.sql) : elle ne laisse passer que les
    // tables dont j'ai la charge.
    final rows = await _db
        .from('chat_threads')
        .select(
          'id, server_id, tables(label), chat_messages(body, sender_id, created_at, read_at)',
        )
        .or('server_id.eq.$me,server_id.is.null')
        .eq('restaurant_id', rid)
        .order('created_at', ascending: false);
    return rows.map<ChatThread>((t) {
      final tbl = (t['tables'] as Map?) ?? const {};
      final label = (tbl['label'] ?? '—') as String;
      final msgs =
          ((t['chat_messages'] as List?) ?? const []).cast<Map>().toList()
            ..sort(
              (a, b) => (a['created_at'] as String).compareTo(
                b['created_at'] as String,
              ),
            );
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
        timeAgo: _clock(
          DateTime.tryParse(last?['created_at'] as String? ?? ''),
        ),
        unread: unread,
        messages: msgs
            .map(
              (m) => ChatMessage(
                text: (m['body'] ?? '') as String,
                fromMe: m['sender_id'] == me,
                time: _clock(
                  DateTime.tryParse(m['created_at'] as String? ?? ''),
                ),
              ),
            )
            .toList(),
      );
    }).toList();
  }

  /// Signal « quelque chose a bougé dans les messages ».
  ///
  /// La boîte de réception se contentait d'un `Future` chargé à l'ouverture de
  /// l'onglet : un message envoyé par un client pendant que le serveur avait
  /// l'écran sous les yeux n'apparaissait qu'après un tirer-pour-rafraîchir.
  /// Ce flux émet à chaque écriture dans `chat_messages` visible par ce
  /// serveur (la RLS filtre) — à charge de l'écran de recharger la liste.
  Stream<List<Map<String, dynamic>>> chatFeed() =>
      _db.from('chat_messages').stream(primaryKey: ['id']);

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
        .map(
          (rows) => rows
              .map(
                (m) => ChatMessage(
                  text: (m['body'] ?? '') as String,
                  fromMe: m['sender_id'] == me,
                  time: _clock(
                    DateTime.tryParse(m['created_at'] as String? ?? ''),
                  ),
                ),
              )
              .toList(),
        );
  }

  /// Ouvre (ou reprend) le fil de discussion avec le client d'une table, à
  /// l'initiative du SERVEUR — prévenir d'un retard, d'une rupture, annoncer
  /// son arrivée.
  ///
  /// Passe par `server_open_thread` (supabase/server-starts-chat.sql) : la RLS
  /// n'autorise que le client à créer un fil, et le serveur n'a pas le droit de
  /// lire `orders.created_by` pour savoir à qui s'adresser.
  ///
  /// Lève une exception si la table n'a aucun client identifié (personne n'a
  /// commandé depuis son téléphone).
  Future<String> openThreadForTable(String tableId) async {
    final id = await _db.rpc(
      'server_open_thread',
      params: {'p_table': tableId},
    );
    return id as String;
  }

  Future<void> sendMessage(String threadId, String body) async {
    final me = Session.serverId!;
    await _db.from('chat_messages').insert({
      'thread_id': threadId,
      'sender_id': me,
      'body': body,
    });
    // Répondre, c'est prendre le fil en charge : sans cela il resterait
    // orphelin (`server_id` null) et le client ne saurait pas qui lui parle.
    // Best-effort — un fil déjà attribué à un collègue n'est pas volé (la RLS
    // refuse l'update, l'erreur est sans conséquence pour l'envoi).
    try {
      await _db
          .from('chat_threads')
          .update({'server_id': me})
          .eq('id', threadId)
          .isFilter('server_id', null);
    } catch (_) {
      /* fil déjà pris en charge — rien à faire */
    }
  }

  // ---------------------------------------------------------------------------
  // SUPPORT GUESTO (fil serveur ↔ équipe Guesto — table support_messages,
  // patch supabase/support-chat-server.sql ; le superadmin répond depuis
  // /superadmin/messages)
  // ---------------------------------------------------------------------------

  /// Flux temps réel du fil support de CE serveur, en ordre chronologique.
  ///
  /// La RLS ne montre déjà que les lignes `server_id = auth.uid()` ; le filtre
  /// explicite évite quand même de réveiller l'écran pour les fils des autres.
  Stream<List<ChatMessage>> supportStream() {
    final me = Session.serverId;
    return _db
        .from('support_messages')
        .stream(primaryKey: ['id'])
        .eq('server_id', me ?? '')
        // ⚠️ .order() sur un stream Realtime supabase_flutter trie DESCENDANT
        // par défaut — on force ascendant pour l'ordre chronologique du chat.
        .order('created_at', ascending: true)
        .map(
          (rows) => rows
              .map(
                (m) => ChatMessage(
                  text: (m['body'] ?? '') as String,
                  // `sender_role` figé à l'écriture : reste juste même si le
                  // compte admin qui a répondu disparaît.
                  fromMe: m['sender_role'] == 'server',
                  time: _clock(
                    DateTime.tryParse(m['created_at'] as String? ?? ''),
                  ),
                ),
              )
              .toList(),
        );
  }

  /// Envoie un message à l'équipe Guesto. Retourne `null` si OK, sinon un
  /// message d'erreur (table absente = patch support-chat-server.sql pas joué).
  Future<String?> sendSupportMessage(String body) async {
    final me = Session.serverId;
    final text = body.trim();
    if (me == null || text.isEmpty) return null;
    try {
      await _db.from('support_messages').insert({
        'server_id': me,
        'sender_id': me,
        'sender_role': 'server',
        'body': text,
      });
      return null;
    } on PostgrestException catch (e) {
      return e.message;
    } catch (e) {
      return e.toString();
    }
  }

  // ---------------------------------------------------------------------------
  // MAPPING
  // ---------------------------------------------------------------------------
  Order _mapOrder(Map<String, dynamic> row) {
    final tbl = (row['tables'] as Map?) ?? const {};
    final parts = ((row['order_participants'] as List?) ?? const [])
        .cast<Map>();
    final items = ((row['order_items'] as List?) ?? const []).cast<Map>();

    // Libellé de chaque convive (participant_id -> nom affiché).
    //
    // Un convive SANS COMPTE reste anonyme, quel que soit le nom qu'il a pu se
    // donner dans son application : rien ne le vérifie, et l'afficher au
    // serveur laisserait croire à une identité établie.
    //
    // À plusieurs anonymes autour de la même table, on les NUMÉROTE : les
    // articles sont regroupés par nom d'affichage, deux « client_anonyme »
    // identiques fusionneraient deux personnes en une seule ligne.
    bool isGuestOf(Map p) => (p['is_guest'] ?? false) as bool;
    final anonTotal = parts.where(isGuestOf).length;
    var anonSeen = 0;

    final nameById = <String, String>{};
    for (final p in parts) {
      String label;
      if (isGuestOf(p)) {
        anonSeen++;
        label = anonTotal > 1 ? 'client_anonyme $anonSeen' : 'client_anonyme';
      } else {
        final given = (p['display_name'] as String?)?.trim();
        label = (given == null || given.isEmpty) ? 'Client' : given;
      }
      nameById[p['id'] as String] = label;
    }

    final participants = parts
        .map(
          (p) => Participant(
            name: nameById[p['id'] as String]!,
            isGuest: isGuestOf(p),
          ),
        )
        .toList();

    // Nom de secours pour les articles non rattachés à un convive : commande
    // saisie par le serveur lui-même, ou passée avant que l'App Client ne crée
    // un `order_participants`. Personne d'identifié derrière l'article, donc
    // aucune identité affichée.
    const orphanName = 'client_anonyme';
    final mappedItems = items.map((i) {
      final pid = i['participant_id'] as String?;
      return OrderItem(
        id: (i['id'] ?? '') as String,
        productId: (i['product_id'] ?? '') as String,
        name: (i['product_name'] ?? '') as String,
        qty: (i['qty'] ?? 1) as int,
        price: (i['unit_price'] as num?)?.toDouble() ?? 0,
        image: (i['image_url'] ?? '') as String,
        dinerName: (pid != null ? nameById[pid] : null) ?? orphanName,
        note: i['note'] as String?,
        // Absent tant que le patch order-item-client-note.sql n'est pas joué
        // (le select est `order_items(*)`) → pas de consigne.
        clientNote: (i['client_note'] ?? '') as String,
        // Absent tant que le patch ajouts-a-valider.sql n'est pas appliqué
        // (le select est `order_items(*)`) → article normal.
        itemStatus: (i['item_status'] as String?) ?? 'accepted',
      );
    }).toList();

    // Si des articles ne correspondent à aucun convive listé, on ajoute
    // un convive « Client » pour qu'ils s'affichent (sinon liste vide).
    final hasOrphanItems = mappedItems.any(
      (it) => !participants.any((p) => p.name == it.dinerName),
    );
    if (hasOrphanItems) {
      participants.add(const Participant(name: orphanName, isGuest: true));
    }

    final placed =
        DateTime.tryParse(
          (row['submitted_at'] ?? row['created_at']) as String? ?? '',
        ) ??
        DateTime.now();

    return Order(
        id: row['id'] as String,
        number: (row['order_number'] ?? 0) as int,
        note: (row['note'] ?? '') as String,
        contactPhone: (row['contact_phone'] ?? '') as String,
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
      )
      .._tableId = tbl.isEmpty
          ? row['table_id'] as String?
          : row['table_id'] as String?;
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

/// Revenu généré par le serveur sur une période (écran Performance).
class RevenueStats {
  /// Total encaissé sur la période, en TND.
  final double total;

  /// Évolution en % vs la période précédente de même durée.
  final double changePct;

  /// Montant par jour, du plus ancien au plus récent.
  final List<double> perDay;
  final int days;

  const RevenueStats({
    required this.total,
    required this.changePct,
    required this.perDay,
    required this.days,
  });

  RevenueStats.empty(this.days) : total = 0, changePct = 0, perDay = const [];

  /// Hauteurs normalisées 0→1 pour l'histogramme (0 si aucune vente).
  List<double> get bars {
    if (perDay.isEmpty) return List<double>.filled(days, 0);
    final max = perDay.reduce((a, b) => a > b ? a : b);
    if (max <= 0) return List<double>.filled(perDay.length, 0);
    return perDay.map((v) => v / max).toList();
  }

  /// Libellé court du jour de la semaine, aligné sur `perDay`.
  List<String> dayLabels() {
    const names = ['L', 'M', 'M', 'J', 'V', 'S', 'D'];
    final now = DateTime.now();
    final start = DateTime(
      now.year,
      now.month,
      now.day,
    ).subtract(Duration(days: days - 1));
    return List.generate(days, (i) {
      final d = start.add(Duration(days: i));
      return names[(d.weekday - 1) % 7];
    });
  }
}

/// État du dossier de vérification d'identité d'un serveur.
class ServerVerification {
  /// false = aucune fiche `servers` (compte créé sans dossier).
  final bool exists;
  final VerificationStatus status;

  /// Code SRV-XXXX — n'a de valeur qu'une fois `verified`.
  final String code;
  final String cin;
  final bool hasRecto;
  final bool hasVerso;
  final bool hasSelfie;

  const ServerVerification({
    required this.exists,
    required this.status,
    required this.code,
    required this.cin,
    required this.hasRecto,
    required this.hasVerso,
    required this.hasSelfie,
  });

  const ServerVerification.none()
    : exists = false,
      status = VerificationStatus.pending,
      code = '',
      cin = '',
      hasRecto = false,
      hasVerso = false,
      hasSelfie = false;

  bool get isVerified => status == VerificationStatus.verified;
  bool get isRejected => status == VerificationStatus.rejected;

  /// Les 3 pièces ont été envoyées et attendent le contrôle de l'équipe Guesto.
  bool get awaitingReview =>
      exists && !isVerified && hasRecto && hasVerso && hasSelfie;
}

/// Catégorie du menu (écran « Ouvrir le menu » du serveur).
class MenuCategory {
  final String id;
  final String name;
  final String? imageUrl;
  const MenuCategory({required this.id, required this.name, this.imageUrl});
}

/// Produit du menu, à ajouter à la commande d'une table.
/// Un plat retiré de la carte pour cause de rupture — avec QUAND et PAR QUI.
///
/// Sans ces deux informations, un plat disparaît de la carte sans que personne
/// sache depuis quand, et au service suivant personne n'ose le remettre de peur
/// qu'il manque encore.
class ProduitEnRupture {
  final String id;
  final String nom;
  final String categorie;
  final DateTime? depuis;
  final String par;

  const ProduitEnRupture({
    required this.id,
    required this.nom,
    required this.categorie,
    required this.depuis,
    required this.par,
  });
}

class MenuItem {
  final String id;
  final String name;
  final String description;
  final double price;
  final String? imageUrl;

  /// Photos additionnelles (`products.gallery`) — la fiche au long-press.
  final List<String> gallery;

  /// Ingrédients (`products.ingredients`) — même source que l'app client.
  final List<String> ingredients;

  const MenuItem({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    this.imageUrl,
    this.gallery = const [],
    this.ingredients = const [],
  });
}
