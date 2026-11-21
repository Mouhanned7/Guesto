import 'package:drift/drift.dart';
import 'package:guesto_core/guesto_core.dart';

import 'base.dart';
import 'catalogue.dart';
import 'depot_base.dart';

/// Une quantité de plat dont la cuisine a été prévenue puis qu'on retire : le
/// bon d'ANNULATION doit partir au poste concerné.
typedef PlatAnnule = ({
  String? produitId,
  String nom,
  int quantite,
  String? note,
});

typedef SurAnnulationEnvoyee = Future<void> Function(
  Commande commande,
  List<PlatAnnule> plats,
  Acteur? acteur,
  String motif,
);

/// Commandes et lignes : ouvrir une vente, ajouter, modifier, remiser,
/// annuler, déplacer, regrouper, avancer dans le cycle.
///
/// Chaque méthode reprend une fonction SQL de la branche `10/9Brache` (nommée
/// en commentaire) et les gardes de `guesto_core`. Tout est écrit dans UNE
/// transaction : donnée, total recalculé, journal et outbox ensemble.
///
/// DROITS : chaque geste vérifie le rôle de l'acteur (`ActionCaisse`). Un
/// acteur `null` est le « compte du restaurant » (tous les droits). Un geste
/// refusé lève [DroitInsuffisant] : l'écran demande alors le PIN d'un
/// responsable, qui est passé en `autorisePar` et inscrit au journal.
class CommandesDepot extends DepotBase {
  CommandesDepot(super.db, this.catalogue, {super.horloge});

  final Catalogue catalogue;

  /// Branchés par le stock et les tickets (dépendances circulaires évitées).
  SurAnnulationEnvoyee? surAnnulationEnvoyee;
  Future<void> Function(String commandeId)? surCommandePayee;

  // ── Lecture ───────────────────────────────────────────────────────────────

  Future<Commande> lire(String id) =>
      (db.select(db.orders)..where((o) => o.id.equals(id))).getSingle();

  Stream<Commande> suivre(String id) =>
      (db.select(db.orders)..where((o) => o.id.equals(id))).watchSingle();

  Future<List<LigneCommandeLocale>> lignes(String commandeId) =>
      (db.select(db.orderItems)
            ..where((l) => l.commandeId.equals(commandeId))
            ..orderBy([
              (l) => OrderingTerm.asc(l.creeLe),
              (_) => OrderingTerm.asc(const CustomExpression<int>('rowid')),
            ]))
          .get();

  Stream<List<LigneCommandeLocale>> suivreLignes(String commandeId) =>
      (db.select(db.orderItems)
            ..where((l) => l.commandeId.equals(commandeId))
            ..orderBy([
              (l) => OrderingTerm.asc(l.creeLe),
              (_) => OrderingTerm.asc(const CustomExpression<int>('rowid')),
            ]))
          .watch();

  Stream<List<TableSalle>> suivreTables() =>
      (db.select(db.salleTables)
            ..where((t) => t.actif.equals(true))
            ..orderBy([(t) => OrderingTerm.asc(t.ordre)]))
          .watch();

  /// Commandes non closes (ni payées ni annulées).
  Stream<List<Commande>> suivreOuvertes() =>
      (db.select(db.orders)
            ..where((o) => o.statut.isNotIn(['paid', 'cancelled']))
            ..orderBy([(o) => OrderingTerm.asc(o.creeLe)]))
          .watch();

  Future<Commande?> ouverteDeTable(String tableId) =>
      (db.select(db.orders)
            ..where(
              (o) =>
                  o.tableId.equals(tableId) &
                  o.statut.isNotIn(['paid', 'cancelled']),
            )
            ..orderBy([(o) => OrderingTerm.desc(o.creeLe)])
            ..limit(1))
          .getSingleOrNull();

  // ── Ouverture ─────────────────────────────────────────────────────────────

  /// `caisse_ouvrir_vente` : la vente naît directement `confirmed` (le
  /// caissier EST le membre du personnel qui confirme).
  ///
  /// Écart assumé avec le SQL : un canal invalide LÈVE une erreur au lieu
  /// d'être avalé en silence (trouvaille n° 6).
  Future<String> ouvrirVente({
    required String tableId,
    int couverts = 1,
    String canal = 'sur_place',
    Acteur? acteur,
  }) async {
    exiger(acteur, ActionCaisse.prendreCommande);
    return db.transaction(() async {
      final table = await (db.select(
        db.salleTables,
      )..where((t) => t.id.equals(tableId))).getSingleOrNull();
      if (table == null) throw const RegleCaisseException('Table introuvable.');
      final reglage = reglerCanal(
        canal: canal,
        fraisParDefaut: catalogue.restaurant?.fraisLivraisonDefaut ?? 0,
      );

      final numero = await _prochainNumero();
      final id = nouvelId();
      final maintenant = horloge();
      await db
          .into(db.orders)
          .insert(
            OrdersCompanion.insert(
              id: id,
              tableId: tableId,
              serveurId: Value(acteur?.id),
              numero: numero,
              statut: Value(StatutCommande.confirmed.valeurSql),
              canal: Value(reglage.canal.valeurSql),
              couverts: Value(couverts < 1 ? 1 : couverts),
              creeLe: maintenant,
              soumisLe: Value(maintenant),
              confirmeLe: Value(maintenant),
            ),
          );
      await consigner(
        'vente',
        commandeId: id,
        motif: 'vente ouverte depuis la caisse',
        acteur: acteur,
      );
      await enfiler('orders', id);
      return id;
    });
  }

  Future<int> _prochainNumero() async {
    final maxNumero = db.orders.numero.max();
    final ligne = await (db.selectOnly(
      db.orders,
    )..addColumns([maxNumero])).getSingle();
    return (ligne.read(maxNumero) ?? 0) + 1;
  }

  // ── Lignes ────────────────────────────────────────────────────────────────

  /// `caisse_ajouter_article` (version `happy-hour.sql:218`) : prix = prix
  /// effectif à cet instant + suppléments ; fusion avec la ligne de même
  /// produit, même note et même prix.
  ///
  /// [variante] : type au choix (exclusif, sans effet sur le prix). [supplements] :
  /// nom → nombre. Le prix des suppléments est RELU dans la carte, jamais pris de
  /// l'appelant. La note composée suit le format de l'app client : `Fraise, + Nutella,
  /// + 2 × Amandes`, suivie de la note libre.
  Future<String> ajouterArticle({
    required String commandeId,
    required String produitId,
    int? quantite,
    String? note,
    String? variante,
    Map<String, int> supplements = const {},
    Acteur? acteur,
  }) async {
    exiger(acteur, ActionCaisse.prendreCommande);
    return db.transaction(() async {
      final commande = await lire(commandeId);
      exigerNoteOuverte(
        StatutCommande.depuisSql(commande.statut),
        message: "Cette note est close : on n'y ajoute plus rien.",
      );
      final produit = catalogue.produit(produitId);
      if (produit == null) {
        throw const RegleCaisseException(
          'Produit introuvable dans votre carte.',
        );
      }

      final qte = quantiteAjout(quantite);
      final composee = _composerNote(produit, variante, supplements, note);
      final prix =
          catalogue.prixPour(produit, horloge()) + composee.supplementsMillimes;

      final existantes =
          await (db.select(db.orderItems)..where(
                (l) =>
                    l.commandeId.equals(commandeId) &
                    l.produitId.equals(produitId) &
                    l.rejetee.equals(false),
              ))
              .get();
      final fusion = existantes.where(
        (l) => lignesFusionnables(
          produitA: produitId,
          noteA: l.note,
          prixA: l.prixUnitaire,
          produitB: produitId,
          noteB: composee.note,
          prixB: prix,
        ),
      );

      final String ligneId;
      if (fusion.isNotEmpty) {
        final l = fusion.first;
        ligneId = l.id;
        await (db.update(db.orderItems)..where((x) => x.id.equals(l.id))).write(
          OrderItemsCompanion(quantite: Value(l.quantite + qte)),
        );
      } else {
        ligneId = nouvelId();
        await db
            .into(db.orderItems)
            .insert(
              OrderItemsCompanion.insert(
                id: ligneId,
                commandeId: commandeId,
                produitId: Value(produitId),
                nom: produit.nom,
                prixUnitaire: prix,
                tauxTva: Value(
                  produit.tauxTva ??
                      catalogue.restaurant?.tvaTauxDefaut ??
                      1900,
                ),
                quantite: Value(qte),
                note: Value(composee.note),
                creeLe: horloge(),
              ),
            );
      }
      await _recalculer(commandeId);
      await consigner(
        'ajout',
        commandeId: commandeId,
        montant: prix * qte,
        motif: '$qte × ${produit.nom} ajouté depuis la caisse',
        acteur: acteur,
      );
      await enfiler('order_items', ligneId);
      return ligneId;
    });
  }

  ({String? note, int supplementsMillimes}) _composerNote(
    Produit produit,
    String? variante,
    Map<String, int> supplements,
    String? noteLibre,
  ) {
    final parties = <String>[];
    final v = variante?.trim() ?? '';
    if (v.isNotEmpty) {
      if (!variantesDe(produit).contains(v)) {
        throw RegleCaisseException(
          'Choix inconnu pour « ${produit.nom} » : $v',
        );
      }
      parties.add(v);
    }
    var extra = 0;
    final offerts = {for (final s in supplementsDe(produit)) s.nom: s};
    for (final e in supplements.entries) {
      if (e.value <= 0) continue;
      final s = offerts[e.key];
      if (s == null) {
        throw RegleCaisseException(
          'Supplément inconnu pour « ${produit.nom} » : ${e.key}',
        );
      }
      final n = e.value > 9 ? 9 : e.value; // même plafond que l'app client
      extra += s.prix * n;
      parties.add(n > 1 ? '+ $n × ${s.nom}' : '+ ${s.nom}');
    }
    final libre = normaliserNote(noteLibre);
    if (libre != null) parties.add(libre);
    return (
      note: parties.isEmpty ? null : parties.join(', '),
      supplementsMillimes: extra,
    );
  }

  /// Charge une ligne ET sa commande, et refuse si la note est close.
  Future<(LigneCommandeLocale, Commande)> _ligneOuverte(
    String ligneId, {
    String message = 'Cette note est close : ses lignes ne changent plus.',
  }) async {
    final l = await (db.select(
      db.orderItems,
    )..where((x) => x.id.equals(ligneId))).getSingleOrNull();
    if (l == null) throw const RegleCaisseException('Ligne introuvable.');
    final c = await lire(l.commandeId);
    exigerNoteOuverte(StatutCommande.depuisSql(c.statut), message: message);
    return (l, c);
  }

  /// `caisse_changer_quantite`. Sans effet (et sans journal) si inchangée.
  ///
  /// DÉCISION (trouvaille n° 5) : la remise en valeur de la ligne SUIT la
  /// quantité (2,500 sur 3 articles → 1,667 sur 2). Descendre sous ce que la
  /// cuisine a déjà reçu est une annulation : droit de responsable, et bon
  /// d'annulation envoyé au poste.
  Future<int> changerQuantite(
    String ligneId,
    int? quantite, {
    Acteur? acteur,
    Acteur? autorisePar,
  }) {
    return db.transaction(() async {
      final qte = exigerQuantiteValide(quantite);
      final (l, c) = await _ligneOuverte(ligneId);
      if (l.quantite == qte) return qte;
      exiger(acteur, ActionCaisse.prendreCommande);
      final sousLEnvoye = qte < l.quantiteEnvoyee;
      if (sousLEnvoye) {
        exiger(
          acteur,
          ActionCaisse.annulerLigneApresEnvoi,
          autorisePar: autorisePar,
        );
      }

      await (db.update(
        db.orderItems,
      )..where((x) => x.id.equals(ligneId))).write(
        OrderItemsCompanion(
          quantite: Value(qte),
          remise: Value(
            remiseApresChangementQuantite(l.remise, l.quantite, qte),
          ),
          quantiteEnvoyee: Value(sousLEnvoye ? qte : l.quantiteEnvoyee),
        ),
      );
      await _recalculer(c.id);
      await consigner(
        'quantite',
        commandeId: c.id,
        motif: '${l.nom} : ${l.quantite} → $qte',
        acteur: acteur,
        autorisePar: sousLEnvoye ? autorisePar : null,
      );
      await enfiler('order_items', ligneId);
      if (sousLEnvoye) {
        await surAnnulationEnvoyee?.call(
          c,
          [
            (
              produitId: l.produitId,
              nom: l.nom,
              quantite: l.quantiteEnvoyee - qte,
              note: l.note,
            ),
          ],
          acteur,
          'quantité réduite',
        );
      }
      return qte;
    });
  }

  /// `annuler_ligne` : motif OBLIGATOIRE ; la ligne reste en base, hors total.
  /// Si la cuisine l'a déjà reçue : droit de responsable + bon d'ANNULATION.
  Future<void> annulerLigne(
    String ligneId,
    String? motif, {
    Acteur? acteur,
    Acteur? autorisePar,
  }) {
    return db.transaction(() async {
      final m = exigerMotifAnnulationLigne(motif);
      final (l, c) = await _ligneOuverte(
        ligneId,
        message: 'Cette note est close : annulez plutôt le règlement.',
      );
      final envoyee = l.quantiteEnvoyee > 0;
      exiger(
        acteur,
        envoyee
            ? ActionCaisse.annulerLigneApresEnvoi
            : ActionCaisse.annulerLigneAvantEnvoi,
        autorisePar: autorisePar,
      );
      await (db.update(
        db.orderItems,
      )..where((x) => x.id.equals(ligneId))).write(
        OrderItemsCompanion(
          rejetee: const Value(true),
          motifAnnulation: Value(m),
        ),
      );
      await _recalculer(c.id);
      await consigner(
        'annulation',
        commandeId: c.id,
        montant: l.prixUnitaire * l.quantite,
        motif: m,
        acteur: acteur,
        autorisePar: envoyee ? autorisePar : null,
      );
      await enfiler('order_items', ligneId);
      if (envoyee) {
        await surAnnulationEnvoyee?.call(
          c,
          [
            (
              produitId: l.produitId,
              nom: l.nom,
              quantite: l.quantiteEnvoyee,
              note: l.note,
            ),
          ],
          acteur,
          m,
        );
      }
    });
  }

  /// Change la NOTE d'une ligne (« sans oignons », « bien cuit »). Les écrans de
  /// poste la relisent aussitôt ; un bon déjà imprimé, lui, ne change pas — la
  /// consigne passe alors de vive voix.
  Future<void> changerNote(String ligneId, String? note, {Acteur? acteur}) {
    return db.transaction(() async {
      final (l, c) = await _ligneOuverte(ligneId);
      exiger(acteur, ActionCaisse.prendreCommande);
      final valeur = normaliserNote(note);
      if (valeur == l.note) return;
      await (db.update(db.orderItems)..where((x) => x.id.equals(ligneId)))
          .write(OrderItemsCompanion(note: Value(valeur)));
      await consigner(
        'note',
        commandeId: c.id,
        motif: '${l.nom} : ${valeur ?? '(sans note)'}',
        acteur: acteur,
      );
      await enfiler('order_items', ligneId);
    });
  }

  /// Annule TOUTE une commande non encaissée (motif obligatoire). Chaque plat est
  /// annulé avec ses propres règles : un plat déjà parti en cuisine demande le
  /// droit d'un responsable et produit un bon d'annulation, comme à la caisse.
  Future<void> annulerCommande(
    String commandeId,
    String? motif, {
    Acteur? acteur,
    Acteur? autorisePar,
  }) {
    return db.transaction(() async {
      final m = exigerMotifAnnulationLigne(motif);
      final c = await lire(commandeId);
      if (c.statutPaiement != StatutPaiement.unpaid.valeurSql) {
        throw const RegleCaisseException(
          'Cette note a déjà un règlement : annulez-le à la caisse.',
        );
      }
      for (final l in await lignes(commandeId)) {
        if (l.rejetee) continue;
        await annulerLigne(l.id, m, acteur: acteur, autorisePar: autorisePar);
      }
      await avancer(commandeId, StatutCommande.cancelled);
      await consigner(
        'annulation_commande',
        commandeId: commandeId,
        motif: m,
        acteur: acteur,
      );
    });
  }

  /// `offrir_ligne` : geste commercial, distinct d'une remise à 100 %.
  Future<void> offrirLigne(
    String ligneId, {
    bool offert = true,
    String? motif,
    Acteur? acteur,
    Acteur? autorisePar,
  }) {
    return db.transaction(() async {
      final (l, c) = await _ligneOuverte(ligneId);
      exiger(acteur, ActionCaisse.offrirLigne, autorisePar: autorisePar);
      await (db.update(db.orderItems)..where((x) => x.id.equals(ligneId)))
          .write(OrderItemsCompanion(offert: Value(offert)));
      await _recalculer(c.id);
      await consigner(
        'offert',
        commandeId: c.id,
        montant: offert ? l.prixUnitaire * l.quantite : 0,
        motif: motif ?? (offert ? 'plat offert' : 'offert annulé'),
        acteur: acteur,
        autorisePar: autorisePar,
      );
      await enfiler('order_items', ligneId);
    });
  }

  /// Pourcentage (centièmes) équivalent à une remise, pour le seuil des droits.
  int _pourcentEquivalent({
    required int base,
    int? montant,
    int? pourcentCentiemes,
  }) {
    if (pourcentCentiemes != null) return pourcentCentiemes;
    if (base <= 0) return 0;
    final m = montant ?? 0;
    return m <= 0 ? 0 : (m * 10000 + base - 1) ~/ base; // arrondi par excès
  }

  void _exigerRemise(
    Acteur? acteur,
    Acteur? autorisePar,
    int pourcentCentiemes,
  ) {
    if (!remiseDemandeAutorisation(acteur?.roleCaisse, pourcentCentiemes)) {
      return;
    }
    final aut = autorisePar?.roleCaisse;
    if (aut == null || !aut.estResponsable) {
      throw DroitInsuffisant(ActionCaisse.remiseLigne);
    }
  }

  /// `remise_ligne` : en valeur ou en pourcentage (centièmes), plafonnée au
  /// brut de la ligne. Un caissier va jusqu'à 10 % ; au-delà, un responsable
  /// doit valider. Renvoie la remise appliquée.
  Future<int> remiseLigne(
    String ligneId, {
    int? montant,
    int? pourcentCentiemes,
    String? motif,
    Acteur? acteur,
    Acteur? autorisePar,
  }) {
    return db.transaction(() async {
      final (l, c) = await _ligneOuverte(ligneId);
      final base = l.prixUnitaire * l.quantite;
      final remise = calculerRemise(
        base: base,
        montant: montant,
        pourcentCentiemes: pourcentCentiemes,
      );
      _exigerRemise(
        acteur,
        autorisePar,
        _pourcentEquivalent(
          base: base,
          montant: montant,
          pourcentCentiemes: pourcentCentiemes,
        ),
      );
      await (db.update(db.orderItems)..where((x) => x.id.equals(ligneId)))
          .write(OrderItemsCompanion(remise: Value(remise)));
      await _recalculer(c.id);
      await consigner(
        'remise',
        commandeId: c.id,
        montant: remise,
        motif: motif ?? 'remise sur une ligne',
        acteur: acteur,
        autorisePar: autorisePar,
      );
      await enfiler('order_items', ligneId);
      return remise;
    });
  }

  /// `remise_commande` : base = lignes après remises de ligne et offerts.
  Future<int> remiseCommande(
    String commandeId, {
    int? montant,
    int? pourcentCentiemes,
    String? motif,
    Acteur? acteur,
    Acteur? autorisePar,
  }) {
    return db.transaction(() async {
      final c = await lire(commandeId);
      exigerNoteOuverte(
        StatutCommande.depuisSql(c.statut),
        message: "Cette note est close : la remise n'est plus possible.",
      );
      final base = sommeLignes(await _lignesCore(commandeId));
      final remise = calculerRemise(
        base: base,
        montant: montant,
        pourcentCentiemes: pourcentCentiemes,
      );
      _exigerRemise(
        acteur,
        autorisePar,
        _pourcentEquivalent(
          base: base,
          montant: montant,
          pourcentCentiemes: pourcentCentiemes,
        ),
      );
      await (db.update(db.orders)..where((o) => o.id.equals(commandeId))).write(
        OrdersCompanion(
          remiseMontant: Value(remise),
          remiseMotif: Value(normaliserNote(motif)),
        ),
      );
      await _recalculer(commandeId);
      await consigner(
        'remise',
        commandeId: commandeId,
        montant: remise,
        motif: motif ?? 'remise sur la note',
        acteur: acteur,
        autorisePar: autorisePar,
      );
      await enfiler('orders', commandeId);
      return remise;
    });
  }

  /// `definir_canal` : sur place, à emporter ou livraison (adresse obligatoire).
  Future<void> definirCanal(
    String commandeId,
    String canal, {
    String? adresse,
    int? frais,
    Acteur? acteur,
  }) async {
    exiger(acteur, ActionCaisse.prendreCommande);
    return db.transaction(() async {
      final c = await lire(commandeId);
      exigerNoteOuverte(
        StatutCommande.depuisSql(c.statut),
        message: 'Cette note est close.',
      );
      final r = reglerCanal(
        canal: canal,
        adresse: adresse,
        frais: frais,
        fraisParDefaut: catalogue.restaurant?.fraisLivraisonDefaut ?? 0,
      );
      await (db.update(db.orders)..where((o) => o.id.equals(commandeId))).write(
        OrdersCompanion(
          canal: Value(r.canal.valeurSql),
          adresseLivraison: Value(r.adresse),
          fraisLivraison: Value(r.frais),
        ),
      );
      await _recalculer(commandeId);
      await consigner(
        'canal',
        commandeId: commandeId,
        montant: r.frais,
        motif: 'canal : ${r.canal.valeurSql}',
        acteur: acteur,
      );
      await enfiler('orders', commandeId);
    });
  }

  // ── Partage de note ───────────────────────────────────────────────────────

  /// Rattache une ligne à un convive (le nom s'affiche sur l'addition partagée).
  /// `null` ou vide : la ligne redevient « sans convive ».
  Future<void> assignerConvive(
    String ligneId,
    String? convive, {
    Acteur? acteur,
  }) async {
    exiger(acteur, ActionCaisse.partagerNote);
    return db.transaction(() async {
      final (l, c) = await _ligneOuverte(ligneId);
      final nom = normaliserNote(convive);
      await (db.update(db.orderItems)..where((x) => x.id.equals(ligneId)))
          .write(OrderItemsCompanion(convive: Value(nom)));
      await consigner(
        'partage',
        commandeId: c.id,
        motif: '${l.nom} → ${nom ?? 'sans convive'}',
        acteur: acteur,
      );
      await enfiler('order_items', ligneId);
    });
  }

  // ── Déplacer, regrouper ───────────────────────────────────────────────────

  /// `transferer_commande` : la commande change de table (même restaurant).
  Future<void> transferer(
    String commandeId,
    String tableId, {
    Acteur? acteur,
  }) async {
    exiger(acteur, ActionCaisse.transfererTable);
    return db.transaction(() async {
      final c = await lire(commandeId);
      exigerNoteOuverte(
        StatutCommande.depuisSql(c.statut),
        message: 'Cette commande est close : elle ne se déplace plus.',
      );
      final ancienne = await (db.select(
        db.salleTables,
      )..where((t) => t.id.equals(c.tableId))).getSingleOrNull();
      final nouvelle =
          await (db.select(db.salleTables)
                ..where((t) => t.id.equals(tableId) & t.actif.equals(true)))
              .getSingleOrNull();
      if (nouvelle == null) {
        throw const RegleCaisseException(
          'Table de destination introuvable dans cet établissement.',
        );
      }
      await (db.update(db.orders)..where((o) => o.id.equals(commandeId))).write(
        OrdersCompanion(tableId: Value(tableId)),
      );
      await consigner(
        'transfert',
        commandeId: commandeId,
        motif: 'déplacée de ${ancienne?.label ?? '?'} vers ${nouvelle.label}',
        acteur: acteur,
      );
      await enfiler('orders', commandeId);
    });
  }

  /// `regrouper_commandes` : les lignes des commandes [sources] passent dans
  /// [cibleId]. Tout ou rien.
  ///
  /// Écarts avec le SQL d'origine : (1) la commande source n'est pas SUPPRIMÉE
  /// mais ANNULÉE et vidée (elle a peut-être déjà été envoyée au cloud, où une
  /// suppression locale ne se propagerait pas) ; (2) sa remise de note s'ajoute
  /// à celle de la cible et ses frais de livraison sont conservés (trouvaille n° 7).
  Future<int> regrouper(
    String cibleId,
    List<String> sources, {
    Acteur? acteur,
  }) async {
    exiger(acteur, ActionCaisse.regrouperTables);
    return db.transaction(() async {
      final cible = await lire(cibleId);
      exigerNoteOuverte(
        StatutCommande.depuisSql(cible.statut),
        message: 'La commande de destination est close.',
      );
      var deplaces = 0;
      var remise = cible.remiseMontant;
      var frais = cible.fraisLivraison;
      final tables = <String>[];
      for (final src in sources) {
        if (src == cibleId) continue;
        final s = await (db.select(
          db.orders,
        )..where((o) => o.id.equals(src))).getSingleOrNull();
        if (s == null || StatutCommande.depuisSql(s.statut).estClose) {
          throw const RegleCaisseException(
            'Une des commandes à regrouper est introuvable ou déjà close.',
          );
        }
        final p = await (db.select(
          db.payments,
        )..where((x) => x.commandeId.equals(src))).get();
        if (p.isNotEmpty) {
          throw const RegleCaisseException(
            'Une des commandes porte déjà un règlement : encaissez-la séparément plutôt que de la regrouper.',
          );
        }
        final t = await (db.select(
          db.salleTables,
        )..where((x) => x.id.equals(s.tableId))).getSingleOrNull();
        tables.add(t?.label ?? '?');
        final n =
            await (db.update(db.orderItems)
                  ..where((x) => x.commandeId.equals(src)))
                .write(OrderItemsCompanion(commandeId: Value(cibleId)));
        deplaces += n;
        remise += s.remiseMontant;
        if (s.fraisLivraison > frais) frais = s.fraisLivraison;
        await (db.update(db.orders)..where((o) => o.id.equals(src))).write(
          OrdersCompanion(
            statut: Value(StatutCommande.cancelled.valeurSql),
            annuleLe: Value(horloge()),
            total: const Value(0),
            remiseMontant: const Value(0),
            fraisLivraison: const Value(0),
          ),
        );
        await enfiler('orders', src);
        final lignes = await (db.select(
          db.orderItems,
        )..where((x) => x.commandeId.equals(cibleId))).get();
        for (final l in lignes) {
          await enfiler('order_items', l.id);
        }
      }
      await (db.update(db.orders)..where((o) => o.id.equals(cibleId))).write(
        OrdersCompanion(
          remiseMontant: Value(remise),
          fraisLivraison: Value(frais),
        ),
      );
      await _recalculer(cibleId);
      await consigner(
        'regroupement',
        commandeId: cibleId,
        motif:
            '$deplaces article(s) repris de : ${tables.isEmpty ? '—' : tables.join(', ')}',
        acteur: acteur,
      );
      return deplaces;
    });
  }

  // ── Cycle ─────────────────────────────────────────────────────────────────

  /// Fait avancer la commande jusqu'à [vers] en ENCHAÎNANT les étapes
  /// intermédiaires (jamais de saut : `cheminVers`), chacune horodatée.
  ///
  /// DÉCISION (trouvaille n° 11) : une note déjà soldée qui atteint `served`
  /// passe aussitôt `paid`, sinon une commande payée d'avance ne se
  /// terminerait jamais.
  Future<void> avancer(String commandeId, StatutCommande vers) {
    return db.transaction(() async {
      final c = await lire(commandeId);
      final de = StatutCommande.depuisSql(c.statut);
      final List<StatutCommande> chemin;
      try {
        chemin = cheminVers(de, vers);
      } on ArgumentError catch (e) {
        throw RegleCaisseException('${e.message}');
      }
      final chaine = [...chemin];
      if (chaine.isNotEmpty &&
          chaine.last == StatutCommande.served &&
          c.statutPaiement == StatutPaiement.paid.valeurSql) {
        chaine.add(StatutCommande.paid);
      }
      final maintenant = horloge();
      for (final etape in chaine) {
        await (db.update(
          db.orders,
        )..where((o) => o.id.equals(commandeId))).write(switch (etape) {
          StatutCommande.pendingConfirmation => OrdersCompanion(
            statut: Value(etape.valeurSql),
            soumisLe: Value(maintenant),
          ),
          StatutCommande.confirmed => OrdersCompanion(
            statut: Value(etape.valeurSql),
            confirmeLe: Value(maintenant),
          ),
          StatutCommande.preparing => OrdersCompanion(
            statut: Value(etape.valeurSql),
            preparationLe: Value(maintenant),
          ),
          StatutCommande.served => OrdersCompanion(
            statut: Value(etape.valeurSql),
            serviLe: Value(maintenant),
          ),
          StatutCommande.paid => OrdersCompanion(
            statut: Value(etape.valeurSql),
            payeLe: Value(maintenant),
            statutPaiement: Value(StatutPaiement.paid.valeurSql),
          ),
          StatutCommande.cancelled => OrdersCompanion(
            statut: Value(etape.valeurSql),
            annuleLe: Value(maintenant),
          ),
          StatutCommande.selection => OrdersCompanion(
            statut: Value(etape.valeurSql),
          ),
        });
      }
      await enfiler('orders', commandeId);
      if (chaine.contains(StatutCommande.paid)) {
        await surCommandePayee?.call(commandeId);
      }
    });
  }

  // ── Écran de poste (cuisine, bar) ─────────────────────────────────────────

  /// Ce qu'un poste doit préparer : les lignes ENVOYÉES et pas encore prêtes,
  /// des commandes en cours, regroupées par commande (la plus ancienne d'abord).
  /// Un poste sans catégorie voit tout le menu. Sur une commande déjà servie,
  /// seuls comptent les plats ajoutés après le service.
  Future<
    List<
      ({Commande commande, String tableLabel, List<LigneCommandeLocale> lignes})
    >
  >
  bonsDuPoste(String stationId, {bool faites = false}) async {
    final st =
        await (db.select(db.stations)
              ..where((x) => x.id.equals(stationId) & x.actif.equals(true)))
            .getSingleOrNull();
    if (st == null) throw const RegleCaisseException('Poste inconnu.');
    final cats = {
      for (final c in st.categories.split(','))
        if (c.trim().isNotEmpty) c.trim(),
    };
    final cmds =
        await (db.select(db.orders)
              ..where(
                (o) => o.statut.isIn(['confirmed', 'preparing', 'served']),
              )
              ..orderBy([(o) => OrderingTerm.asc(o.confirmeLe)]))
            .get();
    final sortie =
        <
          ({
            Commande commande,
            String tableLabel,
            List<LigneCommandeLocale> lignes,
          })
        >[];
    for (final c in cmds) {
      final lignes = <LigneCommandeLocale>[];
      for (final l in await this.lignes(c.id)) {
        if (l.rejetee) continue;
        // « À préparer » : envoyé et pas encore prêt. Historique : déjà prêt.
        if (faites
            ? l.quantitePrete <= 0
            : l.quantiteEnvoyee <= l.quantitePrete) {
          continue;
        }
        if (cats.isNotEmpty) {
          final cat = l.produitId == null
              ? null
              : catalogue.produit(l.produitId!)?.categorieId;
          if (cat == null || !cats.contains(cat)) continue;
        }
        if (!faites &&
            c.statut == 'served' &&
            c.serviLe != null &&
            !l.creeLe.isAfter(c.serviLe!)) {
          continue;
        }
        lignes.add(l);
      }
      if (lignes.isEmpty) continue;
      final t = await (db.select(
        db.salleTables,
      )..where((x) => x.id.equals(c.tableId))).getSingleOrNull();
      sortie.add((commande: c, tableLabel: t?.label ?? '?', lignes: lignes));
    }
    return sortie;
  }

  /// Défait un « prêt » : une assiette rayée par erreur repart « à préparer ».
  /// Comme en ligne, une commande déjà passée « Prête » le RESTE : le cycle de
  /// commande n'autorise aucun retour en arrière (le serveur est prévenu de vive
  /// voix — l'écran de poste l'affiche).
  Future<void> annulerPret(String ligneId, {int unites = 1}) {
    return db.transaction(() async {
      final l = await (db.select(
        db.orderItems,
      )..where((x) => x.id.equals(ligneId))).getSingleOrNull();
      if (l == null) throw const RegleCaisseException('Ligne introuvable.');
      if (l.quantitePrete <= 0) {
        throw const RegleCaisseException("Cette assiette n'était pas prête.");
      }
      final nouvelle = (l.quantitePrete - unites).clamp(0, l.quantitePrete);
      await (db.update(db.orderItems)..where((x) => x.id.equals(ligneId)))
          .write(OrderItemsCompanion(quantitePrete: Value(nouvelle)));
      await enfiler('order_items', ligneId);
    });
  }

  /// Marque [unites] assiettes d'une ligne comme PRÊTES (jamais plus que ce qui a
  /// été envoyé). Quand TOUTES les lignes de la commande sont prêtes, elle passe
  /// « Prête » (en enchaînant les étapes intermédiaires). Renvoie `true` si la
  /// commande vient de passer « Prête ».
  Future<bool> marquerPret(String ligneId, {int unites = 1}) {
    return db.transaction(() async {
      if (unites < 1) {
        throw const RegleCaisseException('Au moins une assiette.');
      }
      final l = await (db.select(
        db.orderItems,
      )..where((x) => x.id.equals(ligneId))).getSingleOrNull();
      if (l == null) throw const RegleCaisseException('Ligne introuvable.');
      if (l.rejetee) {
        throw const RegleCaisseException('Cette ligne est annulée.');
      }
      final nouvelle = l.quantitePrete + unites;
      if (nouvelle > l.quantiteEnvoyee) {
        throw const RegleCaisseException(
          "Plus d'assiettes prêtes que d'assiettes envoyées.",
        );
      }
      await (db.update(db.orderItems)..where((x) => x.id.equals(ligneId)))
          .write(OrderItemsCompanion(quantitePrete: Value(nouvelle)));
      await enfiler('order_items', ligneId);
      final c = await lire(l.commandeId);
      final toutes = await lignes(c.id);
      final pret = toutes
          .where((x) => !x.rejetee)
          .every((x) => x.quantitePrete >= x.quantite);
      final statut = StatutCommande.depuisSql(c.statut);
      if (pret &&
          (statut == StatutCommande.confirmed ||
              statut == StatutCommande.preparing)) {
        await avancer(c.id, StatutCommande.served);
        return true;
      }
      return false;
    });
  }

  // ── Total ─────────────────────────────────────────────────────────────────

  Future<List<LigneCommande>> _lignesCore(String commandeId) async => [
    for (final l in await lignes(commandeId))
      LigneCommande(
        prixUnitaire: l.prixUnitaire,
        quantite: l.quantite,
        remise: l.remise,
        offerte: l.offert,
        rejetee: l.rejetee,
        tauxTvaCentiemes: l.tauxTva,
        convive: l.convive,
      ),
  ];

  /// Lignes de la commande au format du paquet de règles.
  Future<List<LigneCommande>> lignesCore(String commandeId) =>
      _lignesCore(commandeId);

  /// `recalculer_total_commande` : le total est TOUJOURS recalculé par
  /// [totalCommande], jamais cumulé à la main.
  Future<void> _recalculer(String commandeId) async {
    final c = await lire(commandeId);
    final total = totalCommande(
      await _lignesCore(commandeId),
      remiseCommande: c.remiseMontant,
      fraisLivraison: c.fraisLivraison,
    );
    await (db.update(db.orders)..where((o) => o.id.equals(commandeId))).write(
      OrdersCompanion(total: Value(total)),
    );
    await enfiler('orders', commandeId);
  }

  /// Ventilation de TVA de la commande (tickets et Z). Les frais de livraison
  /// y figurent, au taux par défaut du restaurant (décision n° 1).
  Future<List<VentilationTva>> ventilation(String commandeId) async {
    final c = await lire(commandeId);
    return ventilationTva(
      await _lignesCore(commandeId),
      remiseCommande: c.remiseMontant,
      fraisLivraison: c.fraisLivraison,
      tauxFraisCentiemes: catalogue.restaurant?.tvaTauxDefaut ?? 1900,
    );
  }
}
