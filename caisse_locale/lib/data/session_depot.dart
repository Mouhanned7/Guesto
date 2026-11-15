import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:guesto_core/guesto_core.dart';

import 'base.dart';
import 'commandes_depot.dart';
import 'depot_base.dart';

/// Le rapport d'une session : X (en cours, rejouable) ou Z (clôturé, figé).
class RapportSession {
  const RapportSession({
    required this.sessionId,
    required this.numeroZ,
    required this.ouverteLe,
    required this.fermeeLe,
    required this.caisse,
    required this.totalVentes,
    required this.nbCommandes,
    required this.tva,
  });

  final String sessionId;
  final int? numeroZ;
  final DateTime ouverteLe;
  final DateTime? fermeeLe;
  final RapportCaisse caisse;

  /// Somme des `total` des commandes `paid` dans la fenêtre.
  final int totalVentes;
  final int nbCommandes;
  final List<VentilationTva> tva;

  bool get estCloture => fermeeLe != null;

  Map<String, Object?> toJson() => {
    'sessionId': sessionId,
    'numeroZ': numeroZ,
    'ouverteLe': ouverteLe.toIso8601String(),
    'fermeeLe': fermeeLe?.toIso8601String(),
    'fondInitial': caisse.fondInitial,
    'especes': caisse.especes,
    'autres': caisse.autres,
    'pourboiresEspeces': caisse.pourboiresEspeces,
    'pourboiresAutres': caisse.pourboiresAutres,
    'entrees': caisse.entrees,
    'sorties': caisse.sorties,
    'remboursementsEspeces': caisse.remboursementsEspeces,
    'remboursementsAutres': caisse.remboursementsAutres,
    'especesComptees': caisse.especesComptees,
    'totalVentes': totalVentes,
    'nbCommandes': nbCommandes,
    'tva': [
      for (final v in tva)
        {
          'taux': v.tauxCentiemes,
          'base': v.baseHt,
          'tva': v.montantTva,
          'ttc': v.ttc,
        },
    ],
  };

  factory RapportSession.fromJson(Map<String, Object?> j) => RapportSession(
    sessionId: j['sessionId']! as String,
    numeroZ: j['numeroZ'] as int?,
    ouverteLe: DateTime.parse(j['ouverteLe']! as String),
    fermeeLe: j['fermeeLe'] == null
        ? null
        : DateTime.parse(j['fermeeLe']! as String),
    caisse: RapportCaisse(
      fondInitial: j['fondInitial']! as int,
      especes: j['especes']! as int,
      autres: j['autres']! as int,
      pourboiresEspeces: j['pourboiresEspeces']! as int,
      pourboiresAutres: j['pourboiresAutres']! as int,
      entrees: j['entrees']! as int,
      sorties: j['sorties']! as int,
      remboursementsEspeces: (j['remboursementsEspeces'] as int?) ?? 0,
      remboursementsAutres: (j['remboursementsAutres'] as int?) ?? 0,
      especesComptees: j['especesComptees'] as int?,
    ),
    totalVentes: j['totalVentes']! as int,
    nbCommandes: j['nbCommandes']! as int,
    tva: [
      for (final v in (j['tva']! as List<Object?>).cast<Map<String, Object?>>())
        VentilationTva(
          tauxCentiemes: v['taux']! as int,
          baseHt: v['base']! as int,
          montantTva: v['tva']! as int,
          ttc: v['ttc']! as int,
        ),
    ],
  );
}

/// Session de caisse : ouverture (fond), mouvements d'espèces, rapports X/Z et
/// clôture. Reprend `caisse-sessions.sql` et `caisse_rapport` (version
/// `pourboires.sql:189`).
class SessionDepot extends DepotBase {
  SessionDepot(super.db, this.commandes, {super.horloge});

  final CommandesDepot commandes;

  Stream<SessionCaisse?> suivreOuverte() => (db.select(
    db.caisseSessions,
  )..where((s) => s.fermeeLe.isNull())).watchSingleOrNull();

  /// Une seule session ouverte par restaurant (index unique partiel côté
  /// cloud). Le fond de caisse est la monnaie de départ : ≥ 0.
  Future<SessionCaisse> ouvrir({required int fondInitial, Acteur? acteur}) {
    return db.transaction(() async {
      if (await sessionOuverte() != null) {
        throw const RegleCaisseException(
          'Une session de caisse est déjà ouverte.',
        );
      }
      if (fondInitial < 0) {
        throw const RegleCaisseException(
          'Le fond de caisse ne peut pas être négatif.',
        );
      }
      final id = nouvelId();
      await db
          .into(db.caisseSessions)
          .insert(
            CaisseSessionsCompanion.insert(
              id: id,
              ouverteLe: horloge(),
              ouvertePar: Value(acteur?.id),
              fondInitial: Value(fondInitial),
            ),
          );
      await enfiler('caisse_sessions', id);
      await consigner(
        'ouverture',
        montant: fondInitial,
        motif: 'ouverture de caisse',
        acteur: acteur,
      );
      return (db.select(
        db.caisseSessions,
      )..where((s) => s.id.equals(id))).getSingle();
    });
  }

  // ── Mouvements d'espèces hors vente ───────────────────────────────────────

  /// Achat de pain, pourboire retiré, appoint de monnaie : sans eux, l'écart de
  /// fin de service est inexplicable. Montant > 0, motif obligatoire
  /// (`caisse_mouvements`).
  Future<void> ajouterMouvement({
    required String sens,
    required int montant,
    required String? motif,
    Acteur? acteur,
  }) async {
    exiger(acteur, ActionCaisse.mouvementEspeces);
    return db.transaction(() async {
      final session = await sessionOuverte();
      if (session == null) {
        throw const RegleCaisseException('Aucune session de caisse ouverte.');
      }
      if (sens != 'entree' && sens != 'sortie') {
        throw RegleCaisseException('Sens inconnu : $sens');
      }
      if (montant <= 0) {
        throw const RegleCaisseException(
          'Le montant doit être supérieur à zéro.',
        );
      }
      final m = motif?.trim() ?? '';
      if (m.isEmpty) {
        throw const RegleCaisseException('Le motif est obligatoire.');
      }
      final id = nouvelId();
      await db
          .into(db.caisseMouvements)
          .insert(
            CaisseMouvementsCompanion.insert(
              id: id,
              sessionId: session.id,
              sens: sens,
              montant: montant,
              motif: m,
              creeLe: horloge(),
            ),
          );
      await enfiler('caisse_mouvements', id);
      await consigner(
        'mouvement',
        montant: montant,
        motif: '$sens : $m',
        acteur: acteur,
      );
    });
  }

  // ── Rapport X / Z ─────────────────────────────────────────────────────────

  /// Notes encore ouvertes (ni payées ni annulées). Le SQL ne bloque pas la
  /// clôture là-dessus (trouvaille n° 16) : l'écran avertit.
  Future<int> notesNonSoldees() async {
    final n = db.orders.id.count();
    final r =
        await (db.selectOnly(db.orders)
              ..addColumns([n])
              ..where(db.orders.statut.isNotIn(['paid', 'cancelled'])))
            .getSingle();
    return r.read(n) ?? 0;
  }

  /// Rapport d'une session. Une session CLÔTURÉE renvoie son Z FIGÉ, jamais un
  /// recalcul ; une session ouverte est calculée à l'instant (rapport X).
  Future<RapportSession> rapport(String sessionId) async {
    final s = await (db.select(
      db.caisseSessions,
    )..where((x) => x.id.equals(sessionId))).getSingle();
    final fige = s.rapportFige;
    if (s.fermeeLe != null && fige != null) {
      return RapportSession.fromJson(jsonDecode(fige) as Map<String, Object?>);
    }
    return _calculer(s);
  }

  Future<RapportSession> _calculer(SessionCaisse s) async {
    final fin = s.fermeeLe ?? horloge();

    final payees =
        await (db.select(db.orders)..where(
              (o) =>
                  o.statut.equals('paid') &
                  o.payeLe.isBiggerOrEqualValue(s.ouverteLe) &
                  o.payeLe.isSmallerOrEqualValue(fin),
            ))
            .get();

    final reglements =
        await (db.select(db.payments)..where(
              (p) =>
                  p.etat.equals('succeeded') &
                  p.creeLe.isBiggerOrEqualValue(s.ouverteLe) &
                  p.creeLe.isSmallerOrEqualValue(fin),
            ))
            .get();
    int somme(Iterable<Reglement> l, int Function(Reglement) f) =>
        l.fold(0, (a, p) => a + f(p));
    final cash = reglements.where((p) => p.moyen == 'cash');
    final autres = reglements.where((p) => p.moyen != 'cash');

    final mouvements = await (db.select(
      db.caisseMouvements,
    )..where((m) => m.sessionId.equals(s.id))).get();
    int sens(String v) =>
        mouvements.where((m) => m.sens == v).fold(0, (a, m) => a + m.montant);

    final rembs =
        await (db.select(db.remboursements)..where(
              (r) =>
                  r.creeLe.isBiggerOrEqualValue(s.ouverteLe) &
                  r.creeLe.isSmallerOrEqualValue(fin),
            ))
            .get();
    final rembEspeces = rembs
        .where((r) => r.moyen == 'cash')
        .fold<int>(0, (a, r) => a + r.montant);
    final rembAutres = rembs
        .where((r) => r.moyen != 'cash')
        .fold<int>(0, (a, r) => a + r.montant);

    final parTaux = <int, VentilationTva>{};
    // Un remboursement retire sa part de TVA (réparti au prorata des taux de la note).
    for (final r in rembs) {
      for (final v in ventilationRemboursement(
        await commandes.ventilation(r.commandeId),
        r.montant,
      )) {
        final e = parTaux[v.tauxCentiemes];
        parTaux[v.tauxCentiemes] = VentilationTva(
          tauxCentiemes: v.tauxCentiemes,
          baseHt: (e?.baseHt ?? 0) - v.baseHt,
          montantTva: (e?.montantTva ?? 0) - v.montantTva,
          ttc: (e?.ttc ?? 0) - v.ttc,
        );
      }
    }
    for (final o in payees) {
      for (final v in await commandes.ventilation(o.id)) {
        final e = parTaux[v.tauxCentiemes];
        parTaux[v.tauxCentiemes] = VentilationTva(
          tauxCentiemes: v.tauxCentiemes,
          baseHt: (e?.baseHt ?? 0) + v.baseHt,
          montantTva: (e?.montantTva ?? 0) + v.montantTva,
          ttc: (e?.ttc ?? 0) + v.ttc,
        );
      }
    }
    final taux = parTaux.keys.toList()..sort();

    return RapportSession(
      sessionId: s.id,
      numeroZ: s.numeroZ,
      ouverteLe: s.ouverteLe,
      fermeeLe: s.fermeeLe,
      caisse: RapportCaisse(
        fondInitial: s.fondInitial,
        especes: somme(cash, (p) => p.montant),
        autres: somme(autres, (p) => p.montant),
        pourboiresEspeces: somme(cash, (p) => p.pourboire),
        pourboiresAutres: somme(autres, (p) => p.pourboire),
        entrees: sens('entree'),
        sorties: sens('sortie'),
        especesComptees: s.especesComptees,
        remboursementsEspeces: rembEspeces,
        remboursementsAutres: rembAutres,
      ),
      totalVentes:
          payees.fold<int>(0, (a, o) => a + o.total) - rembEspeces - rembAutres,
      nbCommandes: payees.length,
      tva: [for (final t in taux) parTaux[t]!],
    );
  }

  /// `caisse_cloturer` : réservée au responsable, numéro Z = max + 1, totaux
  /// FIGÉS dans la session. Le compte des espèces est saisi AVANT de voir
  /// l'attendu (clôture aveugle : l'écran n'affiche l'écart qu'après).
  Future<RapportSession> cloturer({
    required String sessionId,
    required int especesComptees,
    String? note,
    required Acteur? acteur,
  }) {
    return db.transaction(() async {
      final s = await (db.select(
        db.caisseSessions,
      )..where((x) => x.id.equals(sessionId))).getSingleOrNull();
      if (s == null) {
        throw const RegleCaisseException('Session de caisse introuvable.');
      }
      if (acteur == null || !peut(acteur.roleCaisse, ActionCaisse.cloturerZ)) {
        throw const RegleCaisseException(
          'Clôture réservée au responsable du restaurant.',
        );
      }
      exigerSessionOuverte(fermee: s.fermeeLe != null, numeroZ: s.numeroZ);
      if (especesComptees < 0) {
        throw const RegleCaisseException(
          'Les espèces comptées ne peuvent pas être négatives.',
        );
      }

      final existants = await db.select(db.caisseSessions).get();
      final numero = prochainNumeroZ(existants.map((e) => e.numeroZ));
      final maintenant = horloge();
      await (db.update(
        db.caisseSessions,
      )..where((x) => x.id.equals(sessionId))).write(
        CaisseSessionsCompanion(
          fermeeLe: Value(maintenant),
          fermeePar: Value(acteur.id),
          especesComptees: Value(especesComptees),
          note: Value(normaliserNote(note)),
          numeroZ: Value(numero),
        ),
      );

      final rapport = await _calculer(
        (await (db.select(
          db.caisseSessions,
        )..where((x) => x.id.equals(sessionId))).getSingle()),
      );
      await (db.update(
        db.caisseSessions,
      )..where((x) => x.id.equals(sessionId))).write(
        CaisseSessionsCompanion(
          rapportFige: Value(jsonEncode(rapport.toJson())),
        ),
      );

      await consigner(
        'cloture',
        montant: especesComptees,
        motif: 'Z n°$numero · écart ${rapport.caisse.ecart}',
        acteur: acteur,
      );
      await enfiler('caisse_sessions', sessionId);
      return rapport;
    });
  }
}
