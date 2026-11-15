import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart';
import 'package:guesto_core/guesto_core.dart';

import 'base.dart';
import 'depot_base.dart';

/// Appareils appairés au réseau local : téléphones des serveurs, écrans cuisine.
///
/// L'appairage se fait avec un CODE à 6 chiffres affiché sur la caisse, valable
/// 10 minutes, à usage unique, et invalidé après 5 essais ratés. L'appareil
/// reçoit un JETON aléatoire ; la caisse n'en garde que le HASH.
class AppareilsDepot extends DepotBase {
  AppareilsDepot(
    super.db, {
    super.horloge,
    Random? hasard,
    this.validite = const Duration(minutes: 10),
  }) : _hasard = hasard ?? Random.secure();

  final Random _hasard;
  final Duration validite;

  String? _code;
  DateTime? _expire;
  int _essais = 0;

  /// Ouvre une fenêtre d'appairage et renvoie le code à montrer à l'écran.
  String ouvrirAppairage({Acteur? acteur}) {
    exiger(acteur, ActionCaisse.configurer);
    _code = (100000 + _hasard.nextInt(900000)).toString();
    _expire = horloge().add(validite);
    _essais = 0;
    return _code!;
  }

  /// Le code en cours, s'il est encore valable (pour l'afficher).
  String? get codeActif =>
      (_code != null && _expire != null && horloge().isBefore(_expire!))
      ? _code
      : null;

  void fermerAppairage() {
    _code = null;
    _expire = null;
  }

  String _jeton() => base64Url
      .encode(List<int>.generate(32, (_) => _hasard.nextInt(256)))
      .replaceAll('=', '');

  static String hash(String jeton) =>
      sha256.convert(utf8.encode(jeton)).toString();

  /// Consomme le code et crée l'appareil. Renvoie son JETON (une seule fois).
  Future<({String id, String jeton})> appairer({
    required String code,
    required String nom,
    required String genre,
    String? stationId,
  }) async {
    final attendu = codeActif;
    if (attendu == null) {
      throw const RegleCaisseException(
        "Aucun appairage en cours : ouvrez-le sur la caisse.",
      );
    }
    if (code.trim() != attendu) {
      _essais++;
      if (_essais >= 5) fermerAppairage();
      throw const RegleCaisseException('Code d\'appairage incorrect.');
    }
    if (genre != 'serveur' && genre != 'cuisine') {
      throw RegleCaisseException('Type d\'appareil inconnu : $genre');
    }
    final n = nom.trim();
    if (n.isEmpty) {
      throw const RegleCaisseException("Donnez un nom à l'appareil.");
    }
    fermerAppairage(); // usage unique
    final id = nouvelId();
    final jeton = _jeton();
    await db
        .into(db.appareils)
        .insert(
          AppareilsCompanion.insert(
            id: id,
            nom: n,
            genre: genre,
            jetonHash: hash(jeton),
            stationId: Value(stationId),
            creeLe: horloge(),
          ),
        );
    return (id: id, jeton: jeton);
  }

  /// L'appareil d'un jeton, ou `null` s'il est inconnu ou révoqué.
  Future<Appareil?> verifier(String jeton) async {
    final a =
        await (db.select(db.appareils)..where(
              (x) => x.jetonHash.equals(hash(jeton)) & x.actif.equals(true),
            ))
            .getSingleOrNull();
    if (a != null) {
      await (db.update(db.appareils)..where((x) => x.id.equals(a.id))).write(
        AppareilsCompanion(vuLe: Value(horloge())),
      );
    }
    return a;
  }

  Stream<List<Appareil>> suivre() =>
      (db.select(db.appareils)
            ..where((a) => a.actif.equals(true))
            ..orderBy([(a) => OrderingTerm.asc(a.creeLe)]))
          .watch();

  /// Retire un appareil (téléphone perdu) : son jeton ne vaut plus rien.
  Future<void> revoquer(String id, {Acteur? acteur}) async {
    exiger(acteur, ActionCaisse.configurer);
    await (db.update(db.appareils)..where((a) => a.id.equals(id))).write(
      const AppareilsCompanion(actif: Value(false)),
    );
    await consigner(
      'appareil',
      motif: 'appareil révoqué : $id',
      acteur: acteur,
    );
  }
}
