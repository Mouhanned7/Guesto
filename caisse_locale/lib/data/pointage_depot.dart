import 'package:drift/drift.dart';
import 'package:guesto_core/guesto_core.dart';

import 'base.dart';
import 'depot_base.dart';

/// Heures travaillées par une personne sur une période.
class HeuresPersonnel {
  const HeuresPersonnel({
    required this.personnelId,
    required this.nom,
    required this.minutes,
    required this.enCours,
  });
  final String personnelId;
  final String nom;
  final int minutes;

  /// Une arrivée sans départ est comptée jusqu'à maintenant.
  final bool enCours;

  String get texte =>
      '${minutes ~/ 60} h ${(minutes % 60).toString().padLeft(2, '0')}';
}

/// Pointage : arrivée et départ du personnel, par son PIN.
class PointageDepot extends DepotBase {
  PointageDepot(super.db, {super.horloge});

  Future<Pointage?> enCours(String personnelId) =>
      (db.select(db.pointages)
            ..where(
              (p) => p.personnelId.equals(personnelId) & p.sortieLe.isNull(),
            )
            ..limit(1))
          .getSingleOrNull();

  /// Bascule : pas de pointage ouvert → ARRIVÉE ; sinon → DÉPART. Renvoie `true`
  /// pour une arrivée.
  Future<bool> pointer(Acteur acteur) {
    return db.transaction(() async {
      final ouvert = await enCours(acteur.id);
      if (ouvert == null) {
        final id = nouvelId();
        await db
            .into(db.pointages)
            .insert(
              PointagesCompanion.insert(
                id: id,
                personnelId: acteur.id,
                nomPersonnel: acteur.nom,
                entreLe: horloge(),
              ),
            );
        await consigner('pointage', motif: 'arrivée', acteur: acteur);
        return true;
      }
      await (db.update(db.pointages)..where((p) => p.id.equals(ouvert.id)))
          .write(PointagesCompanion(sortieLe: Value(horloge())));
      await consigner('pointage', motif: 'départ', acteur: acteur);
      return false;
    });
  }

  /// Qui est présent en ce moment.
  Stream<List<Pointage>> suivrePresents() =>
      (db.select(db.pointages)
            ..where((p) => p.sortieLe.isNull())
            ..orderBy([(p) => OrderingTerm.asc(p.entreLe)]))
          .watch();

  /// Correction par le propriétaire (oubli de pointer le départ).
  Future<void> corrigerDepart(
    String pointageId,
    DateTime sortie, {
    Acteur? acteur,
  }) async {
    exiger(acteur, ActionCaisse.gererPersonnel);
    await db.transaction(() async {
      final p = await (db.select(
        db.pointages,
      )..where((x) => x.id.equals(pointageId))).getSingleOrNull();
      if (p == null) throw const RegleCaisseException('Pointage introuvable.');
      if (!sortie.isAfter(p.entreLe)) {
        throw const RegleCaisseException(
          "Le départ doit être après l'arrivée.",
        );
      }
      await (db.update(db.pointages)..where((x) => x.id.equals(pointageId)))
          .write(PointagesCompanion(sortieLe: Value(sortie)));
      await consigner(
        'pointage',
        motif: 'départ corrigé : ${p.nomPersonnel}',
        acteur: acteur,
      );
    });
  }

  /// Heures par personne sur [du, au[.
  Future<List<HeuresPersonnel>> heures(
    DateTime du,
    DateTime au, {
    Acteur? acteur,
  }) async {
    exiger(acteur, ActionCaisse.consulterRapports);
    final maintenant = horloge();
    final lignes = await (db.select(
      db.pointages,
    )..where((p) => p.entreLe.isSmallerThanValue(au))).get();
    final parPersonne = <String, ({String nom, int minutes, bool enCours})>{};
    for (final p in lignes) {
      final fin = p.sortieLe ?? maintenant;
      if (fin.isBefore(du)) continue;
      final debut = p.entreLe.isBefore(du) ? du : p.entreLe;
      final bord = fin.isAfter(au) ? au : fin;
      if (!bord.isAfter(debut)) continue;
      final m = bord.difference(debut).inMinutes;
      final e = parPersonne[p.personnelId];
      parPersonne[p.personnelId] = (
        nom: p.nomPersonnel,
        minutes: (e?.minutes ?? 0) + m,
        enCours: (e?.enCours ?? false) || p.sortieLe == null,
      );
    }
    return [
      for (final e in parPersonne.entries)
        HeuresPersonnel(
          personnelId: e.key,
          nom: e.value.nom,
          minutes: e.value.minutes,
          enCours: e.value.enCours,
        ),
    ]..sort((a, b) => a.nom.compareTo(b.nom));
  }
}
