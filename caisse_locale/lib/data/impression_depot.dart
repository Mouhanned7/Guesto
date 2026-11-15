import 'dart:async';

import 'package:drift/drift.dart';
import 'package:guesto_core/guesto_core.dart';

import '../impression/document.dart';
import '../impression/escpos.dart';
import '../impression/transports.dart';
import 'base.dart';
import 'depot_base.dart';
import 'reglages_depot.dart';

/// File d'impression PERSISTANTE.
///
/// Imprimante éteinte, papier fini, PC redémarré en plein service : sans file,
/// le ticket est perdu et la table est oubliée. Ici chaque travail est écrit
/// en base (dans la transaction du geste qui le produit : jamais de bon perdu
/// ni imprimé deux fois), puis envoyé et réessayé avec un délai croissant. Il
/// ne disparaît qu'une fois sorti, ou abandonné à la main.
class ImpressionDepot extends DepotBase {
  ImpressionDepot(
    super.db,
    this.reglages, {
    super.horloge,
    FabriqueTransport? fabrique,
    this.delais = const [
      Duration(seconds: 3),
      Duration(seconds: 10),
      Duration(seconds: 30),
      Duration(seconds: 60),
    ],
  }) : _fabrique = fabrique ?? transportDepuis;

  final ReglagesDepot reglages;
  final FabriqueTransport _fabrique;

  /// Délais de reprise ; le DERNIER se répète indéfiniment.
  final List<Duration> delais;

  bool _enCours = false;

  /// Ajoute un travail à la file. À appeler DANS la transaction du geste.
  Future<String> enfilerDocument({
    required String genre,
    required String cible,
    required String titre,
    required DocumentImp document,
  }) async {
    final largeur = await reglages.largeur();
    final id = nouvelId();
    await db
        .into(db.printJobs)
        .insert(
          PrintJobsCompanion.insert(
            id: id,
            genre: genre,
            cible: cible,
            titre: titre,
            contenu: EscPos.encoder(document, largeur: largeur),
            apercu: Value(document.enTexte(largeur: largeur)),
            creeLe: horloge(),
          ),
        );
    await enfiler('print_jobs', id);
    return id;
  }

  /// Ouvre le tiroir-caisse À LA DEMANDE : geste sensible, journalisé avec son
  /// auteur (un tiroir ouvert sans vente doit laisser une trace).
  Future<void> ouvrirTiroir({
    Acteur? acteur,
    String motif = 'ouverture manuelle',
  }) async {
    exiger(acteur, ActionCaisse.ouvrirTiroir);
    return db.transaction(() async {
      await enfilerDocument(
        genre: 'tiroir',
        cible: 'caisse',
        titre: 'Tiroir-caisse',
        document: DocumentImp()..tiroir(),
      );
      await consigner('tiroir', motif: motif, acteur: acteur);
    });
  }

  /// Ouverture liée à un règlement en espèces (déjà journalisé par l'encaissement).
  Future<void> ouvrirTiroirPourReglement() async {
    if (!await reglages.tiroirAutomatique()) return;
    await enfilerDocument(
      genre: 'tiroir',
      cible: 'caisse',
      titre: 'Tiroir-caisse',
      document: DocumentImp()..tiroir(),
    );
  }

  // ── Lecture ───────────────────────────────────────────────────────────────

  Stream<List<TravailImpression>> suivreEnAttente() =>
      (db.select(db.printJobs)
            ..where((j) => j.etat.equals('en_attente'))
            ..orderBy([(j) => OrderingTerm.asc(j.creeLe)]))
          .watch();

  Stream<List<TravailImpression>> suivreRecents({int limite = 30}) =>
      (db.select(db.printJobs)
            ..orderBy([(j) => OrderingTerm.desc(j.creeLe)])
            ..limit(limite))
          .watch();

  // ── Envoi ─────────────────────────────────────────────────────────────────

  /// Résout `caisse` ou l'identifiant d'une station vers sa configuration
  /// (`tcp:hôte:port`, `memoire`, vide).
  Future<String> configurationDe(String cible) async {
    if (cible == 'caisse') {
      return await reglages.lire(ReglagesDepot.imprimanteCaisse) ?? '';
    }
    final s = await (db.select(
      db.stations,
    )..where((x) => x.id.equals(cible))).getSingleOrNull();
    return s?.imprimante ?? '';
  }

  /// Passe sur la file une fois. Renvoie le nombre de travaux sortis. Les
  /// travaux d'une même imprimante partent dans l'ordre : si l'un échoue, les
  /// suivants de CETTE imprimante attendent.
  Future<int> traiter() async {
    if (_enCours) return 0;
    _enCours = true;
    try {
      final maintenant = horloge();
      final jobs =
          await (db.select(db.printJobs)
                ..where((j) => j.etat.equals('en_attente'))
                ..orderBy([
                  (j) => OrderingTerm.asc(j.creeLe),
                  (_) => OrderingTerm.asc(const CustomExpression<int>('rowid')),
                ]))
              .get();
      final bloquees = <String>{};
      var sortis = 0;
      for (final j in jobs) {
        if (bloquees.contains(j.cible)) continue;
        final attente = j.prochaineTentative;
        if (attente != null && attente.isAfter(maintenant)) {
          bloquees.add(j.cible);
          continue;
        }
        try {
          final transport = _fabrique(await configurationDe(j.cible));
          await transport
              .envoyer(j.contenu)
              .timeout(const Duration(seconds: 6));
          await (db.update(
            db.printJobs,
          )..where((x) => x.id.equals(j.id))).write(
            PrintJobsCompanion(
              etat: const Value('imprime'),
              imprimeLe: Value(horloge()),
              tentatives: Value(j.tentatives + 1),
              derniereErreur: const Value(null),
              prochaineTentative: const Value(null),
            ),
          );
          sortis++;
        } catch (e) {
          final n = j.tentatives + 1;
          final delai = delais[(n - 1).clamp(0, delais.length - 1)];
          await (db.update(
            db.printJobs,
          )..where((x) => x.id.equals(j.id))).write(
            PrintJobsCompanion(
              tentatives: Value(n),
              derniereErreur: Value('$e'),
              prochaineTentative: Value(horloge().add(delai)),
            ),
          );
          bloquees.add(j.cible);
        }
      }
      return sortis;
    } finally {
      _enCours = false;
    }
  }

  /// Renvoie tout de suite (bouton « Réessayer »).
  Future<void> reessayerMaintenant() async {
    await (db.update(db.printJobs)..where((j) => j.etat.equals('en_attente')))
        .write(const PrintJobsCompanion(prochaineTentative: Value(null)));
    await traiter();
  }

  /// Renonce à un travail (ticket qui ne sortira jamais). Jamais automatique.
  Future<void> abandonner(String id) =>
      (db.update(db.printJobs)..where((j) => j.id.equals(id))).write(
        const PrintJobsCompanion(etat: Value('abandonne')),
      );

  /// Duplicata : refait partir le même contenu.
  Future<String> reimprimer(String id) async {
    final j = await (db.select(
      db.printJobs,
    )..where((x) => x.id.equals(id))).getSingle();
    final nouveau = nouvelId();
    await db
        .into(db.printJobs)
        .insert(
          PrintJobsCompanion.insert(
            id: nouveau,
            genre: j.genre,
            cible: j.cible,
            titre: '${j.titre} (duplicata)',
            contenu: j.contenu,
            apercu: Value(j.apercu),
            creeLe: horloge(),
          ),
        );
    await enfiler('print_jobs', nouveau);
    return nouveau;
  }
}

/// Relance [ImpressionDepot.traiter] à intervalle régulier. Démarré par
/// l'application, jamais dans les tests.
class FileImpression {
  FileImpression(this._depot, {this.intervalle = const Duration(seconds: 3)});

  final ImpressionDepot _depot;
  final Duration intervalle;
  Timer? _timer;

  void demarrer() {
    _timer ??= Timer.periodic(intervalle, (_) => unawaited(_depot.traiter()));
  }

  void arreter() {
    _timer?.cancel();
    _timer = null;
  }
}
