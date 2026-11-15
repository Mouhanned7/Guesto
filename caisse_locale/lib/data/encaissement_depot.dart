import 'package:drift/drift.dart';
import 'package:guesto_core/guesto_core.dart';

import 'base.dart';
import 'commandes_depot.dart';
import 'depot_base.dart';
import 'impression_depot.dart';

enum MoyenPaiement {
  cash('cash', 'Espèces'),
  card('card', 'Carte'),
  chequeResto('cheque_resto', 'Ticket restaurant'),
  virement('virement', 'Virement');

  const MoyenPaiement(this.valeurSql, this.libelle);

  /// Valeur de l'enum Postgres `payment_provider`.
  final String valeurSql;
  final String libelle;

  static MoyenPaiement depuisSql(String v) =>
      MoyenPaiement.values.firstWhere((m) => m.valeurSql == v);
}

/// Une part dans un partage en parts égales.
class PartEgale {
  const PartEgale({
    required this.libelle,
    required this.du,
    required this.regle,
    required this.restant,
  });
  final String libelle;
  final int du;
  final int regle;
  final int restant;
}

/// Règlements : `encaisser` (version à 8 paramètres, `pourboires.sql:48`),
/// `annuler_encaissement` (`paiements-multiples.sql:234`) et le REMBOURSEMENT
/// d'une note déjà payée.
class EncaissementDepot extends DepotBase {
  EncaissementDepot(super.db, this.commandes, {super.horloge, this.impression});

  final CommandesDepot commandes;

  /// Si présent, un règlement en espèces ouvre le tiroir (réglable).
  final ImpressionDepot? impression;

  Stream<List<Reglement>> suivreReglements(String commandeId) =>
      (db.select(db.payments)
            ..where((p) => p.commandeId.equals(commandeId))
            ..orderBy([(p) => OrderingTerm.asc(p.creeLe)]))
          .watch();

  /// `montant_restant` : total − règlements `succeeded`, plancher à 0.
  Future<int> restant(String commandeId) async {
    final c = await commandes.lire(commandeId);
    return montantRestant(c.total, await _reussis(commandeId));
  }

  Future<List<int>> _reussis(String commandeId) async => [
    for (final p
        in await (db.select(db.payments)..where(
              (p) =>
                  p.commandeId.equals(commandeId) & p.etat.equals('succeeded'),
            ))
            .get())
      p.montant,
  ];

  /// Enregistre un règlement. Sans [montant], solde la note. Le pourboire ne
  /// réduit pas le restant. Voir [decideEncaissement] pour les gardes.
  Future<DecisionEncaissement> encaisser({
    required String commandeId,
    required MoyenPaiement moyen,
    int? montant,
    int pourboire = 0,
    String? convive,
    String? note,
    Acteur? acteur,
    Acteur? autorisePar,
  }) async {
    exiger(acteur, ActionCaisse.encaisser, autorisePar: autorisePar);
    return db.transaction(() async {
      final c = await commandes.lire(commandeId);
      final statut = StatutCommande.depuisSql(c.statut);
      final decision = decideEncaissement(
        statut: statut,
        restantAvant: montantRestant(c.total, await _reussis(commandeId)),
        montantDemande: montant,
        pourboire: pourboire,
      );

      final id = nouvelId();
      await db
          .into(db.payments)
          .insert(
            PaymentsCompanion.insert(
              id: id,
              commandeId: commandeId,
              moyen: moyen.valeurSql,
              montant: decision.montant,
              pourboire: Value(decision.pourboire),
              convive: Value(convive),
              encaisseParId: Value(acteur?.id),
              nomEncaisseur: Value(acteur?.nom),
              note: Value(normaliserNote(note)),
              creeLe: horloge(),
            ),
          );
      await (db.update(db.orders)..where((o) => o.id.equals(commandeId))).write(
        OrdersCompanion(
          statutPaiement: Value(decision.statutPaiement.valeurSql),
        ),
      );

      // Soldée et servie : la commande passe `paid` (paid_at posé).
      if (decision.nouveauStatut != null) {
        await commandes.avancer(commandeId, decision.nouveauStatut!);
      }

      await consigner(
        'encaissement',
        commandeId: commandeId,
        montant: decision.montant,
        motif:
            moyen.valeurSql +
            (convive == null ? '' : " · part d'un convive") +
            (decision.pourboire > 0
                ? ' · pourboire ${formaterMillimes(decision.pourboire)}'
                : ''),
        acteur: acteur,
      );
      await enfiler('payments', id);
      await enfiler('orders', commandeId);
      if (moyen == MoyenPaiement.cash) {
        await impression?.ouvrirTiroirPourReglement();
      }
      return decision;
    });
  }

  /// `annuler_encaissement` : motif OBLIGATOIRE ; le règlement passe
  /// `refunded` (jamais supprimé). Renvoie ce qui reste dû.
  ///
  /// DÉCISION (trouvaille n° 4) : réservé aux notes PAS ENCORE payées (une
  /// erreur de saisie qu'on corrige avant de solder). Une note payée ne se
  /// modifie plus : on la REMBOURSE ([rembourser]), ce qui laisse une trace
  /// comptable et un mouvement de caisse.
  Future<int> annulerReglement(
    String reglementId,
    String? motif, {
    Acteur? acteur,
    Acteur? autorisePar,
  }) {
    return db.transaction(() async {
      exiger(acteur, ActionCaisse.annulerReglement, autorisePar: autorisePar);
      final m = exigerMotifAnnulationReglement(motif);
      final p =
          await (db.select(db.payments)..where(
                (x) => x.id.equals(reglementId) & x.etat.equals('succeeded'),
              ))
              .getSingleOrNull();
      if (p == null) {
        throw const RegleCaisseException(
          'Règlement introuvable, ou déjà annulé.',
        );
      }

      final c = await commandes.lire(p.commandeId);
      if (StatutCommande.depuisSql(c.statut) == StatutCommande.paid) {
        throw const RegleCaisseException(
          'Cette note est payée : faites un remboursement.',
        );
      }

      await (db.update(db.payments)..where((x) => x.id.equals(reglementId)))
          .write(const PaymentsCompanion(etat: Value('refunded')));
      final restant = montantRestant(c.total, await _reussis(p.commandeId));
      await (db.update(
        db.orders,
      )..where((o) => o.id.equals(p.commandeId))).write(
        OrdersCompanion(
          statutPaiement: Value(
            statutPaiementApresAnnulation(
              restant: restant,
              total: c.total,
            ).valeurSql,
          ),
        ),
      );

      await consigner(
        'annulation',
        commandeId: p.commandeId,
        montant: p.montant,
        motif: 'règlement annulé : $m',
        acteur: acteur,
        autorisePar: autorisePar,
      );
      await enfiler('payments', reglementId);
      await enfiler('orders', p.commandeId);
      return restant;
    });
  }

  // ── Remboursement d'une note payée ────────────────────────────────────────

  Future<int> _dejaRembourse(String commandeId) async {
    final lignes = await (db.select(
      db.remboursements,
    )..where((r) => r.commandeId.equals(commandeId))).get();
    return lignes.fold<int>(0, (s, r) => s + r.montant);
  }

  /// Ce qui peut encore être remboursé : payé − déjà remboursé.
  Future<int> remboursable(String commandeId) async {
    final paye = (await _reussis(commandeId)).fold<int>(0, (s, m) => s + m);
    return paye - await _dejaRembourse(commandeId);
  }

  Future<List<RemboursementLocal>> remboursements(String commandeId) =>
      (db.select(db.remboursements)
            ..where((r) => r.commandeId.equals(commandeId))
            ..orderBy([(r) => OrderingTerm.asc(r.creeLe)]))
          .get();

  /// Rembourse tout ou partie d'une note PAYÉE. Acte de responsable, motif
  /// obligatoire, nominatif. Un remboursement en espèces sort du tiroir de la
  /// session ouverte ; il diminue le chiffre d'affaires et la TVA du jour.
  ///
  /// ⚠️ Les points de fidélité déjà distribués côté cloud ne sont pas repris
  /// (voir `supabase/caisse-hors-ligne.sql`, section remboursements).
  Future<void> rembourser({
    required String commandeId,
    required int montant,
    required MoyenPaiement moyen,
    required String? motif,
    Acteur? acteur,
    Acteur? autorisePar,
  }) {
    return db.transaction(() async {
      exiger(acteur, ActionCaisse.rembourser, autorisePar: autorisePar);
      final c = await commandes.lire(commandeId);
      if (StatutCommande.depuisSql(c.statut) != StatutCommande.paid) {
        throw const RegleCaisseException(
          "Cette note n'est pas payée : annulez plutôt le règlement.",
        );
      }
      final m = normaliserNote(motif);
      if (m == null) {
        throw const RegleCaisseException(
          'Le motif est obligatoire pour un remboursement.',
        );
      }
      if (montant <= 0) {
        throw const RegleCaisseException(
          'Le montant doit être supérieur à zéro.',
        );
      }
      final dispo = await remboursable(commandeId);
      if (montant > dispo) {
        throw RegleCaisseException(
          'Le remboursement dépasse ce qui a été payé (${formaterMillimes(dispo)} DT remboursables).',
        );
      }
      final session = await sessionOuverte();
      if (moyen == MoyenPaiement.cash && session == null) {
        throw const RegleCaisseException(
          'Ouvrez la caisse pour rembourser en espèces.',
        );
      }
      final id = nouvelId();
      await db
          .into(db.remboursements)
          .insert(
            RemboursementsCompanion.insert(
              id: id,
              commandeId: commandeId,
              montant: montant,
              moyen: moyen.valeurSql,
              motif: m,
              acteurId: Value(acteur?.id),
              nomActeur: acteur?.nom ?? Acteur.compteRestaurant,
              sessionId: Value(session?.id),
              creeLe: horloge(),
            ),
          );
      await consigner(
        'remboursement',
        commandeId: commandeId,
        montant: montant,
        motif: '${moyen.valeurSql} · $m',
        acteur: acteur,
        autorisePar: autorisePar,
      );
      await enfiler('remboursements', id);
      if (moyen == MoyenPaiement.cash) {
        await impression?.ouvrirTiroirPourReglement();
      }
    });
  }

  // ── Partage de note ───────────────────────────────────────────────────────

  /// Parts par convive : chacun doit exactement ce que valent ses lignes (remise
  /// et frais répartis), la somme valant EXACTEMENT le total de la note.
  Future<List<PartConvive>> partsParConvive(String commandeId) async {
    final c = await commandes.lire(commandeId);
    final regl =
        await (db.select(db.payments)..where(
              (p) =>
                  p.commandeId.equals(commandeId) & p.etat.equals('succeeded'),
            ))
            .get();
    return repartitionNote(
      await commandes.lignesCore(commandeId),
      remiseCommande: c.remiseMontant,
      fraisLivraison: c.fraisLivraison,
      reglements: [
        for (final p in regl)
          ReglementConvive(convive: p.convive, montant: p.montant),
      ],
    );
  }

  /// Le total de la note en [n] parts égales, avec ce qui est déjà réglé pour
  /// chacune (les règlements portent le libellé « Part i/n »).
  Future<List<PartEgale>> partsEgalesDe(String commandeId, int n) async {
    final c = await commandes.lire(commandeId);
    final montants = partsEgales(c.total, n);
    final regl =
        await (db.select(db.payments)..where(
              (p) =>
                  p.commandeId.equals(commandeId) & p.etat.equals('succeeded'),
            ))
            .get();
    return [
      for (var i = 0; i < n; i++)
        () {
          final lib = 'Part ${i + 1}/$n';
          final rg = regl
              .where((p) => p.convive == lib)
              .fold<int>(0, (s, p) => s + p.montant);
          return PartEgale(
            libelle: lib,
            du: montants[i],
            regle: rg,
            restant: (montants[i] - rg) < 0 ? 0 : montants[i] - rg,
          );
        }(),
    ];
  }

  /// Règle le RESTANT d'un convive (ou d'une part égale).
  Future<DecisionEncaissement> encaisserPart({
    required String commandeId,
    required String convive,
    required int montant,
    required MoyenPaiement moyen,
    int pourboire = 0,
    Acteur? acteur,
    Acteur? autorisePar,
  }) async {
    exiger(acteur, ActionCaisse.partagerNote, autorisePar: autorisePar);
    return encaisser(
      commandeId: commandeId,
      moyen: moyen,
      montant: montant,
      pourboire: pourboire,
      convive: convive,
      acteur: acteur,
      autorisePar: autorisePar,
    );
  }
}
