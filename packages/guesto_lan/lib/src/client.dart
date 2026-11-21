import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'modeles.dart';

/// Client de la caisse. Toutes les méthodes lèvent [ErreurLan] avec un message
/// en français affichable tel quel.
class ClientLan {
  ClientLan({required this.hote, this.port = 8787, this.jeton, this.session});

  final String hote;
  final int port;

  /// Jeton de l'appareil (obtenu à l'appairage).
  String? jeton;

  /// Session de la personne connectée par PIN.
  String? session;

  final HttpClient _http = HttpClient()
    ..connectionTimeout = const Duration(seconds: 4);

  /// [chemin] peut porter une requête (`/x?faites=1`) : elle est séparée du
  /// chemin, sinon le `?` serait encodé dedans et la route introuvable.
  Uri _uri(String chemin) {
    final i = chemin.indexOf('?');
    return Uri(
      scheme: 'http',
      host: hote,
      port: port,
      path: i < 0 ? chemin : chemin.substring(0, i),
      query: i < 0 ? null : chemin.substring(i + 1),
    );
  }

  Future<Map<String, Object?>> _appel(String methode, String chemin,
      [Map<String, Object?>? corps]) async {
    try {
      final req = await _http.openUrl(methode, _uri(chemin));
      req.headers.contentType = ContentType.json;
      if (jeton != null) req.headers.set('Authorization', 'Bearer $jeton');
      if (session != null) req.headers.set('X-Session', session!);
      if (corps != null) req.add(utf8.encode(jsonEncode(corps)));
      final rep = await req.close().timeout(const Duration(seconds: 12));
      final texte = await rep.transform(utf8.decoder).join();
      final Map<String, Object?> json = texte.isEmpty
          ? const {}
          : (jsonDecode(texte) as Map<String, Object?>);
      if (rep.statusCode >= 400) {
        throw ErreurLan(
          '${json['erreur'] ?? 'Erreur ${rep.statusCode}'}',
          statut: rep.statusCode,
          droit: json['code'] == 'droit',
        );
      }
      return json;
    } on SocketException catch (e) {
      throw ErreurLan('Caisse injoignable ($hote:$port) : ${_cause(e)}');
    } on TimeoutException {
      throw ErreurLan('Caisse injoignable ($hote:$port) : délai dépassé');
    } on HttpException catch (e) {
      throw ErreurLan('Erreur réseau : ${e.message}');
    }
  }

  void fermer() => _http.close(force: true);

  // ── Connexion ─────────────────────────────────────────────────────────────

  /// Nom du restaurant, sans authentification.
  Future<String> sante() async =>
      '${(await _appel('GET', '/sante'))['restaurant']}';

  /// Appairage : le code à 6 chiffres affiché sur la caisse donne un jeton.
  /// [genre] : `serveur` ou `cuisine` ; [stationId] pour un écran de poste.
  Future<String> appairer(
      {required String code,
      required String nom,
      String genre = 'serveur',
      String? stationId}) async {
    final r = await _appel('POST', '/appairage',
        {'code': code, 'nom': nom, 'genre': genre, 'stationId': stationId});
    jeton = '${r['jeton']}';
    return jeton!;
  }

  /// Connexion par PIN. Une même personne a une session par appareil.
  Future<LanActeur> connexionPin(String pin) async {
    final r = await _appel('POST', '/pin', {'pin': pin});
    session = '${r['session']}';
    return LanActeur.depuis(r['acteur']! as Map<String, Object?>);
  }

  Future<void> deconnexion() async {
    if (session == null) return;
    try {
      await _appel('POST', '/deconnexion');
    } finally {
      session = null;
    }
  }

  // ── Salle ─────────────────────────────────────────────────────────────────

  Future<LanCarte> carte() async =>
      LanCarte.depuis(await _appel('GET', '/carte'));

  Future<List<LanTable>> salle() async => [
        for (final t
            in ((await _appel('GET', '/salle'))['tables']! as List<Object?>)
                .cast<Map<String, Object?>>())
          LanTable.depuis(t),
      ];

  Future<LanCommande> commande(String id) async =>
      LanCommande.depuis(await _appel('GET', '/commandes/$id'));

  /// Ouvre une commande sur la table (ou renvoie celle qui est déjà ouverte).
  Future<LanCommande> ouvrirCommande(String tableId,
          {int couverts = 1}) async =>
      LanCommande.depuis(await _appel(
          'POST', '/commandes', {'tableId': tableId, 'couverts': couverts}));

  Future<LanCommande> ajouterArticle(
    String commandeId,
    String produitId, {
    int quantite = 1,
    String? note,
    String? variante,
    Map<String, int> supplements = const {},
  }) async =>
      LanCommande.depuis(await _appel('POST', '/commandes/$commandeId/lignes', {
        'produitId': produitId,
        'quantite': quantite,
        'note': note,
        'variante': variante,
        'supplements': supplements,
      }));

  Future<LanCommande> changerQuantite(String ligneId, int quantite,
          {String? autorisationPin}) async =>
      LanCommande.depuis(await _appel('PUT', '/lignes/$ligneId/quantite',
          {'quantite': quantite, 'autorisationPin': autorisationPin}));

  Future<LanCommande> annulerLigne(String ligneId, String motif,
          {String? autorisationPin}) async =>
      LanCommande.depuis(await _appel('POST', '/lignes/$ligneId/annuler',
          {'motif': motif, 'autorisationPin': autorisationPin}));

  Future<LanCommande> envoyerEnCuisine(String commandeId) async =>
      LanCommande.depuis(
          await _appel('POST', '/commandes/$commandeId/envoyer'));

  /// Fait avancer la commande (`preparing`, `served`…). La caisse enchaîne les
  /// étapes que le parcours du restaurant a retirées.
  Future<LanCommande> avancer(String commandeId, String vers) async =>
      LanCommande.depuis(
          await _appel('POST', '/commandes/$commandeId/etape', {'vers': vers}));

  Future<LanCommande> transferer(String commandeId, String tableId) async =>
      LanCommande.depuis(await _appel(
          'POST', '/commandes/$commandeId/transferer', {'tableId': tableId}));

  /// Imprime l'addition à la caisse.
  Future<void> demanderAddition(String commandeId) async =>
      _appel('POST', '/commandes/$commandeId/addition');

  /// Prévient la caisse que la table veut payer (son + notification).
  Future<void> demanderEncaissement(String commandeId) async =>
      _appel('POST', '/commandes/$commandeId/demande-encaissement');

  // ── Ce que l'App Serveur lit en ligne ─────────────────────────────────────

  Future<LanRestaurant> restaurant() async =>
      LanRestaurant.depuis(await _appel('GET', '/restaurant'));

  /// Commandes EN COURS, complètes (toute la salle, ou la table [tableId]).
  Future<List<LanCommande>> commandes({String? tableId}) async => [
        for (final c in ((await _appel('GET',
                    '/commandes${tableId == null ? '' : '?table=${Uri.encodeQueryComponent(tableId)}'}'))[
                'commandes']! as List<Object?>)
            .cast<Map<String, Object?>>())
          LanCommande.depuis(c),
      ];

  /// Commandes ENCAISSÉES depuis [depuis] ; [moi] : celles de la personne connectée.
  Future<List<LanEncaissee>> historique(
      {DateTime? depuis, bool moi = false}) async {
    final q = [
      if (depuis != null)
        'depuis=${Uri.encodeQueryComponent(depuis.toUtc().toIso8601String())}',
      if (moi) 'moi=1',
    ].join('&');
    return [
      for (final c in ((await _appel(
                  'GET', '/historique${q.isEmpty ? '' : '?$q'}'))['commandes']!
              as List<Object?>)
          .cast<Map<String, Object?>>())
        LanEncaissee.depuis(c),
    ];
  }

  /// Annule toute une commande non encaissée. Un plat déjà en cuisine demande le
  /// code d'un responsable ([autorisationPin]).
  Future<LanCommande> annulerCommande(String commandeId, String motif,
          {String? autorisationPin}) async =>
      LanCommande.depuis(await _appel('POST', '/commandes/$commandeId/annuler',
          {'motif': motif, 'autorisationPin': autorisationPin}));

  Future<LanCommande> changerNote(String ligneId, String? note) async =>
      LanCommande.depuis(
          await _appel('PUT', '/lignes/$ligneId/note', {'note': note}));

  Future<List<LanRupture>> ruptures() async => [
        for (final p in ((await _appel('GET', '/ruptures'))['produits']!
                as List<Object?>)
            .cast<Map<String, Object?>>())
          LanRupture.depuis(p),
      ];

  Future<void> marquerRupture(String produitId, {bool rupture = true}) async =>
      _appel('POST', '/produits/$produitId/rupture', {'rupture': rupture});

  /// Tout remettre à la carte ; renvoie le nombre de plats remis.
  Future<int> leverRuptures() async =>
      ((await _appel('POST', '/ruptures/lever'))['nombre'] as num?)?.toInt() ??
      0;

  // ── Écran de poste (cuisine, bar) ─────────────────────────────────────────

  Future<List<LanPoste>> postes() async => [
        for (final p
            in ((await _appel('GET', '/postes'))['postes']! as List<Object?>)
                .cast<Map<String, Object?>>())
          LanPoste.depuis(p),
      ];

  /// Ce qu'un poste doit préparer : lignes envoyées et pas encore prêtes.
  /// Avec [faites] : l'historique, les assiettes déjà marquées prêtes.
  Future<List<LanBon>> bons(String stationId, {bool faites = false}) async => [
        for (final b in ((await _appel('GET',
                    '/postes/$stationId/bons${faites ? '?faites=1' : ''}'))[
                'bons']! as List<Object?>)
            .cast<Map<String, Object?>>())
          LanBon.depuis(b),
      ];

  /// Marque [unites] assiettes d'une ligne comme PRÊTES. Quand tout est prêt, la
  /// commande passe « Prête » et les serveurs sont prévenus.
  Future<void> marquerPret(String ligneId, {int unites = 1}) async =>
      _appel('POST', '/lignes/$ligneId/pret', {'unites': unites});

  /// Défait un « prêt » (assiette rayée par erreur). Une commande déjà « Prête »
  /// le reste : le cycle de commande ne revient jamais en arrière.
  Future<void> annulerPret(String ligneId, {int unites = 1}) async =>
      _appel('POST', '/lignes/$ligneId/annuler-pret', {'unites': unites});

  // ── Événements ────────────────────────────────────────────────────────────

  /// Flux d'événements de la caisse (WebSocket). Le flux se ferme si la connexion
  /// tombe : l'appelant se reconnecte. S'arrête proprement quand on cesse de
  /// l'écouter (la fermeture ne bloque pas).
  Stream<LanEvenement> evenements() {
    WebSocket? ws;
    late StreamController<LanEvenement> c;
    c = StreamController<LanEvenement>(
      onListen: () async {
        try {
          ws = await WebSocket.connect('ws://$hote:$port/ws',
              headers: {if (jeton != null) 'Authorization': 'Bearer $jeton'});
          ws!.listen(
            (m) {
              if (m is String && !c.isClosed) {
                c.add(
                    LanEvenement.depuis(jsonDecode(m) as Map<String, Object?>));
              }
            },
            onError: (Object e) {
              if (!c.isClosed) {
                c.addError(ErreurLan('Connexion à la caisse perdue : $e'));
              }
            },
            onDone: () {
              if (!c.isClosed) c.close();
            },
          );
        } catch (e) {
          if (!c.isClosed) {
            c.addError(ErreurLan('Connexion aux événements impossible : $e'));
            await c.close();
          }
        }
      },
      // On ne FAIT PAS attendre l'appelant : la poignée de main de fermeture
      // d'une WebSocket peut traîner, et l'écran n'a pas à la subir.
      onCancel: () {
        final w = ws;
        if (w != null) {
          unawaited(w
              .close()
              .timeout(const Duration(seconds: 2), onTimeout: () {})
              .catchError((Object _) {}));
        }
      },
    );
    return c.stream;
  }
}

/// Cause d'une panne réseau, en français (le message du système est en anglais).
/// Codes d'erreur : 111 Linux/Android, 61 macOS, 10061 Windows = connexion refusée ;
/// 113/101/65/51 et 10051/10065 = hôte ou réseau inaccessible.
String _cause(SocketException e) {
  switch (e.osError?.errorCode) {
    case 111 || 61 || 10061:
      return 'connexion refusée — la caisse est-elle lancée sur ce port ?';
    case 113 || 101 || 65 || 51 || 10051 || 10065:
      return 'adresse inaccessible — même Wi-Fi que la caisse ?';
  }
  return 'connexion impossible';
}
