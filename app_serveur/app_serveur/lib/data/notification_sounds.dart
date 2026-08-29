import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';

/// Jingles de notification de l'App Serveur — UN SON PAR TYPE D'ÉVÉNEMENT,
/// pour que le serveur reconnaisse l'alerte sans sortir le téléphone :
///
///   nouvelleCommande → « commande à confirmer » (voix, 2,5 s)
///   pret             → « commande prête » (voix, 2,5 s)
///   paiement         → appel à l'addition / demande de règlement (voix, 2,4 s)
///   message          → message du client (voix, 1 s)
///   ajoutAValider    → trois notes montantes (le client a complété)
///   statut           → deux notes descendantes (commande qui avance)
///   info             → note neutre (système, invitations…)
///
/// Les quatre premiers sont les enregistrements fournis (MP3, assets/sounds/) ;
/// les trois derniers restent des jingles courts (WAV). Le volume suit le média
/// du téléphone. Chaque lecture est best-effort : un souci audio ne doit jamais
/// casser le fil des commandes — on retombe alors sur le bip système.
///
/// ⚠️ CECI NE JOUE QUE L'APPLICATION OUVERTE. Téléphone en poche ou app fermée,
/// c'est Android qui affiche la notification, et le son vient alors du CANAL —
/// déclaré côté natif dans `android/app/src/main/kotlin/tn/guesto/serveur/
/// GuestoApplication.kt`, avec les mêmes fichiers recopiés dans
/// `android/app/src/main/res/raw/`. Le canal est choisi par l'Edge Function
/// `supabase/functions/push-notification/index.ts`, qui recopie la table de
/// correspondance de [NotificationSounds.forNotification]. **Les trois doivent
/// rester alignés**, sinon un même événement sonne différemment selon que
/// l'application est ouverte ou non.
enum NotifSound {
  nouvelleCommande('sounds/commande_a_confirmer.mp3'),
  pret('sounds/pret.mp3'),
  paiement('sounds/appel_paiement.mp3'),
  message('sounds/message.mp3'),
  // Même annonce que « nouvelle commande » : dans les deux cas, il y a des
  // articles à valider en salle — c'est le même geste attendu du serveur.
  ajoutAValider('sounds/commande_a_confirmer.mp3'),
  statut('sounds/message.mp3'),
  info('sounds/message.mp3');

  const NotifSound(this.asset);
  final String asset;
}

class NotificationSounds {
  NotificationSounds._();

  static final AudioPlayer _player = AudioPlayer()
    ..setReleaseMode(ReleaseMode.stop);

  /// Choisit le son d'une notification d'après son titre (et le vibreur pour
  /// les événements qui réclament une action immédiate).
  static NotifSound forNotification({
    required String kind,
    required String title,
  }) {
    final t = title.toLowerCase();
    if (t.contains('ajout à valider')) return NotifSound.ajoutAValider;
    // « encaisse » et non « encaisser » : le titre réellement émis par la base
    // est « Demande d'encaissement » — la forme verbale ne correspondait à
    // rien, et l'appel à l'addition retombait sur la note neutre.
    if (t.contains('paiement') ||
        t.contains('régler') ||
        t.contains('addition') ||
        t.contains('encaisse')) {
      return NotifSound.paiement;
    }
    if (t.contains('message') || kind == 'chat') return NotifSound.message;
    if (t.contains('nouvelle commande')) return NotifSound.nouvelleCommande;
    // « Commande prête » a son propre enregistrement : c'est l'alerte qui
    // envoie le serveur chercher l'assiette, elle doit s'entendre autrement
    // qu'un simple changement d'étape. « servie » est l'ancien libellé, encore
    // émis par les bases où le patch de renommage n'a pas été rejoué.
    if (t.contains('prête') || t.contains('pret') || t.contains('servie')) {
      return NotifSound.pret;
    }
    // Passage en cuisine et autres avancements : jingle court par défaut.
    if (t.contains('commande') || t.contains('préparation')) {
      return NotifSound.statut;
    }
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
