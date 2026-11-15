import 'base.dart';
import 'depot_base.dart';

/// Réglages de la caisse : clé / valeur, persistés (une imprimante configurée
/// ne s'oublie pas au redémarrage).
class ReglagesDepot extends DepotBase {
  ReglagesDepot(super.db, {super.horloge});

  static const imprimanteCaisse = 'imprimante_caisse';
  static const largeurTicket = 'largeur_ticket';
  static const tiroirAuto = 'tiroir_auto';

  Future<String?> lire(String cle) async => (await (db.select(
    db.reglages,
  )..where((r) => r.cle.equals(cle))).getSingleOrNull())?.valeur;

  Future<void> ecrire(String cle, String valeur) => db.transaction(() async {
    await db
        .into(db.reglages)
        .insertOnConflictUpdate(
          ReglagesCompanion.insert(cle: cle, valeur: valeur),
        );
    await enfiler('reglages', cle);
  });

  /// Écrit un réglage SANS le mettre dans la file d'envoi : pour les valeurs de
  /// synchronisation elles-mêmes (curseurs, version de configuration).
  Future<void> ecrireSansEnvoi(String cle, String valeur) => db
      .into(db.reglages)
      .insertOnConflictUpdate(
        ReglagesCompanion.insert(cle: cle, valeur: valeur),
      );

  /// 42 colonnes = papier 80 mm, police A ; 32 = papier 58 mm.
  Future<int> largeur() async =>
      int.tryParse(await lire(largeurTicket) ?? '') ?? 42;

  /// Ouverture automatique du tiroir à chaque règlement en espèces (oui par défaut).
  Future<bool> tiroirAutomatique() async => (await lire(tiroirAuto)) != 'non';
}
