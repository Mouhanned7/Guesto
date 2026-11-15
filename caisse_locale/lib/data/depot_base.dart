import 'package:drift/drift.dart';
import 'package:guesto_core/guesto_core.dart';
import 'package:uuid/uuid.dart';

import 'base.dart';

/// Horloge injectable : les tests figent le temps, la production lit l'heure
/// système. Toujours en UTC.
typedef Horloge = DateTime Function();

DateTime horlogeSysteme() => DateTime.now().toUtc();

/// Qui accomplit un geste. `null` = « Compte du restaurant » (aucun PIN saisi),
/// comme `caisse_operations.nom_affiche` dans le cloud.
class Acteur {
  const Acteur({required this.id, required this.nom, this.role = 'serveur'});
  final String id;
  final String nom;
  final String role;

  static const compteRestaurant = 'Compte du restaurant';

  RoleCaisse get roleCaisse => RoleCaisse.depuis(role);
}

/// `numéro de ticket` tel qu'on l'affiche : `C-12` pour une commande saisie sur
/// la caisse, `12` pour une commande du cloud. Les deux séries peuvent se
/// recouper : le préfixe lève l'ambiguïté.
String numeroAffiche(Commande c) =>
    c.origine == 'caisse' ? 'C-${c.numero}' : '${c.numero}';

/// Socle commun des dépôts : identifiants, horloge, journal et file d'envoi.
///
/// RÈGLE : toute écriture métier se fait dans UNE transaction qui écrit la
/// donnée, le journal et la ligne d'outbox ensemble. Les méthodes d'ici
/// supposent qu'on est déjà dans cette transaction.
abstract class DepotBase {
  DepotBase(this.db, {Horloge? horloge, Uuid? uuid})
    : horloge = horloge ?? horlogeSysteme,
      _uuid = uuid ?? const Uuid();

  final CaisseDb db;
  final Horloge horloge;
  final Uuid _uuid;

  String nouvelId() => _uuid.v4();

  /// Marque une ligne comme « à envoyer au cloud » (étape 4).
  Future<void> enfiler(String entite, String id, {String op = 'upsert'}) => db
      .into(db.syncOutbox)
      .insert(
        SyncOutboxCompanion.insert(
          entite: entite,
          entiteId: id,
          op: op,
          creeLe: horloge(),
        ),
      );

  Future<SessionCaisse?> sessionOuverte() => (db.select(
    db.caisseSessions,
  )..where((s) => s.fermeeLe.isNull())).getSingleOrNull();

  /// Vérifie le droit d'accomplir [action]. Un acteur `null` est le « compte du
  /// restaurant » (aucun PIN) : tous les droits, comme dans le SQL d'origine.
  /// [autorisePar] : le responsable qui a saisi son PIN pour CET acte.
  void exiger(Acteur? acteur, ActionCaisse action, {Acteur? autorisePar}) =>
      exigerDroit(
        acteur?.roleCaisse,
        action,
        autorisePar: autorisePar?.roleCaisse,
      );

  /// `_journaliser` : une ligne nominative par geste, rattachée à la session
  /// ouverte (null s'il n'y en a pas).
  Future<void> consigner(
    String type, {
    String? commandeId,
    int? montant,
    String? motif,
    Acteur? acteur,
    Acteur? autorisePar,
  }) async {
    final session = await sessionOuverte();
    final id = nouvelId();
    await db
        .into(db.caisseOperations)
        .insert(
          CaisseOperationsCompanion.insert(
            id: id,
            sessionId: Value(session?.id),
            type: type,
            serveurId: Value(acteur?.id),
            nomAffiche: acteur?.nom ?? Acteur.compteRestaurant,
            commandeId: Value(commandeId),
            montant: Value(montant),
            motif: Value(
              autorisePar == null
                  ? motif
                  : '${motif ?? ''} · autorisé par ${autorisePar.nom}',
            ),
            creeLe: horloge(),
          ),
        );
    await enfiler('caisse_operations', id);
  }
}
