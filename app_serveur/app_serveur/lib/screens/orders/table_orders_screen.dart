import 'package:flutter/material.dart';

import 'package:app_serveur/data/server_repository.dart';
import 'package:app_serveur/models/models.dart';
import 'package:app_serveur/theme/app_colors.dart';
import 'package:app_serveur/widgets/widgets.dart';
import 'order_detail_screen.dart';
import 'passe_plat_scan.dart';
import 'server_menu_screen.dart';

/// Les commandes EN COURS d'UNE table, filtrables par statut.
///
/// Ouvert en appuyant sur une table du plan de salle. On n'y voit que le
/// service en cours — ni payé, ni annulé : devant la table, seul compte ce
/// qu'il reste à faire, et les services précédents repoussaient l'addition en
/// cours hors de l'écran. L'historique se consulte depuis le profil.
/// Mise à jour en temps réel.
class TableOrdersScreen extends StatefulWidget {
  final String tableId;
  final String tableLabel;

  const TableOrdersScreen({
    super.key,
    required this.tableId,
    required this.tableLabel,
  });

  @override
  State<TableOrdersScreen> createState() => _TableOrdersScreenState();
}

/// Filtres proposés au serveur.
///
/// Plus de chip « Payées » : l'écran ne charge plus que les commandes
/// ouvertes, elle serait toujours vide.
enum _Filter { all, toDo, inProgress, served }

extension _FilterX on _Filter {
  String get label => switch (this) {
    _Filter.all => 'Toutes',
    _Filter.toDo => 'À confirmer',
    _Filter.inProgress => 'En cours',
    _Filter.served => 'Prêtes',
  };

  bool matches(Order o) => switch (this) {
    _Filter.all => true,
    _Filter.toDo => o.status == OrderStatus.pendingConfirmation,
    _Filter.inProgress =>
      o.status == OrderStatus.confirmed || o.status == OrderStatus.preparing,
    _Filter.served => o.status == OrderStatus.served,
  };
}

class _TableOrdersScreenState extends State<TableOrdersScreen> {
  late final Stream<List<Order>> _stream = ServerRepo.instance
      .tableOrdersStream(widget.tableId);
  _Filter _filter = _Filter.all;
  bool _creating = false;
  bool _paying = false;
  bool _confirming = false;
  bool _cancelling = false;

  /// Parcours du restaurant — l'étape « Prête » peut avoir été retirée depuis
  /// le back-office. Repli sur le parcours complet tant qu'il n'est pas chargé.
  OrderWorkflow _workflow = OrderWorkflow.full;

  @override
  void initState() {
    super.initState();
    ServerRepo.instance.workflow().then((w) {
      if (mounted) setState(() => _workflow = w);
    });
  }

  /// Une commande prête à être encaissée : il ne reste plus aucune étape à
  /// poser à la main. Sans cela, dans un restaurant qui a retiré les étapes
  /// intermédiaires, la salle n'aurait plus aucune issue — seule la caisse
  /// pourrait clore la commande.
  bool _encaissable(Order o) => _workflow.readyToCash(o.status);

  /// LE PASSE-PLAT : scanner la commande affichée par le convive.
  ///
  /// Trois étapes, et la deuxième est celle qui compte :
  ///   1. lire le QR — il ne porte que des références de produits ;
  ///   2. RÉSOUDRE ces références en base, avec leurs prix réels, et montrer
  ///      le résultat au serveur ;
  ///   3. créer la commande par le chemin normal, celui de la saisie manuelle.
  ///
  /// Rien n'est écrit avant l'étape 3 : un QR mal lu, un menu qui a changé, un
  /// serveur qui se ravise — tout cela s'arrête sans laisser de commande
  /// fantôme sur la table.
  Future<void> _scannerCommande() async {
    if (_creating) return;

    final repo = ServerRepo.instance;
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    final commande = await navigator.push<CommandeScannee>(
      MaterialPageRoute(builder: (_) => const PassePlatScan()),
    );
    if (commande == null || !mounted) return;

    setState(() => _creating = true);
    try {
      // LES PRIX VIENNENT D'ICI, jamais du QR.
      final resolus = await repo.produitsParSlugs(commande.slugs);
      if (!mounted) return;
      setState(() => _creating = false);

      final valide = await navigator.push<bool>(
        MaterialPageRoute(
          builder: (_) =>
              PassePlatConfirmation(commande: commande, resolus: resolus),
        ),
      );
      if (valide != true || !mounted) return;

      setState(() => _creating = true);
      final orderId = await repo.createOrderForTable(widget.tableId);

      for (final l in commande.lignes) {
        final p = resolus[l.slug];
        if (p == null) continue; // signalé à l'écran précédent
        final note = l.options.trim();
        await repo.setOrderItemQty(
          orderId,
          productId: p.id,
          qty: l.qty,
          name: p.name,
          price: p.price,
          image: p.imageUrl,
          note: note,
        );
        // La consigne se pose APRÈS : la ligne doit exister pour être visée.
        await repo.poserConsigneClient(
          orderId,
          productId: p.id,
          note: note,
          consigne: l.consigne,
        );
      }

      if (!mounted) return;
      setState(() => _creating = false);

      final order = await repo.orderDetail(orderId);
      if (order == null || !mounted) return;

      if (order.itemCount == 0) {
        // Aucun plat n'a pu être créé : on annule plutôt que de laisser une
        // commande vide sur la table.
        await repo.advanceOrder(orderId, OrderStatus.cancelled);
        return;
      }

      // Même règle que la saisie manuelle : rien ne part en cuisine sans un
      // geste explicite du serveur.
      if (order.status == OrderStatus.pendingConfirmation) {
        await _reviewOrder(order);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _creating = false);
      messenger.showSnackBar(
        SnackBar(
          content: Text('Commande scannée non enregistrée : $e'),
          backgroundColor: AppColors.danger,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  /// Ouvre une commande à la place du client (commande de vive voix, client
  /// sans téléphone…), enchaîne sur le menu pour saisir les produits, puis
  /// RÉCAPITULE la saisie au retour pour que le serveur tranche.
  ///
  /// La commande passe par `pending_confirmation` puis `confirmed` : le cycle
  /// et l'horodatage restent intacts, rien n'est court-circuité en base.
  ///
  /// Le passage à `confirmed` intervient APRÈS la saisie : confirmer à la
  /// création enverrait une commande vide en cuisine.
  Future<void> _newOrder() async {
    if (_creating) return;
    setState(() => _creating = true);

    final repo = ServerRepo.instance;
    final messenger = ScaffoldMessenger.of(context);
    try {
      final orderId = await repo.createOrderForTable(widget.tableId);
      if (!mounted) return;
      setState(() => _creating = false);

      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) =>
              ServerMenuScreen(orderId: orderId, tableLabel: widget.tableLabel),
        ),
      );

      final order = await repo.orderDetail(orderId);
      if (order == null) return;

      if (order.itemCount == 0) {
        // Le serveur a fait demi-tour sans rien saisir : on annule plutôt que
        // de laisser une commande fantôme sur la table.
        await repo.advanceOrder(orderId, OrderStatus.cancelled);
        return;
      }

      // Rien ne part en cuisine sans un geste explicite : on récapitule la
      // saisie et le serveur tranche.
      if (order.status == OrderStatus.pendingConfirmation) {
        await _reviewOrder(order);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _creating = false);
      messenger.showSnackBar(
        SnackBar(
          content: Text('Commande non enregistrée : $e'),
          backgroundColor: AppColors.danger,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  /// Récapitulatif de fin de saisie : les produits, puis « Rejeter » ou
  /// « Confirmer ».
  ///
  /// Remplace l'ancienne confirmation automatique au retour du menu. Une
  /// commande partait en cuisine sans que personne ne l'ait relue — une erreur
  /// de saisie ne se rattrapait qu'après coup, en annulant.
  ///
  /// Fermer la fenêtre sans choisir laisse la commande « à confirmer » : elle
  /// reste dans la liste de la table, rien n'est perdu.
  Future<void> _reviewOrder(Order o) async {
    final repo = ServerRepo.instance;
    final messenger = ScaffoldMessenger.of(context);
    final items = o.items.where((i) => !i.isRejected).toList();

    final choice = await showDialog<String>(
      context: context,
      builder: (dialog) => Dialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        insetPadding: const EdgeInsets.symmetric(horizontal: 22, vertical: 40),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Commande #${o.number}',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                'Table ${widget.tableLabel.replaceFirst('T', '')} · '
                '${o.itemCount} article${o.itemCount > 1 ? 's' : ''}',
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 16),
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(dialog).size.height * .4,
                ),
                child: ListView.separated(
                  shrinkWrap: true,
                  padding: EdgeInsets.zero,
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (_, i) => _reviewLine(items[i]),
                ),
              ),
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
                    '${o.subtotal.toStringAsFixed(2)} DT',
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: AppColors.brand,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  // REJETER d'abord, sans aplat : c'est le geste qu'on ne doit
                  // pas déclencher en visant son voisin.
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(dialog).pop('reject'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(50),
                        side: const BorderSide(color: AppColors.danger),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text(
                        'Rejeter',
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.danger,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      onPressed: () => Navigator.of(dialog).pop('confirm'),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.success,
                        minimumSize: const Size.fromHeight(50),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text(
                        'Confirmer',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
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
    );

    if (choice == null || !mounted) return;
    try {
      if (choice == 'confirm') {
        await repo.advanceOrder(o.id, OrderStatus.confirmed);

        // Restaurant SANS étape de confirmation : le serveur qui saisit la
        // commande EST la confirmation. La laisser en « confirmée » la ferait
        // attendre un geste que ce restaurant a justement supprimé — elle
        // passe donc à l'étape valide suivante, la préparation.
        final directe = _workflow.skipConfirmation;
        if (directe) {
          final suite = _workflow.nextManualStep(OrderStatus.confirmed);
          if (suite != null) {
            await repo.advanceOrderTo(o.id, OrderStatus.confirmed, suite);
          }
        }

        messenger.showSnackBar(
          SnackBar(
            content: Text(
              'Commande enregistrée · ${o.itemCount} article'
              '${o.itemCount > 1 ? 's' : ''} — '
              '${directe ? 'en préparation' : 'envoyée en cuisine'}',
            ),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
          ),
        );
      } else {
        await repo.cancelOrder(o.id, 'Erreur de saisie');
        messenger.showSnackBar(
          const SnackBar(
            content: Text('Commande rejetée — rien n\'est parti en cuisine'),
            backgroundColor: AppColors.danger,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(
          content: Text('Action impossible : $e'),
          backgroundColor: AppColors.danger,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Widget _reviewLine(OrderItem it) {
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
                '${it.qty} × ${it.price.toStringAsFixed(2)} DT',
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textMuted,
                ),
              ),
              // TYPE ET SUPPLÉMENTS (« Fraise, + 2 × Nutella ») : c'est ce
              // qu'il faut préparer. En 11 px sur une seule ligne tronquée, un
              // supplément passait à la trappe — et il revient en salle.
              if ((it.note ?? '').trim().isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    it.note!,
                    style: const TextStyle(
                      fontSize: 13.5,
                      height: 1.35,
                      fontWeight: FontWeight.w700,
                      color: AppColors.brand,
                    ),
                  ),
                ),
              // CONSIGNE DU CONVIVE : à relire AVANT de confirmer, c'est là
              // qu'une allergie doit être vue. Encadrée, et non plus une
              // ligne de texte parmi d'autres.
              if (it.clientNote.trim().isNotEmpty)
                Container(
                  margin: const EdgeInsets.only(top: 6),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.tint(AppColors.amber, 0.16),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.warning_amber_rounded,
                        size: 16,
                        color: AppColors.amber,
                      ),
                      const SizedBox(width: 7),
                      Expanded(
                        child: Text(
                          it.clientNote,
                          style: const TextStyle(
                            fontSize: 13,
                            height: 1.35,
                            fontWeight: FontWeight.w700,
                            color: AppColors.amber,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        Text(
          '${it.total.toStringAsFixed(2)} DT',
          style: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: StreamBuilder<List<Order>>(
        stream: _stream,
        builder: (context, snap) {
          final all = snap.data ?? const <Order>[];
          final filtreActif = _workflow.skipReady && _filter == _Filter.served
              ? _Filter.all
              : _filter;
          final shown = all.where(filtreActif.matches).toList();
          final unpaid = all
              .where(
                (o) =>
                    o.status != OrderStatus.paid &&
                    o.status != OrderStatus.cancelled,
              )
              .fold<double>(0, (s, o) => s + o.subtotal);

          final aConfirmer = _aConfirmer(all);
          final encaissable = all.isNotEmpty && all.every(_encaissable);

          // Une PILE : la liste occupe tout l'écran, les deux raccourcis
          // flottent par-dessus. Ils étaient des barres pleine largeur en haut
          // — trois barres empilées repoussaient les produits hors de l'écran,
          // et le geste le plus fréquent du service se trouvait le plus loin
          // du pouce.
          return Stack(
            children: [
              Column(
                children: [
                  _header(all.length, unpaid),
                  _newOrderButton(),
                  // Vider une table d'un geste : erreur de saisie sur toute la
                  // tablée, groupe qui repart. Discret et en dernier — c'est le
                  // seul de ces boutons qu'on ne rattrape pas.
                  if (_annulables(all).isNotEmpty)
                    _cancelAllButton(_annulables(all)),
                  _filters(all),
                  if (snap.connectionState == ConnectionState.waiting)
                    const Expanded(
                      child: Center(
                        child: CircularProgressIndicator(
                          color: AppColors.brand,
                        ),
                      ),
                    )
                  else if (shown.isEmpty)
                    Expanded(
                      child: EmptyState(
                        icon: Icons.receipt_long_outlined,
                        title: filtreActif == _Filter.all
                            ? 'Aucune commande en cours'
                            : 'Aucune commande « ${filtreActif.label.toLowerCase()} »',
                        subtitle: filtreActif == _Filter.all
                            ? 'Cette table est libre. Les commandes déjà réglées '
                                  'sont dans l\'historique, depuis votre profil.'
                            : 'Changez de filtre pour voir les autres commandes.',
                      ),
                    )
                  else
                    // LES PRODUITS DIRECTEMENT, groupés par commande. Le serveur
                    // qui ouvre une table veut savoir ce qu'il doit porter, pas
                    // combien de tickets la table a produits : passer par la liste
                    // des commandes puis par chaque commande faisait deux écrans
                    // avant la première assiette.
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
                        children: [
                          for (final o in shown) ...[
                            _orderGroupHeader(o),
                            const SizedBox(height: 8),
                            if (o.items.isEmpty)
                              const Padding(
                                padding: EdgeInsets.symmetric(vertical: 10),
                                child: Text(
                                  'Aucun article — commande vide.',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w500,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              )
                            else
                              for (final it in o.items) ...[
                                _itemRow(it),
                                const SizedBox(height: 8),
                              ],
                            const SizedBox(height: 14),
                          ],
                        ],
                      ),
                    ),
                ],
              ),

              // RACCOURCIS FLOTTANTS, à portée de pouce. Ils n'apparaissent
              // que lorsqu'ils ont quelque chose à faire : un bouton toujours
              // présent mais inerte se fait ignorer, puis rate le jour où il
              // comptait.
              if (aConfirmer.isNotEmpty)
                Positioned(
                  left: 20,
                  bottom: MediaQuery.of(context).padding.bottom + 20,
                  child: _raccourci(
                    libelle: 'Confirmer ${aConfirmer.length}',
                    icone: Icons.done_all,
                    couleur: AppColors.brand,
                    occupe: _confirming,
                    onTap: () => _confirmAll(aConfirmer),
                  ),
                ),
              if (encaissable)
                Positioned(
                  right: 20,
                  bottom: MediaQuery.of(context).padding.bottom + 20,
                  child: _raccourci(
                    libelle: 'Encaisser ${unpaid.toStringAsFixed(2)} DT',
                    icone: Icons.payments_outlined,
                    couleur: AppColors.success,
                    occupe: _paying,
                    onTap: () => _payAll(all),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  /// Raccourci flottant : pastille allongée, ombre portée, à portée de pouce.
  ///
  /// Allongée et non ronde : « Encaisser 51.00 DT » doit se lire AVANT
  /// l'appui. Une pastille ronde aurait obligé le serveur à ouvrir la table
  /// pour connaître le montant qu'il s'apprête à encaisser.
  Widget _raccourci({
    required String libelle,
    required IconData icone,
    required Color couleur,
    required bool occupe,
    required VoidCallback onTap,
  }) {
    return Material(
      color: couleur,
      borderRadius: BorderRadius.circular(28),
      elevation: 6,
      shadowColor: Colors.black54,
      child: InkWell(
        borderRadius: BorderRadius.circular(28),
        onTap: occupe ? null : onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18),
          child: SizedBox(
            height: 52,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (occupe)
                  const SizedBox(
                    width: 19,
                    height: 19,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: Colors.white,
                    ),
                  )
                else
                  Icon(icone, size: 20, color: Colors.white),
                const SizedBox(width: 9),
                Text(
                  libelle,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _header(int count, double unpaid) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        24,
        MediaQuery.of(context).padding.top + 14,
        24,
        18,
      ),
      decoration: const BoxDecoration(
        color: AppColors.bgDeep,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: Row(
        children: [
          const DeepBackButton(),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Table ${widget.tableLabel.replaceFirst('T', '')}',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                Text(
                  '$count commande${count > 1 ? 's' : ''} en cours'
                  '${unpaid > 0 ? ' · ${unpaid.toStringAsFixed(2)} DT à encaisser' : ''}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// « Prendre la commande » — le serveur ouvre lui-même une commande pour
  /// cette table, sans attendre que le client la passe depuis son téléphone.
  Widget _newOrderButton() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 14),
      child: Column(
        children: [
          _boutonPrendreCommande(),
          const SizedBox(height: 10),
          // LE PASSE-PLAT, en second et discret : la saisie reste le geste
          // normal. Il devient la seule voie quand le restaurant est hors
          // ligne et le convive en 4G — sa commande ne peut alors atteindre la
          // cuisine que par l'écran.
          SizedBox(
            width: double.infinity,
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(15),
              child: InkWell(
                borderRadius: BorderRadius.circular(15),
                onTap: _creating ? null : _scannerCommande,
                child: Container(
                  height: 46,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(color: AppColors.lineStrong),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.qr_code_scanner,
                        size: 18,
                        color: AppColors.textSecondary,
                      ),
                      SizedBox(width: 8),
                      Text(
                        'Scanner la commande du client',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _boutonPrendreCommande() {
    return SizedBox(
      width: double.infinity,
      child: Material(
        color: AppColors.brand,
        borderRadius: BorderRadius.circular(15),
        child: InkWell(
          borderRadius: BorderRadius.circular(15),
          onTap: _creating ? null : _newOrder,
          child: SizedBox(
            height: 50,
            child: Center(
              child: _creating
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: Colors.white,
                      ),
                    )
                  : const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.add, size: 19, color: Colors.white),
                        SizedBox(width: 8),
                        Text(
                          'Prendre la commande',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }

  /// Récapitulatif d'encaissement : le total de la table, le total de CHAQUE
  /// commande et le prix de chaque produit — défilement vertical pour tout
  /// voir — puis la confirmation qui passe toutes les commandes « Payée ».
  Future<void> _payAll(List<Order> orders) async {
    final total = orders.fold<double>(0, (s, o) => s + o.subtotal);
    final messenger = ScaffoldMessenger.of(context);
    final repo = ServerRepo.instance;

    final ok = await showDialog<bool>(
      context: context,
      builder: (dialog) => Dialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        insetPadding: const EdgeInsets.symmetric(horizontal: 22, vertical: 40),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Encaisser la table '
                '${widget.tableLabel.replaceFirst('T', '')}',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                '${orders.length} commande${orders.length > 1 ? 's' : ''} '
                'prête${orders.length > 1 ? 's' : ''} à régler',
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 14),
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(dialog).size.height * .5,
                ),
                child: ListView.separated(
                  shrinkWrap: true,
                  padding: EdgeInsets.zero,
                  itemCount: orders.length,
                  separatorBuilder: (_, _) => const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Divider(height: 1, color: AppColors.surfaceHi),
                  ),
                  itemBuilder: (_, i) => _payAllOrderBlock(orders[i]),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  const Text(
                    'Total de la table',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '${total.toStringAsFixed(2)} DT',
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      color: AppColors.brand,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(dialog).pop(false),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(50),
                        side: const BorderSide(color: AppColors.surfaceHi),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text(
                        'Annuler',
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      onPressed: () => Navigator.of(dialog).pop(true),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.success,
                        minimumSize: const Size.fromHeight(50),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text(
                        'Encaisser tout',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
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
    );
    if (ok != true || !mounted) return;

    setState(() => _paying = true);
    try {
      // Encaissements SÉQUENTIELS : si l'un échoue (transition refusée), les
      // suivants ne partent pas et l'erreur dit où on en est.
      for (final o in orders) {
        // Les étapes retirées du parcours sont franchies au passage.
        await repo.advanceOrderTo(o.id, o.status, OrderStatus.paid);
      }
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            'Table encaissée · ${total.toStringAsFixed(2)} DT — '
            '${orders.length} commande${orders.length > 1 ? 's' : ''}',
          ),
          backgroundColor: AppColors.success,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(
          content: Text('Encaissement impossible : $e'),
          backgroundColor: AppColors.danger,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _paying = false);
    }
  }

  /// Une commande du récapitulatif : son numéro, son total, puis chaque
  /// produit avec quantité et prix.
  Widget _payAllOrderBlock(Order o) {
    final items = o.items.where((i) => !i.isRejected).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'Commande #${o.number}',
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const Spacer(),
            Text(
              '${o.subtotal.toStringAsFixed(2)} DT',
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: AppColors.brand,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        for (final it in items)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '${it.qty} × ${it.name}'
                    '${(it.note ?? '').trim().isNotEmpty ? ' (${it.note})' : ''}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textMuted,
                    ),
                  ),
                ),
                Text(
                  '${it.total.toStringAsFixed(2)} DT',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  /// Chips de filtre avec le compteur de chaque statut.
  Widget _filters(List<Order> all) {
    return SizedBox(
      height: 38,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 0),
        children: [
          // Restaurant sans etape « Prete » : le filtre correspondant ne
          // renverrait jamais rien — il annoncerait une etape retiree.
          for (final f in _Filter.values)
            if (!(_workflow.skipReady && f == _Filter.served)) ...[
              _chip(f, all.where(f.matches).length),
              const SizedBox(width: 9),
            ],
        ],
      ),
    );
  }

  Widget _chip(_Filter f, int count) {
    final on = f == _filter;
    return Material(
      color: on ? AppColors.brand : AppColors.surface,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => setState(() => _filter = f),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Center(
            child: Text(
              count > 0 ? '${f.label} · $count' : f.label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: on ? Colors.white : AppColors.textMuted,
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Les commandes qui attendent la confirmation du serveur.
  List<Order> _aConfirmer(List<Order> all) =>
      all.where((o) => o.status == OrderStatus.pendingConfirmation).toList();

  /// Confirme toutes les commandes en attente de la table.
  ///
  /// CONFIRMATIONS SÉQUENTIELLES : si l'une est refusée (elle vient d'être
  /// confirmée par un collègue, annulée par le client), les suivantes ne
  /// partent pas et l'erreur dit où on en est. En parallèle, on ne saurait pas
  /// lesquelles ont abouti.
  ///
  /// Rien n'est demandé avant : confirmer est réversible (la commande
  /// s'annule), contrairement à un encaissement. C'est le geste qu'un serveur
  /// pose vingt fois par service — un dialogue à chaque fois serait un péage.
  Future<void> _confirmAll(List<Order> orders) async {
    if (_confirming) return;
    final messenger = ScaffoldMessenger.of(context);
    final repo = ServerRepo.instance;

    setState(() => _confirming = true);
    try {
      for (final o in orders) {
        await repo.advanceOrder(o.id, OrderStatus.confirmed);
        // Restaurant SANS étape de confirmation : la commande ne doit pas
        // s'arrêter là — elle rejoint l'étape suivante encore active.
        if (_workflow.skipConfirmation) {
          final suite = _workflow.nextManualStep(OrderStatus.confirmed);
          if (suite != null) {
            await repo.advanceOrderTo(o.id, OrderStatus.confirmed, suite);
          }
        }
      }
      await repo.refreshAll();
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            '${orders.length} commande${orders.length > 1 ? 's' : ''} '
            'confirmée${orders.length > 1 ? 's' : ''} — en cuisine',
          ),
          backgroundColor: AppColors.success,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(
          content: Text('Confirmation impossible : $e'),
          backgroundColor: AppColors.danger,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _confirming = false);
    }
  }

  /// Les commandes encore annulables : tout sauf payé et déjà annulé.
  /// Une commande encaissée ne s'annule pas — elle se rembourse.
  List<Order> _annulables(List<Order> all) => all
      .where(
        (o) =>
            o.status != OrderStatus.paid && o.status != OrderStatus.cancelled,
      )
      .toList();

  /// « Annuler tout » — volontairement en retrait : bordé, pas rempli.
  ///
  /// Les deux autres gestes de masse font avancer le service ; celui-ci le
  /// défait. Lui donner le même poids visuel qu'« Encaisser » inviterait à
  /// l'appuyer par réflexe.
  Widget _cancelAllButton(List<Order> orders) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 14),
      child: SizedBox(
        width: double.infinity,
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(15),
          child: InkWell(
            borderRadius: BorderRadius.circular(15),
            onTap: _cancelling ? null : () => _cancelAll(orders),
            child: Container(
              height: 46,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(15),
                border: Border.all(
                  color: AppColors.tint(AppColors.danger, 0.45),
                ),
              ),
              child: Center(
                child: _cancelling
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: AppColors.danger,
                        ),
                      )
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.close,
                            size: 17,
                            color: AppColors.danger,
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              'Annuler tout · ${orders.length} commande'
                              '${orders.length > 1 ? 's' : ''}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: AppColors.danger,
                              ),
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Annule toutes les commandes en cours de la table.
  ///
  /// LE MOTIF EST DEMANDÉ, pas optionnel : il remplit `orders.cancel_reason`,
  /// que le back-office agrège dans ses statistiques. Une tablée annulée sans
  /// motif, c'est une soirée qu'on ne saura pas expliquer le lendemain.
  ///
  /// Le choix du motif VAUT confirmation : un second dialogue « êtes-vous
  /// sûr ? » après avoir choisi « Client parti » ne ferait qu'apprendre à
  /// appuyer sans lire.
  Future<void> _cancelAll(List<Order> orders) async {
    if (_cancelling) return;
    final messenger = ScaffoldMessenger.of(context);
    final repo = ServerRepo.instance;

    final motif = await showDialog<String>(
      context: context,
      builder: (dialog) => SimpleDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Text(
          'Annuler les ${orders.length} commandes '
          'de la table ${widget.tableLabel.replaceFirst('T', '')} ?',
          style: const TextStyle(
            fontSize: 16.5,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(24, 0, 24, 12),
            child: Text(
              'Choisissez le motif — il part dans les statistiques du '
              'back-office. Les plats déjà en cuisine ne reviendront pas.',
              style: TextStyle(
                fontSize: 12.5,
                height: 1.45,
                fontWeight: FontWeight.w500,
                color: AppColors.textMuted,
              ),
            ),
          ),
          for (final r in ServerRepo.cancelReasons)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(dialog, r),
              child: Text(
                r,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(dialog),
            child: const Text(
              'Retour',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.textMuted,
              ),
            ),
          ),
        ],
      ),
    );
    if (motif == null || !mounted) return;

    setState(() => _cancelling = true);
    try {
      // Séquentiel : si l'une est refusée (encaissée entre-temps), les
      // suivantes ne partent pas et l'erreur dit où on en est.
      for (final o in orders) {
        await repo.cancelOrder(o.id, motif);
      }
      await repo.refreshAll();
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            '${orders.length} commande${orders.length > 1 ? 's' : ''} '
            'annulée${orders.length > 1 ? 's' : ''} · $motif',
          ),
          backgroundColor: AppColors.danger,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(
          content: Text('Annulation impossible : $e'),
          backgroundColor: AppColors.danger,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _cancelling = false);
    }
  }

  /// En-tête d'un groupe de produits : DE QUI vient cette commande.
  ///
  /// Le nom des convives passe avant le numéro : quand trois téléphones ont
  /// commandé sur la même table, c'est « Sonia » qui permet de poser la bonne
  /// assiette devant la bonne personne — pas « #47 ». Un appui ouvre le détail,
  /// où se trouvent les actions (accepter, encaisser, annuler).
  Widget _orderGroupHeader(Order o) {
    final noms = o.participants
        .map((p) => p.name.trim())
        .where((n) => n.isNotEmpty)
        .toList();
    final titre = noms.isEmpty ? 'Commande #${o.number}' : noms.join(' · ');

    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(15),
      child: InkWell(
        borderRadius: BorderRadius.circular(15),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => OrderDetailScreen(orderId: o.id)),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(13, 11, 11, 11),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      titre,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '#${o.number} · ${o.itemCount} article'
                      '${o.itemCount > 1 ? 's' : ''} · '
                      '${o.subtotal.toStringAsFixed(2)} DT · '
                      '${_timeAgo(o.placedAt)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              StatusBadge(o.status, workflow: _workflow),
              const Icon(
                Icons.chevron_right,
                size: 19,
                color: AppColors.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Une ligne de produit : la photo, la quantité, les consignes.
  Widget _itemRow(OrderItem item) {
    // Consignes empilées : la note de saisie (variante, supplément) puis celle
    // du convive (« sans oignons », une allergie) — c'est la seconde qui peut
    // renvoyer une assiette en cuisine.
    final consignes = [
      if ((item.note ?? '').trim().isNotEmpty) item.note!.trim(),
      if (item.clientNote.trim().isNotEmpty) '💬 ${item.clientNote.trim()}',
    ];

    return Opacity(
      opacity: item.isRejected ? 0.45 : 1,
      child: Container(
        padding: const EdgeInsets.all(9),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(15),
          // Ajout du client en attente de décision : cadre ambre, comme dans
          // le détail de la commande.
          border: item.isPending
              ? Border.all(color: AppColors.amber, width: 1.3)
              : null,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppImage(item.image, width: 46, height: 46, radius: 12),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${item.qty} × ${item.name}',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: item.isRejected
                          ? AppColors.textMuted
                          : AppColors.textPrimary,
                      decoration: item.isRejected
                          ? TextDecoration.lineThrough
                          : null,
                    ),
                  ),
                  // Le convive, quand la commande en compte plusieurs : deux
                  // personnes sur un même ticket, ce nom dit devant qui poser
                  // l'assiette.
                  if (item.dinerName.trim().isNotEmpty) ...[
                    const SizedBox(height: 1),
                    Text(
                      item.dinerName,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                  for (final c in consignes) ...[
                    const SizedBox(height: 3),
                    Text(
                      c,
                      style: const TextStyle(
                        fontSize: 11.5,
                        height: 1.35,
                        fontWeight: FontWeight.w500,
                        color: AppColors.amber,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '${item.total.toStringAsFixed(2)} DT',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.brand,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _timeAgo(DateTime d) {
    final diff = DateTime.now().difference(d);
    if (diff.inMinutes < 1) return "à l'instant";
    if (diff.inMinutes < 60) return 'il y a ${diff.inMinutes} min';
    if (diff.inHours < 24) return 'il y a ${diff.inHours} h';
    return 'il y a ${diff.inDays} j';
  }
}
