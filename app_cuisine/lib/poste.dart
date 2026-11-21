import 'package:flutter/foundation.dart';
import 'package:guesto_lan/guesto_lan.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Accès aux données de l'écran de poste.
///
/// ── L'authentification, c'est le CODE D'APPAIRAGE ──────────────────────────
/// Pas de compte, pas de mot de passe, pas d'écran de connexion. Le code à six
/// caractères de la station est le seul identifiant — exactement comme le
/// `qr_token` d'une table n'a pas de compte derrière lui.
///
/// C'est délibéré : un cuisinier ne doit pas gérer un mot de passe, et le
/// téléphone du passe ne quitte jamais la cuisine. Toute la sécurité tient
/// dans `station_orders(code)`, une fonction `security definer` qui ne renvoie
/// que les commandes en production de CETTE station.
///
/// ── L'UNITÉ DE TRAVAIL EST L'ASSIETTE ──────────────────────────────────────
/// Une commande de six plats ne se termine pas d'un coup : on sort l'entrée,
/// puis le plat, puis le dessert. On raye donc plat par plat, comme sur un
/// ticket papier.
///
/// Et une ligne « 3 × Margherita » n'est pas UN travail, ce sont TROIS
/// assiettes : `station_orders` les renvoie déjà découpées, une ligne par
/// assiette, numérotées de 1 à n. Le découpage est fait en SQL et non ici —
/// deux écrans branchés sur le même poste voient ainsi rigoureusement la même
/// chose, et l'application ne calcule rien.
///
/// ── DEUX SOURCES, UN SEUL ÉCRAN ────────────────────────────────────────────
/// Le poste lit SOIT Supabase (code d'appairage du back-office), SOIT la caisse
/// en réseau local (sans Internet). L'écran des commandes ne sait pas laquelle :
/// mêmes cartes, mêmes boutons, même historique. Le mode hors ligne n'a donc
/// pas une fonction de moins.
class Poste {
  Poste._();
  static final instance = Poste._();

  static const _cle = 'code_appairage';
  static const _cleHote = 'cuisine_lan_hote';
  static const _clePort = 'cuisine_lan_port';
  static const _cleJeton = 'cuisine_lan_jeton';
  static const _clePoste = 'cuisine_lan_poste';
  static const _cleNomPoste = 'cuisine_lan_poste_nom';

  SupabaseClient get _db => Supabase.instance.client;

  String _code = '';
  String get code => _code;

  /// Réseau local : client de la caisse et poste (cuisine, bar…) choisi.
  ClientLan? _lan;
  String? _posteLan;
  String _nomPosteLan = '';

  /// Vrai quand l'écran travaille avec la caisse locale, sans Internet.
  bool get enLocal => _lan != null && _posteLan != null;

  /// Nom affiché : le code en ligne, le nom du poste en local.
  String get libelle => enLocal ? _nomPosteLan : _code;

  bool get appaire => enLocal || _code.isNotEmpty;

  Future<void> charger() async {
    final prefs = await SharedPreferences.getInstance();
    _code = prefs.getString(_cle) ?? '';
    final hote = prefs.getString(_cleHote);
    final jeton = prefs.getString(_cleJeton);
    if (hote != null && jeton != null) {
      _lan = ClientLan(
        hote: hote,
        port: prefs.getInt(_clePort) ?? 8787,
        jeton: jeton,
      );
      _posteLan = prefs.getString(_clePoste);
      _nomPosteLan = prefs.getString(_cleNomPoste) ?? '';
    }
  }

  // ── Réseau local ───────────────────────────────────────────────────────────

  /// Appaire l'écran à la caisse (code affiché dans Appareils → Appairer). Le
  /// poste se choisit ensuite avec [choisirPosteLocal].
  Future<List<LanPoste>> appairerLocal({
    required String hote,
    required int port,
    required String code,
    required String nom,
  }) async {
    final c = ClientLan(hote: hote, port: port);
    await c.appairer(code: code.trim(), nom: nom, genre: 'cuisine');
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_cleHote, hote);
    await prefs.setInt(_clePort, port);
    await prefs.setString(_cleJeton, c.jeton!);
    _lan = c;
    _posteLan = null;
    return c.postes();
  }

  Future<void> choisirPosteLocal(LanPoste p) async {
    _posteLan = p.id;
    _nomPosteLan = p.nom;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_clePoste, p.id);
    await prefs.setString(_cleNomPoste, p.nom);
  }

  Future<void> enregistrer(String code) async {
    _code = code.trim().toUpperCase();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_cle, _code);
  }

  /// Oublie l'appairage — en ligne ET en local : l'écran redemande un code.
  Future<void> oublier() async {
    _code = '';
    _lan = null;
    _posteLan = null;
    _nomPosteLan = '';
    final prefs = await SharedPreferences.getInstance();
    for (final k in [
      _cle,
      _cleHote,
      _clePort,
      _cleJeton,
      _clePoste,
      _cleNomPoste,
    ]) {
      await prefs.remove(k);
    }
  }

  /// Vérifie qu'un code correspond à un poste actif.
  ///
  /// La fonction ne renvoie rien pour un code inconnu — mais elle ne renvoie
  /// rien non plus quand le poste n'a aucune commande en cours, ce qui est le
  /// cas normal à l'installation. On ne peut donc PAS distinguer les deux par
  /// le nombre de lignes : une erreur PostgREST signale un vrai problème, une
  /// réponse vide signale seulement « rien à préparer ».
  Future<bool> verifier(String code) async {
    try {
      await _db.rpc(
        'station_orders',
        params: {
          'p_code': code.trim().toUpperCase(),
          'p_inclure_faites': false,
        },
      );
      return true;
    } catch (e) {
      debugPrint('Vérification du code impossible : $e');
      return false;
    }
  }

  /// Les ASSIETTES à préparer, dans l'ordre d'arrivée.
  ///
  /// La fonction SQL renvoie déjà une ligne par assiette : on ne regroupe ni
  /// par commande, ni par article. Chaque assiette vit sa vie et porte son
  /// propre bouton.
  Future<List<LignePoste>> lignes({bool faites = false}) async {
    if (!appaire) return const [];
    if (enLocal) return _lignesLocales(faites);

    final brut =
        await _db.rpc(
              'station_orders',
              params: {'p_code': _code, 'p_inclure_faites': faites},
            )
            as List;

    return brut.map((l) {
      final m = l as Map<String, dynamic>;
      return LignePoste(
        itemId: m['item_id'] as String,
        orderId: m['order_id'] as String,
        numero: (m['order_number'] ?? 0) as int,
        table: (m['table_label'] ?? '—') as String,
        confirmeeA: DateTime.tryParse(
          (m['confirmed_at'] ?? '') as String? ?? '',
        ),
        nom: (m['product_name'] ?? '') as String,
        unite: (m['unite'] ?? 1) as int,
        unitesTotal: (m['unites_total'] ?? 1) as int,
        note: (m['note'] ?? '') as String,
        consigne: (m['client_note'] ?? '') as String,
        convive: (m['diner_name'] ?? 'client_anonyme') as String,
        image: (m['image_url'] ?? '') as String,
        fait: (m['fait'] ?? false) as bool,
        canal: (m['canal'] ?? 'sur_place') as String,
        heureVoulue: DateTime.tryParse(
          (m['heure_voulue'] ?? '') as String? ?? '',
        ),
      );
    }).toList();
  }

  /// « Fait » sur UNE ASSIETTE. Elle disparaît de ce poste, et de lui seul.
  ///
  /// Les autres assiettes restent : la deuxième Margherita n'est pas prête
  /// parce que la première l'est, le dessert non plus parce que l'entrée
  /// l'est. Et si le bar a des lignes sur cette commande, elles ne bougent
  /// pas non plus.
  Future<bool> marquerFait(String itemId, int unite) async {
    if (!appaire) return false;
    if (enLocal) {
      try {
        await _lan!.marquerPret(itemId);
        return true;
      } catch (e) {
        debugPrint('Marquage « fait » impossible (caisse) : $e');
        return false;
      }
    }
    try {
      final r = await _db.rpc(
        'station_article_fait',
        params: {'p_code': _code, 'p_item': itemId, 'p_unite': unite},
      );
      return r == true;
    } catch (e) {
      debugPrint('Marquage « fait » impossible : $e');
      return false;
    }
  }

  /// Défaire un « fait » — une assiette rayée par erreur, ou renvoyée.
  ///
  /// Elle repart dans « À préparer », et seul CE poste est touché : le
  /// marquage du bar sur la même commande ne bouge pas.
  ///
  /// ⚠️ Si la commande était déjà passée « Prête », elle le RESTE. Le cycle de
  /// commande interdit tout retour en arrière (`served` ne redevient pas
  /// `preparing`), et c'est voulu : une commande annoncée au client puis
  /// dé-annoncée en silence serait pire que l'erreur qu'on corrige. D'où
  /// l'avertissement affiché à l'écran — le serveur doit être prévenu de vive
  /// voix.
  Future<bool> annulerFait(String itemId, int unite) async {
    if (!appaire) return false;
    if (enLocal) {
      try {
        await _lan!.annulerPret(itemId);
        return true;
      } catch (e) {
        debugPrint('Annulation impossible (caisse) : $e');
        return false;
      }
    }
    try {
      final r = await _db.rpc(
        'station_article_annuler',
        params: {'p_code': _code, 'p_item': itemId, 'p_unite': unite},
      );
      return r == true;
    } catch (e) {
      debugPrint('Annulation impossible : $e');
      return false;
    }
  }

  /// Les bons de la caisse, découpés en ASSIETTES comme le fait `station_orders`
  /// en ligne : une carte par assiette, numérotée 1..n. À préparer : les
  /// assiettes envoyées et pas encore prêtes. Historique : celles déjà prêtes.
  Future<List<LignePoste>> _lignesLocales(bool faites) async {
    final bons = await _lan!.bons(_posteLan!, faites: faites);
    return [
      for (final b in bons)
        for (final l in b.lignes)
          for (
            var u = faites ? 1 : l.quantitePrete + 1;
            u <= (faites ? l.quantitePrete : l.quantiteEnvoyee);
            u++
          )
            LignePoste(
              itemId: l.id,
              orderId: b.commandeId,
              numero:
                  int.tryParse(b.numero.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0,
              table: b.tableLabel,
              confirmeeA: b.envoyeLe?.toLocal(),
              nom: l.nom,
              unite: u,
              unitesTotal: l.quantite,
              note: l.note ?? '',
              consigne: '',
              convive: l.convive ?? 'client_anonyme',
              image: '',
              fait: faites,
              canal: b.canal,
            ),
    ];
  }
}

/// Une ASSIETTE vue du poste : un plat, ses consignes, son rang dans la ligne.
///
/// Elle porte aussi le contexte de sa commande (table, numéro, heure). Ce
/// contexte est répété sur CHAQUE carte plutôt que sorti dans un en-tête de
/// groupe : c'est ce qui permet de traiter les assiettes dans n'importe quel
/// ordre, et de filtrer sans casser l'affichage.
class LignePoste {
  final String itemId;
  final String orderId;
  final int numero;
  final String table;
  final DateTime? confirmeeA;

  final String nom;

  /// Rang de cette assiette dans sa ligne (1..unitesTotal).
  final int unite;

  /// Combien d'assiettes compte la ligne. Affiché « 2 / 3 » quand il y en a
  /// plusieurs : sans ce rang, trois cartes identiques ne se distinguent pas
  /// et on ne sait plus laquelle on vient de rayer.
  final int unitesTotal;

  /// Type et suppléments (« Fraise, + 2 × Nutella ») — ce qu'il faut préparer.
  final String note;

  /// Consigne du convive (« sans oignons », une allergie).
  final String consigne;

  final String convive;

  /// Photo du plat, figée à la commande. C'est elle qui remplace vraiment le
  /// ticket papier : on reconnaît une assiette avant d'avoir lu son nom.
  final String image;

  /// Déjà rayée par ce poste — vrai seulement en mode historique.
  final bool fait;

  /// `sur_place` · `a_emporter` · `livraison`.
  ///
  /// C'est l'information qui décide du GESTE : dresser une assiette ou remplir
  /// une barquette. Un plat à emporter dressé comme un plat de salle arrive
  /// froid et renversé.
  final String canal;

  /// Quand le convive veut récupérer. Null = dès que prêt.
  final DateTime? heureVoulue;

  const LignePoste({
    required this.itemId,
    required this.orderId,
    required this.numero,
    required this.table,
    required this.confirmeeA,
    required this.nom,
    required this.unite,
    required this.unitesTotal,
    required this.note,
    required this.consigne,
    required this.convive,
    required this.image,
    required this.fait,
    this.canal = 'sur_place',
    this.heureVoulue,
  });

  /// Libellé court du canal, ou vide pour une commande de salle — le cas
  /// normal n'a pas besoin d'être annoncé.
  String get canalLibelle => switch (canal) {
    'a_emporter' => 'À EMPORTER',
    'livraison' => 'LIVRAISON',
    _ => '',
  };

  /// Identifiant STABLE de l'assiette. `itemId` ne suffit plus : trois
  /// assiettes d'une même ligne le partagent, et s'en servir comme clé ferait
  /// disparaître les trois cartes au premier appui.
  String get cle => '$itemId#$unite';

  /// Minutes écoulées depuis la confirmation — le seul chiffre qui compte au
  /// passe : il dit quelle assiette est en retard.
  ///
  /// BORNÉ À ZÉRO. L'horodatage vient du serveur, l'heure courante de la
  /// tablette : si l'horloge de l'appareil retarde, la soustraction devient
  /// négative et le passe lit « -27 min », ce qui ne veut rien dire. Zéro est
  /// faux aussi, mais il se lit comme « à l'instant » — et il ne masque pas le
  /// vrai symptôme, puisque le compteur repart normalement ensuite.
  ///
  /// La cause, elle, est à corriger sur l'appareil : réglez la date et l'heure
  /// automatiques sur la tablette de cuisine.
  int get minutes {
    final t = confirmeeA;
    if (t == null) return 0;
    final m = DateTime.now().difference(t).inMinutes;
    return m < 0 ? 0 : m;
  }
}
