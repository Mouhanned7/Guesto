import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:guesto_core/guesto_core.dart';

import 'base.dart';
import 'depot_base.dart';

/// Sauvegarde de la base locale. La base EST la caisse : un disque qui lâche
/// sans copie, ce sont les ventes du mois qui disparaissent.
///
/// `VACUUM INTO` produit une copie COHÉRENTE et compacte, même pendant que la
/// caisse travaille. Les plus anciennes sont supprimées au-delà de [garder].
class SauvegardeDepot extends DepotBase {
  SauvegardeDepot(super.db, {super.horloge, this.garder = 30});

  final int garder;

  static String _d2(int n) => n.toString().padLeft(2, '0');

  String _nom(DateTime t) {
    final u = t.toUtc();
    return 'guesto-caisse-${u.year}${_d2(u.month)}${_d2(u.day)}-${_d2(u.hour)}${_d2(u.minute)}${_d2(u.second)}.sqlite';
  }

  /// Copie la base dans [dossier]. Renvoie le fichier créé.
  Future<File> sauvegarder(Directory dossier) async {
    await dossier.create(recursive: true);
    final f = File(
      '${dossier.path}${Platform.pathSeparator}${_nom(horloge())}',
    );
    if (f.existsSync()) f.deleteSync();
    await db.customStatement("VACUUM INTO '${f.path.replaceAll("'", "''")}'");
    await _purger(dossier);
    return f;
  }

  Future<List<File>> lister(Directory dossier) async {
    if (!dossier.existsSync()) return const [];
    final l = [
      for (final e in dossier.listSync().whereType<File>())
        if (e.uri.pathSegments.last.startsWith('guesto-caisse-') &&
            e.path.endsWith('.sqlite'))
          e,
    ]..sort((a, b) => b.path.compareTo(a.path));
    return l;
  }

  Future<void> _purger(Directory dossier) async {
    final tous = await lister(dossier);
    for (final f in tous.skip(garder)) {
      f.deleteSync();
    }
  }

  /// Vérifie qu'une sauvegarde s'ouvre et contient bien une caisse, SANS la
  /// toucher. Renvoie le nombre de commandes qu'elle contient.
  static Future<int> verifier(File fichier) async {
    if (!fichier.existsSync()) {
      throw const RegleCaisseException('Sauvegarde introuvable.');
    }
    final base = CaisseDb(NativeDatabase(fichier));
    try {
      final n = base.orders.id.count();
      final ligne = await (base.selectOnly(
        base.orders,
      )..addColumns([n])).getSingle();
      final total = ligne.read(n) ?? 0;
      return total;
    } catch (_) {
      throw const RegleCaisseException(
        "Ce fichier n'est pas une sauvegarde valide de la caisse.",
      );
    } finally {
      await base.close();
    }
  }
}

/// Sauvegarde automatique : toutes les heures, et à chaque clôture Z.
class BoucleSauvegarde {
  BoucleSauvegarde(
    this._depot,
    this._dossier, {
    this.intervalle = const Duration(hours: 1),
  });

  final SauvegardeDepot _depot;
  final Future<Directory> Function() _dossier;
  final Duration intervalle;
  Timer? _timer;

  Future<void> maintenant() async {
    try {
      await _depot.sauvegarder(await _dossier());
    } catch (_) {
      // Une sauvegarde manquée ne doit jamais gêner le service.
    }
  }

  void demarrer() {
    _timer ??= Timer.periodic(intervalle, (_) => unawaited(maintenant()));
  }

  void arreter() {
    _timer?.cancel();
    _timer = null;
  }
}
