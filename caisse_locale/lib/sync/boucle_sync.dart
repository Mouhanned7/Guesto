import 'dart:async';

import 'moteur_sync.dart';

/// Synchronisation en arrière-plan : on pousse et on tire à intervalle
/// régulier, la configuration moins souvent. Ne lève jamais : une erreur est
/// montrée dans l'état du moteur, la caisse continue de vendre.
class BoucleSync {
  BoucleSync(
    this._moteur, {
    this.intervalle = const Duration(seconds: 15),
    this.toutesLesConfigs = 20,
  });

  final MoteurSync _moteur;
  final Duration intervalle;

  /// Une descente de configuration tous les N tours (20 × 15 s = 5 min).
  final int toutesLesConfigs;

  Timer? _timer;
  var _tour = 0;

  void demarrer() {
    _timer ??= Timer.periodic(intervalle, (_) => unawaited(unTour()));
    unawaited(unTour(config: true));
  }

  Future<void> unTour({bool config = false}) async {
    try {
      await _moteur.synchroniser(
        config: config || _tour % toutesLesConfigs == 0,
      );
    } catch (_) {
      // Un refus de règle (ex. liaison refusée) ou une erreur inattendue ne
      // doit jamais arrêter la boucle ; l'état du moteur le dit déjà.
    } finally {
      _tour++;
    }
  }

  void arreter() {
    _timer?.cancel();
    _timer = null;
  }
}
