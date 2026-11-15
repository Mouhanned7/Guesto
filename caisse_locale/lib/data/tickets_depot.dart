import 'package:drift/drift.dart';
import 'package:guesto_core/guesto_core.dart';

import '../impression/tickets.dart';
import 'base.dart';
import 'catalogue.dart';
import 'commandes_depot.dart';
import 'depot_base.dart';
import 'impression_depot.dart';
import 'reglages_depot.dart';
import 'session_depot.dart';

/// Ce qu'un envoi en cuisine a produit.
class EnvoiCuisine {
  const EnvoiCuisine({
    required this.bons,
    required this.plats,
    required this.nonRoutes,
  });

  /// Nombre de bons mis en file (un par poste concerné).
  final int bons;

  /// Nombre de plats (unités) envoyés, tous postes confondus.
  final int plats;

  /// Lignes qu'AUCUN poste ne couvre : elles n'ont été envoyées nulle part.
  final int nonRoutes;
}

/// Tout ce qui sort sur papier : bons de poste (cuisine, bar…), addition,
/// rapports X/Z, ticket de test. Chaque document est mis en file dans la
/// transaction du geste qui le produit.
class TicketsDepot extends DepotBase {
  TicketsDepot(
    super.db,
    this.commandes,
    this.session,
    this.impression,
    this.reglages,
    this.catalogue, {
    super.horloge,
  }) {
    commandes.surAnnulationEnvoyee = _bonAnnulation;
  }

  final CommandesDepot commandes;
  final SessionDepot session;
  final ImpressionDepot impression;
  final ReglagesDepot reglages;
  final Catalogue catalogue;

  String get _fuseau => catalogue.restaurant?.fuseau ?? 'Africa/Tunis';

  // ── Bons de poste ─────────────────────────────────────────────────────────

  Set<String> _csv(String v) => {
    for (final s in v.split(','))
      if (s.trim().isNotEmpty) s.trim(),
  };

  Future<List<StationLocale>> _stationsImprimantes() =>
      (db.select(db.stations)
            ..where((s) => s.actif.equals(true))
            ..orderBy([(s) => OrderingTerm.asc(s.ordre)]))
          .get()
          .then(
            (l) => [
              // Un poste imprimante sans imprimante configurée ne reçoit rien ; un
              // poste « écran » reçoit ses lignes sans impression.
              for (final s in l)
                if (s.genre == 'display' || s.imprimante.isNotEmpty) s,
            ],
          );

  bool _couvre(StationLocale s, LigneCommandeLocale l) {
    final categories = _csv(s.categories);
    if (categories.isEmpty) return true; // tableau vide = tout le menu
    final cat = l.produitId == null
        ? null
        : catalogue.produit(l.produitId!)?.categorieId;
    return cat != null && categories.contains(cat);
  }

  /// Lignes dont une partie reste à envoyer : quantité > déjà envoyée.
  Future<List<LigneCommandeLocale>> _aEnvoyer(String commandeId) async => [
    for (final l in await commandes.lignes(commandeId))
      if (!l.rejetee && l.quantite > l.quantiteEnvoyee) l,
  ];

  /// Plats pas encore envoyés (pour le badge du bouton).
  Stream<int> suivreAEnvoyer(String commandeId) => commandes
      .suivreLignes(commandeId)
      .map(
        (ls) => ls
            .where((l) => !l.rejetee)
            .fold<int>(
              0,
              (a, l) => a + (l.quantite - l.quantiteEnvoyee).clamp(0, 1 << 30),
            ),
      );

  /// Envoie en cuisine / au bar ce qui n'est pas encore parti. Chaque poste
  /// reçoit SEULEMENT ses lignes (par catégorie). Un plat ajouté après un
  /// premier envoi ne réimprime que la différence. Un geste = une transaction :
  /// bons en file et lignes marquées ensemble, jamais l'un sans l'autre.
  Future<EnvoiCuisine> envoyerEnCuisine(
    String commandeId, {
    Acteur? acteur,
  }) async {
    exiger(acteur, ActionCaisse.envoyerEnCuisine);
    return db.transaction(() async {
      final commande = await commandes.lire(commandeId);
      final a = await _aEnvoyer(commandeId);
      if (a.isEmpty) {
        throw const RegleCaisseException('Rien à envoyer en cuisine.');
      }

      final table = await (db.select(
        db.salleTables,
      )..where((t) => t.id.equals(commande.tableId))).getSingle();
      final postes = await _stationsImprimantes();
      if (postes.isEmpty) {
        throw const RegleCaisseException(
          "Aucun poste d'impression n'est configuré.",
        );
      }

      final maintenant = horloge();
      var bons = 0;
      var plats = 0;
      final envoyees = <String>{};
      for (final p in postes) {
        final siennes = a.where((l) => _couvre(p, l)).toList();
        if (siennes.isEmpty) continue;
        final doc = bonDeStation(
          station: p.nom,
          commande: commande,
          tableLabel: table.label,
          lignes: [
            for (final l in siennes)
              (
                nom: l.nom,
                quantite: l.quantite - l.quantiteEnvoyee,
                note: l.note,
              ),
          ],
          fuseau: _fuseau,
          maintenant: maintenant,
          serveur: acteur?.nom,
        );
        if (p.genre != 'display') {
          await impression.enfilerDocument(
            genre: 'bon',
            cible: p.id,
            titre: '${p.nom} · ${table.label} · n°${numeroAffiche(commande)}',
            document: doc,
          );
        }
        bons++;
        for (final l in siennes) {
          envoyees.add(l.id);
        }
      }
      for (final l in a.where((l) => envoyees.contains(l.id))) {
        plats += l.quantite - l.quantiteEnvoyee;
        await (db.update(db.orderItems)..where((x) => x.id.equals(l.id))).write(
          OrderItemsCompanion(quantiteEnvoyee: Value(l.quantite)),
        );
        await enfiler('order_items', l.id);
      }
      final nonRoutes = a.where((l) => !envoyees.contains(l.id)).length;
      if (bons == 0) {
        throw const RegleCaisseException(
          "Aucun poste ne couvre ces plats : rien n'a été envoyé.",
        );
      }
      await consigner(
        'envoi_cuisine',
        commandeId: commandeId,
        motif: '$plats plat(s) · $bons bon(s)',
        acteur: acteur,
      );
      return EnvoiCuisine(bons: bons, plats: plats, nonRoutes: nonRoutes);
    });
  }

  /// Bon d'ANNULATION vers les postes qui avaient reçu le plat. Appelé par
  /// `CommandesDepot` dans la transaction de l'annulation.
  Future<void> _bonAnnulation(
    Commande commande,
    List<PlatAnnule> plats,
    Acteur? acteur,
    String motif,
  ) async {
    final table = await (db.select(
      db.salleTables,
    )..where((t) => t.id.equals(commande.tableId))).getSingle();
    final postes = await _stationsImprimantes();
    for (final p in postes) {
      final siens = [
        for (final pl in plats)
          if (_couvreProduit(p, pl.produitId))
            (nom: pl.nom, quantite: pl.quantite, note: pl.note),
      ];
      if (siens.isEmpty || p.genre == 'display') continue;
      await impression.enfilerDocument(
        genre: 'bon',
        cible: p.id,
        titre:
            'ANNULATION ${p.nom} · ${table.label} · n°${numeroAffiche(commande)}',
        document: bonAnnulation(
          station: p.nom,
          commande: commande,
          tableLabel: table.label,
          plats: siens,
          motif: motif,
          fuseau: _fuseau,
          maintenant: horloge(),
          par: acteur?.nom,
        ),
      );
    }
  }

  bool _couvreProduit(StationLocale s, String? produitId) {
    final categories = _csv(s.categories);
    if (categories.isEmpty) return true;
    final cat = produitId == null
        ? null
        : catalogue.produit(produitId)?.categorieId;
    return cat != null && categories.contains(cat);
  }

  // ── Addition ──────────────────────────────────────────────────────────────

  /// Addition PROFORMA (ticket non fiscal). Renvoie l'aperçu texte.
  Future<String> imprimerAddition(
    String commandeId, {
    Acteur? acteur,
    bool duplicata = false,
  }) async {
    exiger(
      acteur,
      duplicata ? ActionCaisse.reimprimerTicket : ActionCaisse.imprimerAddition,
    );
    return db.transaction(() async {
      final c = await commandes.lire(commandeId);
      final table = await (db.select(
        db.salleTables,
      )..where((t) => t.id.equals(c.tableId))).getSingle();
      final reglements =
          await (db.select(db.payments)..where(
                (p) =>
                    p.commandeId.equals(commandeId) &
                    p.etat.equals('succeeded'),
              ))
              .get();
      final doc = additionProforma(
        restaurant: catalogue.restaurant,
        commande: c,
        tableLabel: table.label,
        lignes: await commandes.lignes(commandeId),
        tva: await commandes.ventilation(commandeId),
        dejaRegle: reglements.fold(0, (s, p) => s + p.montant),
        fuseau: _fuseau,
        maintenant: horloge(),
        serveur: acteur?.nom,
        duplicata: duplicata,
      );
      await impression.enfilerDocument(
        genre: 'addition',
        cible: 'caisse',
        titre: 'Addition ${table.label} · n°${numeroAffiche(c)}',
        document: doc,
      );
      await consigner(
        'addition',
        commandeId: commandeId,
        montant: c.total,
        motif: 'addition imprimée',
        acteur: acteur,
      );
      return doc.enTexte(largeur: await reglages.largeur());
    });
  }

  // ── Rapports ──────────────────────────────────────────────────────────────

  Future<String> imprimerRapport(String sessionId, {Acteur? acteur}) async {
    exiger(acteur, ActionCaisse.rapportX);
    return db.transaction(() async {
      final r = await session.rapport(sessionId);
      final doc = rapportDeCaisse(
        restaurant: catalogue.restaurant?.nom ?? 'Restaurant',
        rapport: r,
        fuseau: _fuseau,
        imprimePar: acteur?.nom,
        maintenant: horloge(),
      );
      await impression.enfilerDocument(
        genre: 'rapport',
        cible: 'caisse',
        titre: r.estCloture ? 'Rapport Z n°${r.numeroZ}' : 'Rapport X',
        document: doc,
      );
      await consigner(
        r.estCloture ? 'impression_z' : 'impression_x',
        motif: r.estCloture ? 'Z n°${r.numeroZ}' : 'rapport X',
        acteur: acteur,
      );
      return doc.enTexte(largeur: await reglages.largeur());
    });
  }

  /// Aperçu d'un rapport SANS l'imprimer (écran de consultation).
  Future<String> apercuRapport(String sessionId) async {
    final r = await session.rapport(sessionId);
    return rapportDeCaisse(
      restaurant: catalogue.restaurant?.nom ?? 'Restaurant',
      rapport: r,
      fuseau: _fuseau,
      maintenant: horloge(),
    ).enTexte(largeur: await reglages.largeur());
  }

  // ── Test ──────────────────────────────────────────────────────────────────

  Future<void> imprimerTest(String cible) => db.transaction(() async {
    await impression.enfilerDocument(
      genre: 'test',
      cible: cible,
      titre: 'Test · $cible',
      document: ticketDeTest(cible, fuseau: _fuseau, maintenant: horloge()),
    );
  });
}
