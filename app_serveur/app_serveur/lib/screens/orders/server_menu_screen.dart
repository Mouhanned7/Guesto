import 'package:flutter/material.dart';
import 'package:app_serveur/data/server_repository.dart';
import 'package:app_serveur/models/models.dart';
import 'package:app_serveur/theme/app_colors.dart';
import 'package:app_serveur/widgets/widgets.dart';

/// Menu ouvert depuis la commande — catégories réelles du restaurant (base),
/// puis produits d'une catégorie à ajouter à la commande de la table.
///
/// Quand l'écran est ouvert SUR UNE COMMANDE (« Prendre la commande »), une
/// barre reste affichée en bas des catégories : le panier de la commande en
/// cours, et le bouton qui la confirme. Sans elle, le serveur devait deviner ce
/// qu'il avait déjà saisi et sortir par le bouton retour pour valider.
class ServerMenuScreen extends StatefulWidget {
  final String? orderId;
  final String tableLabel;
  const ServerMenuScreen({super.key, this.orderId, this.tableLabel = ''});

  @override
  State<ServerMenuScreen> createState() => _ServerMenuScreenState();
}

class _ServerMenuScreenState extends State<ServerMenuScreen> {
  final _repo = ServerRepo.instance;
  late final Future<List<MenuCategory>> _cats = _repo.menuCategories();

  /// La commande en cours de saisie — rechargée à chaque retour du menu.
  Order? _order;
  bool _confirming = false;

  @override
  void initState() {
    super.initState();
    _reloadOrder();
  }

  Future<void> _reloadOrder() async {
    final id = widget.orderId;
    if (id == null) return;
    try {
      final o = await _repo.orderDetail(id);
      if (!mounted) return;
      setState(() => _order = o);
    } catch (_) {
      // Panier momentanément indisponible : la saisie n'est pas bloquée pour
      // autant, le compteur se remettra à jour au prochain aller-retour.
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgDeep,
      body: Column(
        children: [
          DeepHeader(
            title: widget.tableLabel.isEmpty
                ? 'Menu'
                : 'Menu · ${_tableTitle(widget.tableLabel)}',
            subtitle: 'Choisissez une catégorie',
          ),
          Expanded(
            child: FutureBuilder<List<MenuCategory>>(
              future: _cats,
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(color: AppColors.brand),
                  );
                }
                final cats = snap.data ?? const [];
                if (cats.isEmpty) {
                  return const Center(
                    child: Text(
                      'Aucune catégorie au menu',
                      style: TextStyle(color: AppColors.textMuted),
                    ),
                  );
                }
                return Padding(
                  padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
                  child: GridView.count(
                    crossAxisCount: 2,
                    crossAxisSpacing: 14,
                    mainAxisSpacing: 14,
                    childAspectRatio: 157 / 130,
                    padding: EdgeInsets.zero,
                    children: [for (final c in cats) _categoryCard(context, c)],
                  ),
                );
              },
            ),
          ),
          if (widget.orderId != null) _orderBar(),
        ],
      ),
    );
  }

  /// Barre permanente : panier (avec pastille) + confirmation.
  Widget _orderBar() => OrderActionBar(
    order: _order,
    confirming: _confirming,
    onCart: _showCart,
    onConfirm: _confirm,
  );

  /// Pop-up du panier : ce qui est DÉJÀ enregistré sur la commande.
  Future<void> _showCart() async {
    final result = await showOrderCart(
      context,
      order: _order,
      tableLabel: widget.tableLabel,
      onConfirm: _confirm,
    );
    if (!mounted) return;
    // Commande supprimée depuis le panier : la saisie n'a plus d'objet, on
    // rend la main à l'écran de la table.
    if (result == 'deleted') {
      Navigator.of(context).maybePop();
      return;
    }
    // Sinon les lignes ont pu changer (− / + / corbeille) : on relit.
    await _reloadOrder();
  }

  /// Confirme la commande, puis rend la main à l'écran de la table.
  ///
  /// Le passage `pending_confirmation → confirmed` n'est fait QUE s'il est
  /// encore à faire : l'écran de la table déclenche la même confirmation au
  /// retour, et la base refuserait la seconde.
  Future<void> _confirm() async {
    if (_confirming) return;
    final id = widget.orderId;
    final order = _order;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    if (id == null) return;
    if (order == null || order.itemCount == 0) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Ajoutez au moins un produit avant de confirmer'),
          backgroundColor: AppColors.danger,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() => _confirming = true);
    try {
      // Déjà confirmée (bouton « + » du détail de commande) : rien à avancer,
      // les produits sont déjà écrits — on adapte juste le message.
      final wasPending = order.status == OrderStatus.pendingConfirmation;
      if (wasPending) {
        await _repo.advanceOrder(id, OrderStatus.confirmed);
      }
      if (!mounted) return;
      setState(() => _confirming = false);
      navigator.maybePop();
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            wasPending
                ? 'Commande confirmée · ${order.itemCount} article'
                      '${order.itemCount > 1 ? 's' : ''} — envoyée en cuisine'
                : 'Commande mise à jour · ${order.itemCount} article'
                      '${order.itemCount > 1 ? 's' : ''}',
          ),
          backgroundColor: AppColors.success,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _confirming = false);
      messenger.showSnackBar(
        SnackBar(
          content: Text('Confirmation impossible : $e'),
          backgroundColor: AppColors.danger,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  String _tableTitle(String label) =>
      label.startsWith('T') ? 'Table ${label.substring(1)}' : 'Table $label';

  Widget _categoryCard(BuildContext context, MenuCategory c) {
    return InkWell(
      borderRadius: BorderRadius.circular(22),
      onTap: () async {
        final result = await Navigator.push<String>(
          context,
          MaterialPageRoute<String>(
            builder: (_) => MenuProductsScreen(
              category: c,
              orderId: widget.orderId,
              tableLabel: widget.tableLabel,
            ),
          ),
        );
        if (!context.mounted) return;
        // Confirmée — ou supprimée — depuis la liste des produits : on se
        // referme à notre tour pour rendre la main à l'écran de la table.
        if (result == 'confirmed' || result == 'deleted') {
          Navigator.of(context).maybePop();
          return;
        }
        // Sinon le panier a pu changer : on le relit.
        await _reloadOrder();
      },
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(22)),
        child: Stack(
          fit: StackFit.expand,
          children: [
            AppImage(c.imageUrl ?? ''),
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppColors.bgDeep.withValues(alpha: 0.1),
                    AppColors.bgDeep.withValues(alpha: 0.78),
                  ],
                ),
              ),
            ),
            Positioned(
              left: 14,
              bottom: 12,
              child: Text(
                c.name,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Produits d'une catégorie (base), avec sélection de quantités à ajouter à
/// la commande de la table.
class MenuProductsScreen extends StatefulWidget {
  final MenuCategory category;
  final String? orderId;
  final String tableLabel;
  const MenuProductsScreen({
    super.key,
    required this.category,
    this.orderId,
    this.tableLabel = '',
  });

  @override
  State<MenuProductsScreen> createState() => _MenuProductsScreenState();
}

class _MenuProductsScreenState extends State<MenuProductsScreen> {
  final _repo = ServerRepo.instance;
  bool _confirming = false;

  /// Produits de la catégorie, chargés UNE fois.
  ///
  /// Cette requête vivait dans le `future:` du FutureBuilder : chaque appui
  /// sur + relançait donc un chargement complet du menu, avec son tourniquet —
  /// c'était l'origine du clignotement.
  late final Future<List<MenuItem>> _productsFuture = _repo.menuProducts(
    widget.category.id,
  );
  List<MenuItem> _products = const [];

  /// Liste RELUE après une rupture, qui prime sur celle du `FutureBuilder`.
  ///
  /// `_productsFuture` est un `late final` chargé une seule fois — c'est
  /// délibéré, une requête recréée à chaque rendu faisait clignoter l'écran.
  /// Mais un plat retiré de la carte doit disparaître tout de suite : cette
  /// liste optionnelle est le seul moyen de le faire sans relancer le future.
  List<MenuItem>? _produitsRelus;

  /// Combien de plats sont actuellement en rupture, tous services confondus.
  int _ruptures = 0;

  /// La commande : c'est ELLE qui fait foi pour les quantités affichées.
  ///
  /// Elle est mise à jour LOCALEMENT à chaque appui (`copyWithItems`), sans
  /// relire le réseau : l'écriture part en parallèle, l'écran, lui, répond au
  /// doigt. Une relecture par appui ajoutait un aller-retour et un rebuild.
  Order? _order;

  @override
  void initState() {
    super.initState();
    _reloadOrder();
    _compterRuptures();
  }

  Future<void> _compterRuptures() async {
    final l = await _repo.produitsEnRupture();
    if (mounted) setState(() => _ruptures = l.length);
  }

  /// Après une rupture (ou une remise à la carte) : la liste doit refléter la
  /// nouvelle carte immédiatement, et le compteur du bandeau avec elle.
  Future<void> _rechargerApresRupture() async {
    final l = await _repo.menuProducts(widget.category.id);
    if (!mounted) return;
    setState(() => _produitsRelus = l);
    await _compterRuptures();
  }

  Future<void> _reloadOrder() async {
    final id = widget.orderId;
    if (id == null) return;
    try {
      final o = await _repo.orderDetail(id);
      if (!mounted) return;
      setState(() => _order = o);
    } catch (_) {
      // Panier momentanément illisible : la saisie continue malgré tout.
    }
  }

  /// Consignes écrites par le serveur pendant cette saisie, par produit.
  ///
  /// Elle sert à savoir QUELLE ligne le + et le − doivent viser : dès qu'un
  /// produit porte une note, sa ligne ne se retrouve plus par « la ligne sans
  /// note », et sans cette mémoire l'appui suivant en créerait une seconde.
  final Map<String, String> _notes = {};

  /// Quantité affichée pour ce produit (articles refusés exclus).
  int _qtyOf(String productId) =>
      _order?.items
          .where((i) => i.productId == productId && !i.isRejected)
          .fold<int>(0, (s, i) => s + i.qty) ??
      0;

  /// Note de la ligne que le serveur manipule pour ce produit.
  ///
  /// À défaut de saisie dans cette session, on la déduit de la commande — mais
  /// SEULEMENT s'il n'y a qu'une ligne pour ce produit : elle est alors la
  /// seule cible possible. Dès qu'il y en a plusieurs (le client a pris deux
  /// parfums), on retombe sur la ligne sans note plutôt que d'en modifier une
  /// au hasard.
  String _noteOf(String productId) {
    final saisie = _notes[productId];
    if (saisie != null) return saisie;
    final lignes =
        _order?.items
            .where((i) => i.productId == productId && !i.isRejected)
            .toList() ??
        const <OrderItem>[];
    return lignes.length == 1 ? (lignes.first.note ?? '').trim() : '';
  }

  /// Quantité de la SEULE ligne visée (celle qui porte [note]).
  int _qtyOfLine(String productId, String note) =>
      _order?.items
          .where(
            (i) =>
                i.productId == productId &&
                !i.isRejected &&
                (i.note ?? '').trim() == note,
          )
          .fold<int>(0, (s, i) => s + i.qty) ??
      0;

  /// Applique une quantité au produit : affichage immédiat, écriture derrière.
  Future<void> _setQty(MenuItem p, int qty) async {
    final id = widget.orderId;
    final order = _order;
    if (id == null || order == null) return;
    final next = qty < 0 ? 0 : qty;
    final note = _noteOf(p.id);

    // 1. L'écran répond tout de suite. Seule la ligne VISÉE est remplacée :
    //    les autres lignes du même produit (un autre parfum choisi par le
    //    client) doivent rester telles quelles.
    final lines = order.items
        .where((i) => i.productId != p.id || (i.note ?? '').trim() != note)
        .toList();
    if (next > 0) {
      lines.add(
        OrderItem(
          productId: p.id,
          name: p.name,
          qty: next,
          price: p.price,
          image: p.imageUrl ?? '',
          dinerName: 'client_anonyme',
          note: note.isEmpty ? null : note,
        ),
      );
    }
    setState(() => _order = order.copyWithItems(lines));

    // 2. L'écriture suit. La quantité envoyée est ABSOLUE : deux appuis
    //    rapides ne peuvent ni se dédoubler ni s'inverser.
    final err = await _repo.setOrderItemQty(
      id,
      productId: p.id,
      qty: next,
      name: p.name,
      price: p.price,
      image: p.imageUrl,
      note: note,
    );
    if (!mounted || err == null) return;

    // 3. Refusée : on revient à l'état réel plutôt que d'afficher un panier
    //    qui n'existe pas.
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Modification impossible : $err'),
        backgroundColor: AppColors.danger,
        behavior: SnackBarBehavior.floating,
      ),
    );
    await _reloadOrder();
  }

  /// Confirme la commande depuis la liste des produits.
  ///
  /// Rien à enregistrer au préalable : chaque + et chaque − est déjà écrit en
  /// base au moment de l'appui.
  Future<void> _confirm() async {
    if (_confirming) return;
    final id = widget.orderId;
    if (id == null) return;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    final order = _order;
    if (order == null || order.itemCount == 0) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Ajoutez au moins un produit avant de confirmer'),
          backgroundColor: AppColors.danger,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() => _confirming = true);
    try {
      // Déjà confirmée (bouton « + » du détail de commande) : rien à avancer,
      // les produits sont déjà écrits — on adapte juste le message.
      final wasPending = order.status == OrderStatus.pendingConfirmation;
      if (wasPending) {
        await _repo.advanceOrder(id, OrderStatus.confirmed);
      }
      if (!mounted) return;
      setState(() => _confirming = false);
      // `confirmed` remonte à l'écran des catégories, qui se referme à son
      // tour : le serveur retrouve la table, pas le menu.
      navigator.pop('confirmed');
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            wasPending
                ? 'Commande confirmée · ${order.itemCount} article'
                      '${order.itemCount > 1 ? 's' : ''} — envoyée en cuisine'
                : 'Commande mise à jour · ${order.itemCount} article'
                      '${order.itemCount > 1 ? 's' : ''}',
          ),
          backgroundColor: AppColors.success,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _confirming = false);
      messenger.showSnackBar(
        SnackBar(
          content: Text('Confirmation impossible : $e'),
          backgroundColor: AppColors.danger,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgDeep,
      body: Column(
        children: [
          DeepHeader(
            title: widget.category.name,
            subtitle: widget.tableLabel.isEmpty
                ? 'Ajouter à la commande'
                : '${_tableTitle(widget.tableLabel)} · ajouter à la commande',
            trailing: const SquareIconBox(
              Icons.search,
              iconColor: AppColors.textMuted,
            ),
          ),
          // BANDEAU DES RUPTURES. En haut, au-dessus de la carte : c'est le
          // premier chose que le serveur voit en arrivant, et le seul endroit
          // d'où l'on répare. Rien ne revient tout seul — une carte qui se
          // rétablit à minuit vendrait le plat avant la livraison du matin.
          if (_ruptures > 0)
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
              child: Material(
                color: AppColors.tint(AppColors.danger),
                borderRadius: BorderRadius.circular(13),
                child: InkWell(
                  borderRadius: BorderRadius.circular(13),
                  onTap: _ouvrirRuptures,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 11,
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.block,
                          size: 17,
                          color: AppColors.danger,
                        ),
                        const SizedBox(width: 9),
                        Expanded(
                          child: Text(
                            '$_ruptures plat${_ruptures > 1 ? 's' : ''} en rupture',
                            style: const TextStyle(
                              color: AppColors.danger,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const Text(
                          'Remettre',
                          style: TextStyle(
                            color: AppColors.danger,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const Icon(
                          Icons.chevron_right,
                          size: 18,
                          color: AppColors.danger,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          Expanded(
            child: FutureBuilder<List<MenuItem>>(
              future: _productsFuture,
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(color: AppColors.brand),
                  );
                }
                // La liste relue prime : elle porte la carte d'APRÈS la
                // rupture, le future celle d'avant.
                _products = _produitsRelus ?? snap.data ?? const [];
                if (_products.isEmpty) {
                  return const Center(
                    child: Text(
                      'Aucun produit dans cette catégorie',
                      style: TextStyle(color: AppColors.textMuted),
                    ),
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
                  itemCount: _products.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, i) => _productRow(_products[i]),
                );
              },
            ),
          ),
          // Barre basse : panier + confirmation, comme sur les catégories.
          // Plus de bouton « Ajouter » : chaque + est déjà écrit au panier.
          if (widget.orderId != null)
            OrderActionBar(
              order: _order,
              confirming: _confirming,
              onCart: () async {
                final result = await showOrderCart(
                  context,
                  order: _order,
                  tableLabel: widget.tableLabel,
                  onConfirm: _confirm,
                );
                if (!context.mounted) return;
                // Supprimée depuis le panier : on remonte, l'écran des
                // catégories se referme à son tour (même chemin que
                // `confirmed`).
                if (result == 'deleted') {
                  Navigator.of(context).pop('deleted');
                  return;
                }
                await _reloadOrder();
              },
              onConfirm: _confirm,
            ),
        ],
      ),
    );
  }

  String _tableTitle(String label) =>
      label.startsWith('T') ? 'Table ${label.substring(1)}' : 'Table $label';

  /// Fiche du produit — bouton « Détails » de la ligne : la grande photo, la
  /// description, les ingrédients et les autres photos, pour que le serveur
  /// puisse répondre au client sans sortir de la saisie.
  void _showProductSheet(MenuItem p) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (sheet) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(sheet).size.height * .85,
          ),
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(22, 14, 22, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.textMuted.withValues(alpha: .35),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  AppImage(
                    p.imageUrl ?? '',
                    width: double.infinity,
                    height: 190,
                    radius: 18,
                  ),
                  const SizedBox(height: 14),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          p.name,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        '${p.price.toStringAsFixed(2)} DT',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AppColors.brand,
                        ),
                      ),
                    ],
                  ),
                  if (p.description.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      p.description,
                      style: const TextStyle(
                        fontSize: 13,
                        height: 1.5,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                  if (p.ingredients.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    const Text(
                      'INGRÉDIENTS',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: .6,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 7,
                      runSpacing: 7,
                      children: [
                        for (final ing in p.ingredients)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 11,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.bg,
                              borderRadius: BorderRadius.circular(11),
                            ),
                            child: Text(
                              ing,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                  if (p.gallery.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    const Text(
                      'AUTRES PHOTOS',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: .6,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 92,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: p.gallery.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 8),
                        itemBuilder: (_, i) => AppImage(
                          p.gallery[i],
                          width: 122,
                          height: 92,
                          radius: 13,
                        ),
                      ),
                    ),
                  ],
                  // SIGNALER UNE RUPTURE. Ici et pas ailleurs : c'est
                  // l'écran où le serveur a le plat sous les yeux au moment
                  // où la cuisine lui dit qu'il n'y en a plus. Discret et
                  // bordé de rouge — c'est un geste rare, qui retire un plat
                  // de la carte pour tout le monde.
                  const SizedBox(height: 16),
                  Material(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(15),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(15),
                      onTap: () {
                        Navigator.of(sheet).pop();
                        _signalerRupture(p);
                      },
                      child: Container(
                        height: 46,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(15),
                          border: Border.all(
                            color: AppColors.danger,
                            width: 1.4,
                          ),
                        ),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.block,
                              size: 17,
                              color: AppColors.danger,
                            ),
                            SizedBox(width: 8),
                            Text(
                              'Signaler une rupture',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                color: AppColors.danger,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  if (widget.orderId != null) ...[
                    const SizedBox(height: 18),
                    Material(
                      color: AppColors.brand,
                      borderRadius: BorderRadius.circular(15),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(15),
                        onTap: () {
                          Navigator.of(sheet).pop();
                          _setQty(p, _qtyOf(p.id) + 1);
                        },
                        child: const SizedBox(
                          height: 52,
                          width: double.infinity,
                          child: Center(
                            child: Text(
                              'Ajouter à la commande',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Retirer un plat de la carte, en un geste et pour tout le monde.
  ///
  /// On CONFIRME : le plat disparaît de l'app client, de l'app serveur et du
  /// menu en ligne d'un coup. Ce n'est pas un réglage personnel, c'est une
  /// décision de service — elle mérite une seconde de réflexion.
  Future<void> _signalerRupture(MenuItem p) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text(
          'Plus de ${p.name} ?',
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w800,
          ),
        ),
        content: const Text(
          'Le plat sera retiré de la carte immédiatement — pour les convives '
          'comme pour vos collègues. Vous pourrez le remettre depuis le '
          'bandeau « en rupture », en haut du menu.',
          style: TextStyle(color: AppColors.textSecondary, height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(d).pop(false),
            child: const Text(
              'Annuler',
              style: TextStyle(color: AppColors.textMuted),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(d).pop(true),
            child: const Text(
              'Retirer de la carte',
              style: TextStyle(
                color: AppColors.danger,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    final erreur = await ServerRepo.instance.marquerRupture(p.id);
    if (!mounted) return;

    messenger.showSnackBar(
      SnackBar(
        content: Text(erreur ?? '${p.name} retiré de la carte.'),
        backgroundColor: erreur == null
            ? AppColors.successDeep
            : AppColors.danger,
        behavior: SnackBarBehavior.floating,
      ),
    );
    if (erreur == null) await _rechargerApresRupture();
  }

  /// La liste de ce qui est en rupture, et de quoi tout remettre.
  ///
  /// ⚠️ `isScrollControlled` : sans lui, une feuille est plafonnée à ~56 % de
  /// la hauteur d'écran, et une carte avec dix ruptures déborde aussitôt.
  Future<void> _ouvrirRuptures() async {
    final repo = ServerRepo.instance;
    final liste = await repo.produitsEnRupture();
    if (!mounted) return;

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (sheet) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(sheet).size.height * .8,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(22, 20, 22, 4),
                child: Text(
                  'Plats en rupture',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              const Padding(
                padding: EdgeInsets.fromLTRB(22, 0, 22, 12),
                child: Text(
                  'Rien ne revient tout seul : une carte qui se répare à minuit '
                  'vendrait le plat au premier convive du lendemain, avant la '
                  'livraison.',
                  style: TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 12.5,
                    height: 1.5,
                  ),
                ),
              ),
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: liste.length,
                  itemBuilder: (_, i) {
                    final r = liste[i];
                    final h = r.depuis == null
                        ? ''
                        : ' · depuis ${r.depuis!.toLocal().hour.toString().padLeft(2, '0')}h'
                              '${r.depuis!.toLocal().minute.toString().padLeft(2, '0')}';
                    return ListTile(
                      title: Text(
                        r.nom,
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      subtitle: Text(
                        '${r.categorie}$h${r.par.isEmpty ? '' : ' · ${r.par}'}',
                        style: const TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 12,
                        ),
                      ),
                      trailing: TextButton(
                        onPressed: () async {
                          await repo.marquerRupture(r.id, rupture: false);
                          if (sheet.mounted) Navigator.of(sheet).pop();
                          await _rechargerApresRupture();
                        },
                        child: const Text(
                          'Remettre',
                          style: TextStyle(
                            color: AppColors.brand,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              if (liste.length > 1)
                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 8, 22, 18),
                  child: SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.brand,
                      ),
                      onPressed: () async {
                        await repo.leverToutesRuptures();
                        if (sheet.mounted) Navigator.of(sheet).pop();
                        await _rechargerApresRupture();
                      },
                      child: Text(
                        'Tout remettre à la carte (${liste.length})',
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// CONSIGNE du client sur un plat : « sans oignons », « bien cuit », « à
  /// part ». Elle s'écrit sur la ligne de commande, donc la cuisine et le
  /// back-office la lisent — c'est le même champ que le type choisi par le
  /// convive depuis son téléphone.
  Future<void> _showNoteSheet(MenuItem p) async {
    final id = widget.orderId;
    final order = _order;
    if (id == null || order == null) return;

    final ancienne = _noteOf(p.id);
    final champ = TextEditingController(text: ancienne);
    final deja = _qtyOfLine(p.id, ancienne) > 0;

    final saisie = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.surface,
      // Sans cela, le clavier recouvre le champ et la feuille déborde.
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (sheet) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(sheet).viewInsets.bottom,
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 16, 22, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.textMuted.withValues(alpha: .35),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  p.name,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Consigne transmise à la cuisine',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: champ,
                  autofocus: true,
                  minLines: 2,
                  maxLines: 3,
                  maxLength: 140,
                  textCapitalization: TextCapitalization.sentences,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                  decoration: InputDecoration(
                    hintText: 'sans oignons, bien cuit, sauce à part…',
                    hintStyle: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textMuted,
                    ),
                    filled: true,
                    fillColor: AppColors.tint(AppColors.textMuted, .10),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(15),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    // Effacer : proposé seulement s'il y a une note à retirer.
                    if (ancienne.isNotEmpty) ...[
                      Material(
                        color: AppColors.tint(AppColors.danger, .12),
                        borderRadius: BorderRadius.circular(15),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(15),
                          onTap: () => Navigator.of(sheet).pop(''),
                          child: const SizedBox(
                            height: 52,
                            width: 62,
                            child: Icon(
                              Icons.delete_outline,
                              size: 22,
                              color: AppColors.danger,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                    ],
                    Expanded(
                      child: Material(
                        color: AppColors.brand,
                        borderRadius: BorderRadius.circular(15),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(15),
                          onTap: () => Navigator.of(sheet).pop(champ.text),
                          child: SizedBox(
                            height: 52,
                            child: Center(
                              child: Text(
                                deja
                                    ? 'Enregistrer'
                                    : 'Ajouter avec cette note',
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );

    champ.dispose();
    if (saisie == null || !mounted) return;
    final nouvelle = saisie.trim();
    if (nouvelle == ancienne) return;

    // Le produit n'est pas encore dans la commande : la note l'y ajoute.
    // Écrire une consigne sur un plat qu'on n'a pas pris n'aurait aucun sens.
    _notes[p.id] = nouvelle;
    if (!deja) {
      await _setQty(p, 1);
      return;
    }

    // Affichage immédiat, écriture derrière — comme les quantités.
    setState(
      () => _order = order.copyWithItems([
        for (final i in order.items)
          i.productId == p.id && (i.note ?? '').trim() == ancienne
              ? i.copyWithNote(nouvelle.isEmpty ? null : nouvelle)
              : i,
      ]),
    );

    final err = await _repo.setOrderItemNote(
      id,
      productId: p.id,
      from: ancienne,
      to: nouvelle,
    );
    if (!mounted || err == null) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Note non enregistrée : $err'),
        backgroundColor: AppColors.danger,
        behavior: SnackBarBehavior.floating,
      ),
    );
    _notes.remove(p.id);
    await _reloadOrder();
  }

  Widget _productRow(MenuItem p) {
    final qty = _qtyOf(p.id);
    final note = _noteOf(p.id);
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        // Liseré sur les produits retenus : d'un coup d'œil, le serveur voit
        // ce qu'il a déjà pris dans la catégorie, sans relire les quantités.
        border: qty == 0
            ? null
            : Border.all(color: AppColors.brand, width: 1.4),
      ),
      child: Row(
        children: [
          AppImage(p.imageUrl ?? '', width: 54, height: 54, radius: 13),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  p.name,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                if (p.description.isNotEmpty)
                  Text(
                    p.description,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textMuted,
                    ),
                  ),
                // DEUX BOUTONS VISIBLES, au lieu du long appui : rien
                // n'annonçait la fiche produit, et un geste qu'on ne voit pas
                // n'existe pas pour le serveur qui débute.
                const SizedBox(height: 7),
                Row(
                  children: [
                    _ligneAction(
                      Icons.info_outline,
                      'Détails',
                      () => _showProductSheet(p),
                    ),
                    // La note s'écrit SUR la commande : sans commande ouverte,
                    // il n'y a pas de ligne où la poser.
                    if (widget.orderId != null) ...[
                      const SizedBox(width: 7),
                      Flexible(
                        child: _ligneAction(
                          Icons.chat_bubble_outline,
                          note.isEmpty ? 'Note' : note,
                          () => _showNoteSheet(p),
                          actif: note.isNotEmpty,
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${p.price.toStringAsFixed(2)} DT',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              qty == 0 ? _plusButton(() => _setQty(p, 1)) : _stepper(p, qty),
            ],
          ),
        ],
      ),
    );
  }

  /// Petit bouton d'action sous le nom du produit (détails, note).
  ///
  /// Discret quand il n'a rien à dire, à la couleur de la marque dès qu'une
  /// note existe : le serveur repère alors les plats annotés en balayant la
  /// liste, sans les ouvrir un par un.
  Widget _ligneAction(
    IconData icone,
    String libelle,
    VoidCallback onTap, {
    bool actif = false,
  }) => Material(
    color: actif
        ? AppColors.tint(AppColors.brand, .16)
        : AppColors.tint(AppColors.textMuted, .12),
    borderRadius: BorderRadius.circular(11),
    child: InkWell(
      borderRadius: BorderRadius.circular(11),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icone,
              size: 15,
              color: actif ? AppColors.brand : AppColors.textMuted,
            ),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                libelle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: actif ? AppColors.brand : AppColors.textMuted,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );

  /// Premier appui : un gros carré « + ».
  ///
  /// 46 px, comme la cible tactile recommandée : le serveur saisit debout, le
  /// téléphone dans une main, souvent en marchant. Les 28 px précédents se
  /// rataient une fois sur trois — et rater ici, c'est saisir le mauvais plat.
  Widget _plusButton(VoidCallback onTap) => Material(
    color: AppColors.brand,
    borderRadius: BorderRadius.circular(14),
    child: InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: const SizedBox(
        width: 46,
        height: 46,
        child: Icon(Icons.add, size: 24, color: Colors.white),
      ),
    ),
  );

  /// Sélection en cours : − quantité + dans une même pastille.
  Widget _stepper(MenuItem p, int qty) => Container(
    decoration: BoxDecoration(
      color: AppColors.tint(AppColors.brand, 0.14),
      borderRadius: BorderRadius.circular(14),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        // À 1, le « − » porte une CORBEILLE : retirer le produit et
        // descendre à zéro ne sont pas le même geste dans la tête du serveur.
        _stepBtn(
          qty == 1 ? Icons.delete_outline : Icons.remove,
          () => _setQty(p, qty - 1),
        ),
        SizedBox(
          width: 34,
          child: Text(
            '$qty',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
        ),
        _stepBtn(Icons.add, () => _setQty(p, qty + 1)),
      ],
    ),
  );

  Widget _stepBtn(IconData icon, VoidCallback onTap) => Material(
    color: AppColors.brand,
    borderRadius: BorderRadius.circular(14),
    child: InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: SizedBox(
        width: 46,
        height: 46,
        child: Icon(icon, size: 21, color: Colors.white),
      ),
    ),
  );
}

String _tableTitleOf(String label) =>
    label.startsWith('T') ? 'Table ${label.substring(1)}' : 'Table $label';

/// Barre basse commune aux DEUX écrans de saisie (catégories et produits) :
/// le panier de la commande en cours et le bouton qui la confirme.
///
/// Elle reste à l'écran en permanence. Le serveur est debout à la table : il
/// doit voir ce qu'il a déjà saisi et pouvoir clore la commande sans chercher
/// par quel écran ressortir.
class OrderActionBar extends StatelessWidget {
  /// Commande telle qu'enregistrée en base (`null` tant qu'elle n'est pas lue).
  final Order? order;
  final bool confirming;
  final VoidCallback onCart;
  final VoidCallback onConfirm;

  /// Action propre à l'écran, posée AU-DESSUS (ex. « Ajouter 3 produits »).
  final Widget? top;

  const OrderActionBar({
    super.key,
    required this.order,
    required this.confirming,
    required this.onCart,
    required this.onConfirm,
    this.top,
  });

  @override
  Widget build(BuildContext context) {
    final count = order?.itemCount ?? 0;
    final total = order?.subtotal ?? 0;
    return Container(
      padding: EdgeInsets.fromLTRB(
        20,
        14,
        20,
        MediaQuery.of(context).padding.bottom + 14,
      ),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (top != null)
            Padding(padding: const EdgeInsets.only(bottom: 10), child: top),
          Row(
            children: [
              // PANIER — toujours visible, même vide : c'est le seul repère de
              // ce qui a déjà été enregistré sur cette commande.
              Material(
                color: AppColors.tint(AppColors.brand, 0.14),
                borderRadius: BorderRadius.circular(16),
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: onCart,
                  child: SizedBox(
                    height: 56,
                    width: 66,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        const Icon(
                          Icons.shopping_basket_outlined,
                          size: 22,
                          color: AppColors.brand,
                        ),
                        if (count > 0)
                          Positioned(
                            top: 10,
                            right: 12,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 5,
                                vertical: 1,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.brand,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                '$count',
                                style: const TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Material(
                  // Atténué tant que rien n'est saisi : confirmer une commande
                  // vide enverrait un ticket sans article en cuisine.
                  color: count == 0
                      ? AppColors.tint(AppColors.success, 0.25)
                      : AppColors.success,
                  borderRadius: BorderRadius.circular(16),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: onConfirm,
                    child: SizedBox(
                      height: 56,
                      child: Center(
                        child: confirming
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.4,
                                  color: Colors.white,
                                ),
                              )
                            : Text(
                                count == 0
                                    ? 'Confirmer la commande'
                                    : 'Confirmer · ${total.toStringAsFixed(2)} DT',
                                style: const TextStyle(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Pop-up du panier : les produits DÉJÀ enregistrés sur la commande.
///
/// Le panier est ACTIF : chaque ligne porte son − / + (corbeille à 1) pour
/// corriger la saisie sans repasser par les catégories, et « Supprimer toute
/// la commande » annule la saisie entière. Retourne `'deleted'` quand la
/// commande a été supprimée — l'appelant referme alors les écrans de saisie.
Future<String?> showOrderCart(
  BuildContext context, {
  required Order? order,
  required String tableLabel,

  /// Confirmation proposée DEPUIS le panier : c'est là que le serveur relit
  /// la commande, donc là qu'il décide de l'envoyer.
  VoidCallback? onConfirm,
}) {
  return showModalBottomSheet<String>(
    context: context,
    backgroundColor: AppColors.surface,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
    ),
    builder: (_) => _OrderCartSheet(
      order: order,
      tableLabel: tableLabel,
      onConfirm: onConfirm,
    ),
  );
}

class _OrderCartSheet extends StatefulWidget {
  final Order? order;
  final String tableLabel;
  final VoidCallback? onConfirm;
  const _OrderCartSheet({
    required this.order,
    required this.tableLabel,
    this.onConfirm,
  });

  @override
  State<_OrderCartSheet> createState() => _OrderCartSheetState();
}

class _OrderCartSheetState extends State<_OrderCartSheet> {
  final _repo = ServerRepo.instance;

  /// Copie locale de la commande : les − / + la mettent à jour immédiatement,
  /// l'écriture réseau suit (même logique optimiste que l'écran de saisie).
  Order? _order;
  bool _deleting = false;

  @override
  void initState() {
    super.initState();
    _order = widget.order;
  }

  /// Lignes modifiables — jusqu'à « en préparation » incluse.
  ///
  /// Le serveur pouvait AJOUTER des produits à une commande déjà en cuisine
  /// mais pas corriger une quantité : la seule issue à une erreur repérée
  /// après l'envoi était d'annuler toute la commande et de la ressaisir.
  ///
  /// Après « Prête », c'est fermé : l'addition est présentée, la retoucher
  /// serait un litige. La policy SQL applique exactement la même fenêtre
  /// (supabase/serveur-edite-en-preparation.sql) — l'interface ne fait
  /// qu'éviter un aller-retour perdu.
  bool get _editable => switch (_order?.status) {
    OrderStatus.selection ||
    OrderStatus.pendingConfirmation ||
    OrderStatus.confirmed ||
    OrderStatus.preparing => true,
    _ => false,
  };

  /// La commande est-elle DÉJÀ PARTIE en cuisine ? On le dit avant de laisser
  /// modifier : retirer un plat que le cuisinier a commencé ne se répare pas
  /// dans l'application.
  bool get _dejaEnCuisine =>
      _order?.status == OrderStatus.confirmed ||
      _order?.status == OrderStatus.preparing;

  Future<void> _reload() async {
    final o = _order ?? widget.order;
    if (o == null) return;
    try {
      final fresh = await _repo.orderDetail(o.id);
      if (mounted) setState(() => _order = fresh);
    } catch (_) {
      // Relecture impossible : on garde l'affichage local.
    }
  }

  /// Quantité ABSOLUE d'une ligne (0 = suppression) : écran d'abord, réseau
  /// ensuite, retour à l'état réel si la base refuse.
  Future<void> _setLine(OrderItem it, int qty) async {
    final o = _order;
    if (o == null) return;
    final next = qty < 0 ? 0 : qty;

    final lines = <OrderItem>[
      for (final l in o.items)
        if (!identical(l, it)) l else if (next > 0) l.copyWithQty(next),
    ];
    setState(() => _order = o.copyWithItems(lines));

    // Par id de LIGNE quand on l'a (préserve les lignes à note : type,
    // suppléments) ; repli par produit pour une ligne optimiste pas encore
    // relue — elle est forcément sans note.
    final err = it.id.isNotEmpty
        ? await _repo.setOrderLineQty(it.id, next)
        : await _repo.setOrderItemQty(
            o.id,
            productId: it.productId,
            qty: next,
            name: it.name,
            price: it.price,
            image: it.image,
          );
    if (!mounted || err == null) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Modification impossible : $err'),
        backgroundColor: AppColors.danger,
        behavior: SnackBarBehavior.floating,
      ),
    );
    await _reload();
  }

  /// Supprime la commande ENTIÈRE (annulation « Erreur de saisie »), après
  /// confirmation : le geste jette tout ce qui a été tapé à la table.
  Future<void> _deleteAll() async {
    final o = _order;
    if (o == null || _deleting) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Supprimer la commande ?',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
          ),
        ),
        content: const Text(
          'Tous les produits saisis seront retirés et la commande annulée.',
          style: TextStyle(
            fontSize: 13.5,
            height: 1.5,
            color: AppColors.textMuted,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text(
              'Garder',
              style: TextStyle(color: AppColors.textMuted),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text(
              'Supprimer',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: AppColors.danger,
              ),
            ),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    setState(() => _deleting = true);
    try {
      await _repo.cancelOrder(o.id, 'Erreur de saisie');
      if (!mounted) return;
      Navigator.of(context).pop('deleted');
    } catch (e) {
      if (!mounted) return;
      setState(() => _deleting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Suppression impossible : $e'),
          backgroundColor: AppColors.danger,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final order = _order;
    final items = order?.items.where((i) => !i.isRejected).toList() ?? [];
    final count = order?.itemCount ?? 0;
    final total = order?.subtotal ?? 0;
    final onConfirm = widget.onConfirm;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 14, 22, 18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.textMuted.withValues(alpha: .35),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              widget.tableLabel.isEmpty
                  ? 'Commande en cours'
                  : 'Commande · ${_tableTitleOf(widget.tableLabel)}',
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              items.isEmpty
                  ? 'Aucun produit pour le moment'
                  : '$count article${count > 1 ? 's' : ''} '
                        'enregistré${count > 1 ? 's' : ''}',
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                color: AppColors.textMuted,
              ),
            ),
            // Le ticket est déjà parti : on le dit AVANT que le serveur ne
            // touche aux quantités. Retirer un plat que le cuisinier a
            // commencé ne se répare pas dans l'application.
            if (_dejaEnCuisine) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: AppColors.tint(AppColors.amber, 0.14),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Text(
                  'Commande déjà en cuisine — prévenez le cuisinier avant de '
                  'modifier une quantité.',
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.4,
                    fontWeight: FontWeight.w600,
                    color: AppColors.amber,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 14),
            if (items.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 22),
                child: Text(
                  'Ajoutez les produits demandés par le client : ils '
                  'apparaîtront ici au fur et à mesure.',
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.5,
                    color: AppColors.textMuted,
                  ),
                ),
              )
            else
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(context).size.height * .45,
                ),
                child: ListView.separated(
                  shrinkWrap: true,
                  padding: EdgeInsets.zero,
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (_, i) => _cartLine(items[i]),
                ),
              ),
            if (items.isNotEmpty) ...[
              const SizedBox(height: 14),
              Row(
                children: [
                  const Text(
                    'Total',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textMuted,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '${total.toStringAsFixed(2)} DT',
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: AppColors.brand,
                    ),
                  ),
                ],
              ),
              if (onConfirm != null) ...[
                const SizedBox(height: 16),
                Material(
                  color: AppColors.success,
                  borderRadius: BorderRadius.circular(16),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () {
                      // Le panier se referme AVANT de confirmer : sinon la
                      // feuille resterait ouverte par-dessus l'écran suivant.
                      Navigator.of(context).pop();
                      onConfirm();
                    },
                    child: const SizedBox(
                      height: 54,
                      width: double.infinity,
                      child: Center(
                        child: Text(
                          'Confirmer la commande',
                          style: TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
              if (_editable && !_dejaEnCuisine) ...[
                const SizedBox(height: 4),
                Center(
                  child: _deleting
                      ? const Padding(
                          padding: EdgeInsets.all(10),
                          child: SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.2,
                              color: AppColors.danger,
                            ),
                          ),
                        )
                      : TextButton.icon(
                          onPressed: _deleteAll,
                          icon: const Icon(
                            Icons.delete_outline,
                            size: 18,
                            color: AppColors.danger,
                          ),
                          label: const Text(
                            'Supprimer toute la commande',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.danger,
                            ),
                          ),
                        ),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }

  Widget _cartLine(OrderItem it) {
    return Row(
      children: [
        AppImage(it.image, width: 42, height: 42, radius: 11),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                it.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              Text(
                '${it.qty} × ${it.price.toStringAsFixed(2)} DT'
                ' · ${it.total.toStringAsFixed(2)} DT',
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textMuted,
                ),
              ),
              // Type et suppléments choisis par le client (« Fraise, + Nutella »).
              if ((it.note ?? '').trim().isNotEmpty)
                Text(
                  it.note!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    fontStyle: FontStyle.italic,
                    fontWeight: FontWeight.w600,
                    color: AppColors.brand,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        if (_editable)
          _lineStepper(it)
        else
          Text(
            '×${it.qty}',
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
      ],
    );
  }

  /// − quantité + de LA ligne. À 1, le « − » devient une corbeille : retirer
  /// le produit est un geste assumé, pas un décrément de plus.
  Widget _lineStepper(OrderItem it) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.tint(AppColors.brand, 0.14),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _lineBtn(
            it.qty == 1 ? Icons.delete_outline : Icons.remove,
            () => _setLine(it, it.qty - 1),
          ),
          SizedBox(
            width: 28,
            child: Text(
              '${it.qty}',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          _lineBtn(Icons.add, () => _setLine(it, it.qty + 1)),
        ],
      ),
    );
  }

  Widget _lineBtn(IconData icon, VoidCallback onTap) => Material(
    color: AppColors.brand,
    borderRadius: BorderRadius.circular(12),
    child: InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: SizedBox(
        width: 36,
        height: 36,
        child: Icon(icon, size: 18, color: Colors.white),
      ),
    ),
  );
}
