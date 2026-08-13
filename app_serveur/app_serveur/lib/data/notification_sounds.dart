import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';

/// Jingles de notification de l'App Serveur — UN SON PAR TYPE D'ÉVÉNEMENT,
/// pour que le serveur reconnaisse l'alerte sans sortir le téléphone :
///
///   nouvelleCommande → double ding insistant (à confirmer en salle)
///   ajoutAValider    → trois notes montantes (le client a complété)
///   paiement         → arpège « caisse » (encaissement à traiter)
///   message          → pop doux (chat client)
///   statut           → deux notes descendantes (commande qui avance)
///   info             → note neutre (système, invitations…)
///
/// Fichiers WAV embarqués (assets/sounds/), volume géré par le média du
/// téléphone. Chaque lecture est best-effort : un souci audio ne doit jamais
/// casser le fil des commandes — on retombe alors sur le bip système.
enum NotifSound {
  nouvelleCommande('sounds/nouvelle_commande.wav'),
  ajoutAValider('sounds/ajout_a_valider.wav'),
  paiement('sounds/paiement.wav'),
  message('sounds/message.wav'),
  statut('sounds/statut_commande.wav'),
  info('sounds/info.wav');

  const NotifSound(this.asset);
  final String asset;
}

class NotificationSounds {
  NotificationSounds._();

  static final AudioPlayer _player = AudioPlayer()
    ..setReleaseMode(ReleaseMode.stop);

  /// Choisit le son d'une notification d'après son titre (et le vibreur pour
  /// les événements qui réclament une action immédiate).
  static NotifSound forNotification({required String kind, required String title}) {
    final t = title.toLowerCase();
    if (t.contains('ajout à valider')) return NotifSound.ajoutAValider;
    if (t.contains('paiement') || t.contains('régler') || t.contains('encaisser')) {
      return NotifSound.paiement;
    }
    if (t.contains('message') || kind == 'chat') return NotifSound.message;
    if (t.contains('nouvelle commande')) return NotifSound.nouvelleCommande;
    if (t.contains('commande')) return NotifSound.statut;
    return NotifSound.info;
  }

  static Future<void> play(NotifSound sound) async {
    try {
      await _player.stop();
      await _player.play(AssetSource(sound.asset));
    } catch (_) {
      // Lecture impossible (asset manquant, focus audio refusé…) :
      // bip système en secours, l'alerte reste audible.
      SystemSound.play(SystemSoundType.alert);
    }
  }
}
