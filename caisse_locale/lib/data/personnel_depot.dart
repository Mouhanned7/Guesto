import 'package:bcrypt/bcrypt.dart';
import 'package:drift/drift.dart';
import 'package:guesto_core/guesto_core.dart';

import 'base.dart';
import 'depot_base.dart';

/// Personnel et PIN.
///
/// Le PIN ATTRIBUE les actes, il ne remplace pas une session : tout se passe
/// sur la même base locale. Reprend `definir_pin_serveur` et
/// `identifier_par_pin` (`caisse-pin.sql`), avec une correction :
/// **limite d'essais** (trouvaille n° 13 : 10 000 PIN, aucune limite côté
/// cloud). Après [essaisMax] échecs de suite, la caisse se verrouille
/// [duréeVerrou].
///
/// Le compteur est PERSISTÉ (table `reglages`) : relancer l'application ne
/// l'efface pas.
class PersonnelDepot extends DepotBase {
  PersonnelDepot(
    super.db, {
    super.horloge,
    this.essaisMax = 5,
    this.dureeVerrou = const Duration(seconds: 60),
  });

  final int essaisMax;
  final Duration dureeVerrou;

  static const _cleEchecs = 'pin_echecs';
  static const _cleVerrou = 'pin_verrou_jusqua';

  Future<String?> _lire(String cle) async => (await (db.select(
    db.reglages,
  )..where((r) => r.cle.equals(cle))).getSingleOrNull())?.valeur;

  Future<void> _ecrire(String cle, String valeur) => db
      .into(db.reglages)
      .insertOnConflictUpdate(
        ReglagesCompanion.insert(cle: cle, valeur: valeur),
      );

  /// Secondes restantes de verrouillage (0 si la caisse n'est pas verrouillée).
  /// Le compteur est PERSISTÉ : relancer l'application ne le remet pas à zéro.
  Future<int> secondesDeVerrou() async {
    final v = DateTime.tryParse(await _lire(_cleVerrou) ?? '');
    if (v == null) return 0;
    final reste = v.difference(horloge()).inSeconds + 1;
    return reste > 0 ? reste : 0;
  }

  Future<List<Personnel>> actifs() =>
      (db.select(db.servers)
            ..where((s) => s.actif.equals(true))
            ..orderBy([(s) => OrderingTerm.asc(s.nom)]))
          .get();

  /// Identifie quelqu'un à son PIN ; `null` si inconnu ou mal formé (sans dire
  /// pourquoi, comme le SQL). Lève [RegleCaisseException] pendant un
  /// verrouillage.
  Future<Acteur?> identifierParPin(String pin) async {
    final reste = await secondesDeVerrou();
    if (reste > 0) {
      throw RegleCaisseException('Trop d\'essais. Réessayez dans $reste s.');
    }
    if (await _lire(_cleVerrou) != null) {
      await _ecrire(_cleVerrou, '');
      await _ecrire(_cleEchecs, '0');
    }
    Personnel? trouve;
    if (RegExp(r'^[0-9]{4}$').hasMatch(pin)) {
      for (final p in await actifs()) {
        final h = p.pinHash;
        if (h != null && BCrypt.checkpw(pin, h)) {
          trouve = p;
          break;
        }
      }
    }
    if (trouve == null) {
      final echecs = (int.tryParse(await _lire(_cleEchecs) ?? '') ?? 0) + 1;
      await _ecrire(_cleEchecs, '$echecs');
      if (echecs >= essaisMax) {
        await _ecrire(_cleVerrou, horloge().add(dureeVerrou).toIso8601String());
      }
      return null;
    }
    if ((int.tryParse(await _lire(_cleEchecs) ?? '') ?? 0) != 0) {
      await _ecrire(_cleEchecs, '0');
    }
    return Acteur(id: trouve.id, nom: trouve.nom, role: trouve.role);
  }

  /// `definir_pin_serveur` : quatre chiffres, unique parmi le personnel actif.
  Future<void> definirPin(
    String personnelId,
    String pin, {
    Acteur? acteur,
  }) async {
    exiger(acteur, ActionCaisse.gererPersonnel);
    exigerFormatPin(pin);
    await db.transaction(() async {
      for (final autre in await actifs()) {
        final h = autre.pinHash;
        if (autre.id != personnelId && h != null && BCrypt.checkpw(pin, h)) {
          throw const RegleCaisseException(
            "Ce code est déjà utilisé par un autre membre de l'équipe.",
          );
        }
      }
      await (db.update(
        db.servers,
      )..where((s) => s.id.equals(personnelId))).write(
        ServersCompanion(pinHash: Value(BCrypt.hashpw(pin, BCrypt.gensalt()))),
      );
      await enfiler('servers', personnelId);
    });
  }
}
