import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';

/// Mise à jour de l'App Serveur SANS Play Store.
///
/// L'application lit un petit manifeste publié à côté de l'APK
/// (`/app/version.json`), se compare à lui, télécharge le nouveau fichier et le
/// remet à l'installateur d'Android.
///
/// ⚠️ CE N'EST PAS UNE INSTALLATION SILENCIEUSE, et aucune application ordinaire
/// ne peut en faire une : seul un propriétaire d'appareil (MDM) ou une app
/// signée par le système en a le droit. Le serveur voit l'écran d'installation
/// d'Android et confirme. Ce qu'on lui épargne — et c'est tout l'enjeu — c'est
/// d'aller chercher le fichier sur le site, de le retrouver dans ses
/// téléchargements, et surtout de SAVOIR qu'une version existe.
///
/// Tout est BEST-EFFORT : pas de réseau, manifeste illisible, site injoignable —
/// l'application démarre normalement. Une mise à jour ratée ne doit jamais
/// empêcher un service.
class UpdateService {
  UpdateService._();

  /// Manifeste publié avec l'APK. `NEXT_PUBLIC_SITE_URL` côté web sert la même
  /// origine ; ici l'adresse est en dur, l'application ne connaît pas
  /// l'environnement de build.
  static const manifestUrl = String.fromEnvironment(
    'GUESTO_UPDATE_URL',
    defaultValue: 'https://www.guesto-service.com/app/version.json',
  );

  static const _canal = MethodChannel('tn.guesto.serveur/updates');

  /// Version installée (`versionCode`, le `+N` de pubspec.yaml).
  static Future<int> versionInstallee() async {
    final info = await PackageInfo.fromPlatform();
    return int.tryParse(info.buildNumber) ?? 0;
  }

  /// Nom de version affichable (« 1.1.0 »).
  static Future<String> nomVersionInstallee() async {
    final info = await PackageInfo.fromPlatform();
    return info.version;
  }

  /// Interroge le manifeste. `null` si l'app est à jour, ou si rien n'a pu être
  /// lu — les deux se traitent pareil : on ne dérange pas le serveur.
  static Future<AppUpdate?> chercher() async {
    // Android uniquement : sur iOS, un APK n'a aucun sens, et l'installation
    // hors store est impossible.
    if (!Platform.isAndroid) return null;

    try {
      final reponse = await http
          .get(Uri.parse(manifestUrl))
          .timeout(const Duration(seconds: 8));
      if (reponse.statusCode != 200) return null;

      final json = jsonDecode(reponse.body) as Map<String, dynamic>;
      final distante = (json['versionCode'] as num?)?.toInt() ?? 0;
      final plancher = (json['minVersionCode'] as num?)?.toInt() ?? 0;
      final url = (json['apkUrl'] as String?)?.trim() ?? '';
      if (distante == 0 || url.isEmpty) return null;

      final locale = await versionInstallee();
      if (distante <= locale) return null;

      return AppUpdate(
        versionCode: distante,
        versionName: (json['versionName'] as String?)?.trim() ?? '$distante',
        apkUrl: url,
        notes: ((json['notes'] as List?) ?? const [])
            .map((e) => '$e')
            .where((e) => e.trim().isNotEmpty)
            .toList(),
        // OBLIGATOIRE quand la version installée est passée sous le plancher :
        // à ce moment-là, l'ancienne application ment au serveur (un titre de
        // notification qui a changé, une colonne qui n'existe plus) et la
        // laisser tourner coûte plus cher qu'un service interrompu.
        obligatoire: locale < plancher,
      );
    } catch (e) {
      debugPrint('Vérification de mise à jour impossible : $e');
      return null;
    }
  }

  /// L'utilisateur nous autorise-t-il à installer des applications ?
  static Future<bool> peutInstaller() async {
    try {
      return await _canal.invokeMethod<bool>('peutInstaller') ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Ouvre le réglage Android où cette autorisation se donne.
  static Future<void> ouvrirReglageInstallation() async {
    try {
      await _canal.invokeMethod<void>('ouvrirReglageInstallation');
    } catch (e) {
      debugPrint('Réglage d\'installation inaccessible : $e');
    }
  }

  /// Télécharge l'APK dans le cache de l'application, en signalant la
  /// progression, puis le remet à l'installateur.
  ///
  /// Le cache, et non les téléchargements publics : le fichier n'a aucune
  /// raison de traîner dans la galerie du serveur, et Android le nettoie tout
  /// seul si la place manque. C'est aussi le seul dossier que le FileProvider
  /// expose (cf. res/xml/provider_paths.xml).
  ///
  /// [onProgres] reçoit une valeur de 0 à 1, ou `null` quand le serveur
  /// n'annonce pas la taille du fichier.
  static Future<String?> telecharger(
    AppUpdate maj, {
    void Function(double? progres)? onProgres,
  }) async {
    try {
      final dossier = await getTemporaryDirectory();
      final cible = File(
        '${dossier.path}/guesto-serveur-${maj.versionCode}.apk',
      );

      // Déjà téléchargé (installation interrompue, reprise) : on ne recommence
      // pas 55 Mo sur la 4G du restaurant.
      if (await cible.exists() && await cible.length() > 1024 * 1024) {
        return cible.path;
      }

      final client = http.Client();
      try {
        final requete = http.Request('GET', Uri.parse(maj.apkUrl));
        final reponse = await client.send(requete);
        if (reponse.statusCode != 200) return null;

        final total = reponse.contentLength;
        var recu = 0;
        final sortie = cible.openWrite();
        await reponse.stream
            .map((morceau) {
              recu += morceau.length;
              onProgres?.call(
                total == null || total == 0 ? null : recu / total,
              );
              return morceau;
            })
            .pipe(sortie);
        await sortie.close();
      } finally {
        client.close();
      }

      // Un fichier tronqué (réseau coupé) s'installerait en échec sans rien
      // expliquer : on préfère le supprimer et laisser réessayer.
      if (await cible.length() < 1024 * 1024) {
        await cible.delete();
        return null;
      }
      return cible.path;
    } catch (e) {
      debugPrint('Téléchargement de la mise à jour impossible : $e');
      return null;
    }
  }

  /// Ouvre l'écran d'installation d'Android sur l'APK téléchargé.
  static Future<bool> installer(String chemin) async {
    try {
      return await _canal.invokeMethod<bool>('installer', {'chemin': chemin}) ??
          false;
    } catch (e) {
      debugPrint('Installation impossible : $e');
      return false;
    }
  }
}

/// Une mise à jour disponible, telle que décrite par le manifeste.
class AppUpdate {
  final int versionCode;
  final String versionName;
  final String apkUrl;
  final List<String> notes;

  /// `true` = la version installée est passée sous `minVersionCode` : l'écran
  /// ne se referme plus tant que la mise à jour n'est pas faite.
  final bool obligatoire;

  const AppUpdate({
    required this.versionCode,
    required this.versionName,
    required this.apkUrl,
    required this.notes,
    required this.obligatoire,
  });
}
