import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:drift/drift.dart' show OrderingTerm;
import 'package:guesto_core/guesto_core.dart';

import '../data/base.dart';
import '../data/catalogue.dart';
import '../data/depot_base.dart';
import '../data/services.dart';

/// Les adresses IPv4 de cette machine sur le réseau local, pour les afficher
/// (saisie manuelle sur un téléphone, QR d'appairage).
Future<List<String>> adressesLocales() async {
  final l = await NetworkInterface.list(type: InternetAddressType.IPv4);
  return [
    for (final i in l)
      for (final a in i.addresses)
        if (!a.isLoopback) a.address,
  ];
}

/// Serveur du réseau local : la caisse parle aux téléphones des serveurs et aux
/// écrans cuisine, SANS Internet.
///
/// SÉCURITÉ. Le trafic est en HTTP clair sur le réseau du restaurant (pas de
/// certificat possible sur une adresse privée). Chaque appareil s'appaire une
/// fois avec un code affiché sur la caisse et reçoit un jeton ; chaque personne
/// se connecte par PIN (avec la limite d'essais de la caisse). Les DROITS sont
/// ceux des dépôts : un serveur ne peut pas encaisser, quoi que dise son
/// téléphone. Le réseau Wi-Fi du restaurant doit être protégé : quiconque y est
/// peut écouter.
///
/// Route par route, voir `packages/guesto_lan` pour le client correspondant.
class ServeurLan {
  ServeurLan(
    this.s, {
    this.port = 8787,
    this.portDecouverte = 8788,
    Random? hasard,
  }) : _hasard = hasard ?? Random.secure();

  final Services s;
  final int port;
  final int portDecouverte;
  final Random _hasard;

  HttpServer? _srv;
  RawDatagramSocket? _udp;
  StreamSubscription<List<Commande>>? _abonnement;
  Timer? _debounce;
  String _signatureSalle = '';

  /// Sockets connectés → genre de l'appareil (`serveur` / `cuisine`).
  final Map<WebSocket, String> _sockets = {};
  final Map<String, _Session> _sessions = {};

  /// Événements à montrer sur la caisse elle-même (demande d'encaissement,
  /// commande prête…).
  final StreamController<Map<String, Object?>> _evenementsCaisse =
      StreamController.broadcast();
  Stream<Map<String, Object?>> get evenementsCaisse => _evenementsCaisse.stream;

  int get portEcoute => _srv?.port ?? port;
  bool get actif => _srv != null;

  Future<void> demarrer({InternetAddress? adresse}) async {
    _srv = await HttpServer.bind(adresse ?? InternetAddress.anyIPv4, port);
    _srv!.listen(_traiter, onError: (_) {});
    // Quand quoi que ce soit change dans les commandes (depuis la caisse ou un
    // téléphone), les appareils rechargent leur salle.
    _abonnement = s.commandes.suivreOuvertes().listen((cmds) {
      final sig = cmds
          .map((c) => '${c.id}:${c.statut}:${c.total}:${c.tableId}')
          .join('|');
      if (sig != _signatureSalle) {
        _signatureSalle = sig;
        _diffuserSalle();
      }
    });
    try {
      _udp = await RawDatagramSocket.bind(
        InternetAddress.anyIPv4,
        portDecouverte,
        reuseAddress: true,
      );
      _udp!.broadcastEnabled = true;
      _udp!.listen(_decouverte);
    } on SocketException {
      // Port de découverte déjà pris : la saisie manuelle de l'adresse reste possible.
      _udp = null;
    }
  }

  Future<void> arreter() async {
    _debounce?.cancel();
    await _abonnement?.cancel();
    _udp?.close();
    for (final w in _sockets.keys.toList()) {
      // Pas d'attente de la poignée de main : un téléphone parti ne doit pas bloquer l'arrêt.
      unawaited(
        w
            .close()
            .timeout(const Duration(seconds: 1), onTimeout: () {})
            .catchError((Object _) {}),
      );
    }
    _sockets.clear();
    await _srv?.close(force: true);
    _srv = null;
    _udp = null;
  }

  void _decouverte(RawSocketEvent e) {
    if (e != RawSocketEvent.read) return;
    final d = _udp?.receive();
    if (d == null ||
        utf8.decode(d.data, allowMalformed: true).trim() != 'GUESTO?') {
      return;
    }
    _udp?.send(
      utf8.encode(
        jsonEncode({
          'guesto': 1,
          'restaurant': s.catalogue.restaurant?.nom ?? 'Restaurant',
          'port': portEcoute,
        }),
      ),
      d.address,
      d.port,
    );
  }

  // ── Diffusion ─────────────────────────────────────────────────────────────

  void _diffuser(Map<String, Object?> evenement, {String? cible}) {
    final texte = jsonEncode(evenement);
    for (final e in _sockets.entries.toList()) {
      if (cible != null && e.value != cible) continue;
      try {
        e.key.add(texte);
      } catch (_) {
        _sockets.remove(e.key);
      }
    }
  }

  void _diffuserSalle() {
    _debounce?.cancel();
    _debounce = Timer(
      const Duration(milliseconds: 150),
      () => _diffuser({'type': 'salle'}),
    );
  }

  void _notifier(
    String titre,
    String corps,
    String son, {
    String? commandeId,
    String? cible,
    bool surCaisse = true,
  }) {
    final e = {
      'type': 'notification',
      'titre': titre,
      'corps': corps,
      'son': son,
      'commandeId': commandeId,
    };
    _diffuser(e, cible: cible);
    if (surCaisse) _evenementsCaisse.add(e);
  }

  // ── Dispatch ──────────────────────────────────────────────────────────────

  Future<void> _traiter(HttpRequest req) async {
    try {
      final seg = req.uri.pathSegments;
      final corps = await _lireCorps(req);
      final reponse = await _router(req, seg, corps);
      if (reponse == null) return; // WebSocket : déjà géré
      _repondre(req, 200, reponse);
    } on _Http catch (e) {
      _repondre(req, e.statut, {
        'erreur': e.message,
        if (e.droit) 'code': 'droit',
      });
    } on DroitInsuffisant catch (e) {
      _repondre(req, 403, {'erreur': e.message, 'code': 'droit'});
    } on RegleCaisseException catch (e) {
      _repondre(req, 422, {'erreur': e.message});
    } on FormatException catch (e) {
      _repondre(req, 400, {'erreur': 'Requête illisible : ${e.message}'});
    } catch (_) {
      _repondre(req, 500, {'erreur': 'Erreur interne de la caisse.'});
    }
  }

  Future<Map<String, Object?>> _lireCorps(HttpRequest req) async {
    if (req.method == 'GET' || req.method == 'DELETE') return const {};
    final t = await utf8.decoder.bind(req).join();
    if (t.trim().isEmpty) return const {};
    final j = jsonDecode(t);
    if (j is! Map<String, Object?>) {
      throw const FormatException('objet JSON attendu');
    }
    return j;
  }

  void _repondre(HttpRequest req, int statut, Map<String, Object?> json) {
    req.response
      ..statusCode = statut
      ..headers.contentType = ContentType.json
      ..write(jsonEncode(json));
    req.response.close();
  }

  // ── Authentification ──────────────────────────────────────────────────────

  Future<Appareil> _appareil(HttpRequest req) async {
    final h = req.headers.value('Authorization') ?? '';
    final jeton = h.startsWith('Bearer ')
        ? h.substring(7)
        : (req.uri.queryParameters['jeton'] ?? '');
    final a = jeton.isEmpty ? null : await s.appareils.verifier(jeton);
    if (a == null) {
      throw const _Http(
        401,
        "Appareil non appairé : appairez-le avec le code de la caisse.",
      );
    }
    return a;
  }

  Acteur _acteur(HttpRequest req, Appareil a) {
    final tok = req.headers.value('X-Session') ?? '';
    final ses = _sessions[tok];
    if (ses == null ||
        ses.appareilId != a.id ||
        ses.expire.isBefore(s.horloge())) {
      _sessions.remove(tok);
      throw const _Http(401, 'Session expirée : saisissez votre code.');
    }
    return ses.acteur;
  }

  Future<Acteur?> _autorisation(Map<String, Object?> corps) async {
    final pin = corps['autorisationPin'];
    if (pin is! String || pin.isEmpty) return null;
    final a = await s.personnel.identifierParPin(pin);
    if (a == null) {
      throw const _Http(403, "Code du responsable incorrect.", droit: true);
    }
    return a;
  }

  // ── Routes ────────────────────────────────────────────────────────────────

  Future<Map<String, Object?>?> _router(
    HttpRequest req,
    List<String> seg,
    Map<String, Object?> corps,
  ) async {
    final m = req.method;
    final route = seg.isEmpty ? '/' : '/${seg.join('/')}';

    if (m == 'GET' && route == '/sante') {
      return {
        'restaurant': s.catalogue.restaurant?.nom ?? 'Restaurant',
        'version': 1,
      };
    }
    if (m == 'POST' && route == '/appairage') {
      try {
        final r = await s.appareils.appairer(
          code: '${corps['code']}',
          nom: '${corps['nom'] ?? ''}',
          genre: '${corps['genre'] ?? 'serveur'}',
          stationId: corps['stationId'] as String?,
        );
        return {'jeton': r.jeton, 'appareilId': r.id};
      } on RegleCaisseException catch (e) {
        throw _Http(403, e.message);
      }
    }

    final appareil = await _appareil(req);

    if (m == 'GET' && route == '/ws') {
      final ws = await WebSocketTransformer.upgrade(req);
      _sockets[ws] = appareil.genre;
      ws.listen(
        (_) {},
        onDone: () => _sockets.remove(ws),
        onError: (_) => _sockets.remove(ws),
      );
      ws.add(jsonEncode({'type': 'salle'}));
      return null;
    }

    // Écrans de poste : autorisés pour les appareils « cuisine » ET « serveur ».
    if (route == '/postes' && m == 'GET') {
      final l =
          await (s.db.select(s.db.stations)
                ..where((x) => x.actif.equals(true))
                ..orderBy([(x) => OrderingTerm.asc(x.ordre)]))
              .get();
      return {
        'postes': [
          for (final p in l) {'id': p.id, 'nom': p.nom},
        ],
      };
    }
    if (seg.length == 3 &&
        seg[0] == 'postes' &&
        seg[2] == 'bons' &&
        m == 'GET') {
      final faites = req.uri.queryParameters['faites'] == '1';
      final bons = await s.commandes.bonsDuPoste(seg[1], faites: faites);
      return {
        'bons': [
          for (final b in bons)
            {
              'commandeId': b.commande.id,
              'numero': numeroAffiche(b.commande),
              'tableLabel': b.tableLabel,
              'envoyeLe': b.commande.confirmeLe?.toIso8601String(),
              'canal': b.commande.canal,
              'lignes': [for (final l in b.lignes) _ligne(l)],
            },
        ],
      };
    }
    if (seg.length == 3 &&
        seg[0] == 'lignes' &&
        seg[2] == 'annuler-pret' &&
        m == 'POST') {
      await s.commandes.annulerPret(
        seg[1],
        unites: (corps['unites'] as num?)?.toInt() ?? 1,
      );
      _diffuserSalle();
      return {'ok': true};
    }
    if (seg.length == 3 &&
        seg[0] == 'lignes' &&
        seg[2] == 'pret' &&
        m == 'POST') {
      final l = await (s.db.select(
        s.db.orderItems,
      )..where((x) => x.id.equals(seg[1]))).getSingleOrNull();
      final prete = await s.commandes.marquerPret(
        seg[1],
        unites: (corps['unites'] as num?)?.toInt() ?? 1,
      );
      if (prete && l != null) {
        final c = await s.commandes.lire(l.commandeId);
        final t = await (s.db.select(
          s.db.salleTables,
        )..where((x) => x.id.equals(c.tableId))).getSingle();
        _notifier(
          'Commande prête',
          'Table ${t.label} · n° ${numeroAffiche(c)}',
          'pret',
          commandeId: c.id,
        );
      }
      _diffuserSalle();
      return {'ok': true, 'commandePrete': prete};
    }

    // Tout le reste : une PERSONNE connectée par PIN.
    if (m == 'POST' && route == '/pin') {
      final a = await s.personnel.identifierParPin('${corps['pin']}');
      if (a == null) throw const _Http(401, 'Code incorrect.');
      final tok = base64Url
          .encode(List<int>.generate(24, (_) => _hasard.nextInt(256)))
          .replaceAll('=', '');
      _sessions[tok] = _Session(
        a,
        appareil.id,
        s.horloge().add(const Duration(hours: 12)),
      );
      return {
        'session': tok,
        'acteur': {'id': a.id, 'nom': a.nom, 'role': a.role},
      };
    }
    final acteur = _acteur(req, appareil);

    if (m == 'POST' && route == '/deconnexion') {
      _sessions.remove(req.headers.value('X-Session'));
      return {'ok': true};
    }
    if (m == 'GET' && route == '/carte') return _carte();
    if (m == 'GET' && route == '/salle') return _salle();

    // ── Ce que l'App Serveur lit en ligne, servi par la caisse ──────────────
    // Restaurant et parcours de commande (étapes retirées par le patron).
    if (m == 'GET' && route == '/restaurant') {
      final r = s.catalogue.restaurant;
      return {
        'nom': r?.nom ?? 'Restaurant',
        'sansConfirmationServeur': r?.sansConfirmationServeur ?? false,
        'sansPreparation': r?.sansPreparation ?? false,
        'sansPrete': r?.sansPrete ?? false,
      };
    }
    // Commandes EN COURS (toute la salle, ou une table) — complètes.
    if (m == 'GET' && route == '/commandes') {
      final table = req.uri.queryParameters['table'];
      final l =
          await (s.db.select(s.db.orders)
                ..where((o) => o.statut.isNotIn(['paid', 'cancelled']))
                ..orderBy([(o) => OrderingTerm.desc(o.creeLe)]))
              .get();
      return {
        'commandes': [
          for (final c in l)
            if (table == null || c.tableId == table) await _commande(c.id),
        ],
      };
    }
    // Commandes ENCAISSÉES depuis une date : historique des tables, chiffre
    // du serveur (`moi=1` : seulement les siennes).
    if (m == 'GET' && route == '/historique') {
      final depuis = DateTime.tryParse(req.uri.queryParameters['depuis'] ?? '')
          ?.toUtc();
      final moi = req.uri.queryParameters['moi'] == '1';
      final l =
          await (s.db.select(s.db.orders)
                ..where((o) => o.statut.equals('paid'))
                ..orderBy([(o) => OrderingTerm.desc(o.payeLe)])
                ..limit(300))
              .get();
      final tables = {
        for (final t in await s.db.select(s.db.salleTables).get())
          t.id: t.label,
      };
      return {
        'commandes': [
          for (final c in l)
            if ((depuis == null || !(c.payeLe ?? c.creeLe).isBefore(depuis)) &&
                (!moi || c.serveurId == acteur.id))
              {
                'id': c.id,
                'tableId': c.tableId,
                'tableLabel': tables[c.tableId] ?? '?',
                'total': c.total,
                'payeLe': (c.payeLe ?? c.creeLe).toIso8601String(),
              },
        ],
      };
    }
    // Ruptures de stock — le serveur l'apprend au passe, il la marque.
    if (m == 'GET' && route == '/ruptures') {
      final cats = {for (final c in s.catalogue.categories) c.id: c.nom};
      final l = await (s.db.select(
        s.db.products,
      )..where((p) => p.disponible.equals(false))).get();
      return {
        'produits': [
          for (final p in l)
            {'id': p.id, 'nom': p.nom, 'categorie': cats[p.categorieId] ?? ''},
        ],
      };
    }
    if (m == 'POST' && route == '/ruptures/lever') {
      final l = await (s.db.select(
        s.db.products,
      )..where((p) => p.disponible.equals(false))).get();
      for (final p in l) {
        await s.admin.marquerRupture(p.id, false, acteur: acteur);
      }
      _diffuserSalle();
      return {'nombre': l.length};
    }
    if (seg.length == 3 &&
        seg[0] == 'produits' &&
        seg[2] == 'rupture' &&
        m == 'POST') {
      await s.admin.marquerRupture(
        seg[1],
        corps['rupture'] != false,
        acteur: acteur,
      );
      _diffuserSalle();
      return {'ok': true};
    }

    if (m == 'POST' && route == '/commandes') {
      final tableId = '${corps['tableId']}';
      final existante = await s.commandes.ouverteDeTable(tableId);
      final id =
          existante?.id ??
          await s.commandes.ouvrirVente(
            tableId: tableId,
            couverts: (corps['couverts'] as num?)?.toInt() ?? 1,
            acteur: acteur,
          );
      return _commande(id);
    }

    if (seg.length >= 2 && seg[0] == 'commandes') {
      final id = seg[1];
      if (seg.length == 2 && m == 'GET') return _commande(id);
      if (seg.length == 3 && m == 'POST') {
        switch (seg[2]) {
          case 'lignes':
            await s.commandes.ajouterArticle(
              commandeId: id,
              produitId: '${corps['produitId']}',
              quantite: (corps['quantite'] as num?)?.toInt(),
              note: corps['note'] as String?,
              variante: corps['variante'] as String?,
              supplements: {
                for (final e
                    in ((corps['supplements'] as Map<String, Object?>?) ??
                            const {})
                        .entries)
                  e.key: (e.value as num).toInt(),
              },
              acteur: acteur,
            );
            return _commande(id);
          case 'envoyer':
            final r = await s.tickets.envoyerEnCuisine(id, acteur: acteur);
            final c = await s.commandes.lire(id);
            final t = await (s.db.select(
              s.db.salleTables,
            )..where((x) => x.id.equals(c.tableId))).getSingle();
            _notifier(
              'Nouveau bon',
              'Table ${t.label} · ${r.plats} plat(s)',
              'commande_a_confirmer',
              commandeId: id,
              cible: 'cuisine',
              surCaisse: false,
            );
            _diffuserSalle();
            return _commande(id);
          case 'etape':
            final vers = StatutCommande.depuisSql('${corps['vers']}');
            if (vers == StatutCommande.paid ||
                vers == StatutCommande.cancelled) {
              throw const _Http(
                403,
                "L'encaissement et l'annulation d'une commande se font à la caisse.",
                droit: true,
              );
            }
            await s.commandes.avancer(id, vers);
            if (vers == StatutCommande.served) {
              final c = await s.commandes.lire(id);
              final t = await (s.db.select(
                s.db.salleTables,
              )..where((x) => x.id.equals(c.tableId))).getSingle();
              _notifier(
                'Commande prête',
                'Table ${t.label} · n° ${numeroAffiche(c)}',
                'pret',
                commandeId: id,
              );
            }
            return _commande(id);
          case 'transferer':
            await s.commandes.transferer(
              id,
              '${corps['tableId']}',
              acteur: acteur,
            );
            return _commande(id);
          case 'addition':
            await s.tickets.imprimerAddition(id, acteur: acteur);
            return {'ok': true};
          case 'demande-encaissement':
            final c = await s.commandes.lire(id);
            final t = await (s.db.select(
              s.db.salleTables,
            )..where((x) => x.id.equals(c.tableId))).getSingle();
            _notifier(
              "Demande d'encaissement",
              'Table ${t.label} · ${formaterMillimes(c.total)} DT',
              'appel_paiement',
              commandeId: id,
            );
            return {'ok': true};
        }
      }
    }

    if (seg.length == 3 &&
        seg[0] == 'lignes' &&
        m == 'PUT' &&
        seg[2] == 'quantite') {
      final aut = await _autorisation(corps);
      await s.commandes.changerQuantite(
        seg[1],
        (corps['quantite'] as num?)?.toInt(),
        acteur: acteur,
        autorisePar: aut,
      );
      return _commande((await _ligneBd(seg[1])).commandeId);
    }
    if (seg.length == 3 &&
        seg[0] == 'lignes' &&
        m == 'POST' &&
        seg[2] == 'annuler') {
      final aut = await _autorisation(corps);
      await s.commandes.annulerLigne(
        seg[1],
        corps['motif'] as String?,
        acteur: acteur,
        autorisePar: aut,
      );
      return _commande((await _ligneBd(seg[1])).commandeId);
    }

    if (seg.length == 3 &&
        seg[0] == 'commandes' &&
        seg[2] == 'annuler' &&
        m == 'POST') {
      final aut = await _autorisation(corps);
      await s.commandes.annulerCommande(
        seg[1],
        corps['motif'] as String?,
        acteur: acteur,
        autorisePar: aut,
      );
      _diffuserSalle();
      return _commande(seg[1]);
    }
    if (seg.length == 3 &&
        seg[0] == 'lignes' &&
        seg[2] == 'note' &&
        m == 'PUT') {
      await s.commandes.changerNote(
        seg[1],
        corps['note'] as String?,
        acteur: acteur,
      );
      _diffuserSalle();
      return _commande((await _ligneBd(seg[1])).commandeId);
    }

    throw const _Http(404, 'Route inconnue.');
  }

  Future<LigneCommandeLocale> _ligneBd(String id) async {
    final l = await (s.db.select(
      s.db.orderItems,
    )..where((x) => x.id.equals(id))).getSingleOrNull();
    if (l == null) throw const _Http(404, 'Ligne introuvable.');
    return l;
  }

  // ── Représentations JSON ──────────────────────────────────────────────────

  Map<String, Object?> _ligne(LigneCommandeLocale l) => {
    'id': l.id,
    'nom': l.nom,
    'quantite': l.quantite,
    'prixUnitaire': l.prixUnitaire,
    'note': l.note,
    'remise': l.remise,
    'offert': l.offert,
    'rejetee': l.rejetee,
    'quantiteEnvoyee': l.quantiteEnvoyee,
    'quantitePrete': l.quantitePrete,
    'produitId': l.produitId,
    'convive': l.convive,
  };

  Future<Map<String, Object?>> _commande(String id) async {
    final c = await s.commandes.lire(id);
    final t = await (s.db.select(
      s.db.salleTables,
    )..where((x) => x.id.equals(c.tableId))).getSingleOrNull();
    final r = s.catalogue.restaurant;
    final parcours = ParcoursCommande(
      sansConfirmationServeur: r?.sansConfirmationServeur ?? false,
      sansPreparation: r?.sansPreparation ?? false,
      sansPrete: r?.sansPrete ?? false,
    );
    final etape = parcours.prochaineEtapeManuelle(
      StatutCommande.depuisSql(c.statut),
    );
    return {
      'id': c.id,
      'numero': numeroAffiche(c),
      'tableId': c.tableId,
      'tableLabel': t?.label ?? '?',
      'statut': c.statut,
      'statutPaiement': c.statutPaiement,
      'canal': c.canal,
      'couverts': c.couverts,
      'total': c.total,
      'serveurId': c.serveurId,
      'creeLe': c.creeLe.toIso8601String(),
      'soumisLe': c.soumisLe?.toIso8601String(),
      'confirmeLe': c.confirmeLe?.toIso8601String(),
      'lignes': [for (final l in await s.commandes.lignes(id)) _ligne(l)],
      'prochaineEtape': etape == null
          ? null
          : {'vers': etape.vers.valeurSql, 'libelle': etape.libelle},
    };
  }

  Map<String, Object?> _carte() {
    final maintenant = s.horloge();
    return {
      'categories': [
        for (final c in s.catalogue.categories)
          {'id': c.id, 'nom': c.nom, 'couleur': c.couleur},
      ],
      'produits': [
        for (final p in s.catalogue.produitsDe(null))
          {
            'id': p.id,
            'nom': p.nom,
            'prix': s.catalogue.prixPour(p, maintenant),
            'categorieId': p.categorieId,
            'variantes': variantesDe(p),
            'supplements': [
              for (final x in supplementsDe(p)) {'nom': x.nom, 'prix': x.prix},
            ],
          },
      ],
    };
  }

  Future<Map<String, Object?>> _salle() async {
    final tables =
        await (s.db.select(s.db.salleTables)
              ..where((t) => t.actif.equals(true))
              ..orderBy([(t) => OrderingTerm.asc(t.ordre)]))
            .get();
    final ouvertes = await (s.db.select(
      s.db.orders,
    )..where((o) => o.statut.isNotIn(['paid', 'cancelled']))).get();
    final parTable = <String, Commande>{};
    for (final c in ouvertes) {
      parTable[c.tableId] = c;
    }
    return {
      'tables': [
        for (final t in tables)
          {
            'id': t.id,
            'label': t.label,
            'places': t.places,
            'commandeId': parTable[t.id]?.id,
            'numero': parTable[t.id] == null
                ? null
                : numeroAffiche(parTable[t.id]!),
            'total': parTable[t.id]?.total,
            'statut': parTable[t.id]?.statut,
          },
      ],
    };
  }
}

class _Session {
  _Session(this.acteur, this.appareilId, this.expire);
  final Acteur acteur;
  final String appareilId;
  final DateTime expire;
}

class _Http implements Exception {
  const _Http(this.statut, this.message, {this.droit = false});
  final int statut;
  final String message;
  final bool droit;
}
