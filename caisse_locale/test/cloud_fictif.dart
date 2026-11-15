import 'package:guesto_caisse/sync/cloud_api.dart';

/// Un cloud en mémoire qui respecte le CONTRAT de `caisse_push` / `pull_*`
/// (voir `supabase/caisse-hors-ligne.sql`) : idempotence par identifiant,
/// statut qui n'avance que, un élément qui échoue seul. Il teste le moteur, pas
/// le SQL : le SQL n'a pas pu être exécuté ici.
class CloudFictif implements CloudApi {
  static const _rang = {
    'selection': 0,
    'pending_confirmation': 1,
    'confirmed': 2,
    'preparing': 3,
    'served': 4,
    'paid': 5,
  };

  final Map<String, Map<String, Object?>> commandes = {};
  final Map<String, Map<String, Object?>> sessions = {};
  final Map<String, Map<String, Object?>> mouvements = {};
  final Map<String, Map<String, Object?>> operations = {};
  final Map<String, Map<String, Object?>> remboursements = {};
  final Map<String, Map<String, Object?>> produits = {};

  /// Copie du stock : table → id → ligne.
  final Map<String, Map<String, Map<String, Object?>>> stock = {};

  /// Ordre d'arrivée : `session:<id>`, `commande:<id>`…
  final List<String> arrivee = [];
  int appelsPush = 0;
  int appelsConfig = 0;
  final List<int> tailleLots = [];

  bool enPanne = false;

  /// Applique le lot PUIS perd la réponse : le client ne sait pas que ça a marché.
  bool perdreReponse = false;
  final Set<String> refuser = {};

  Map<String, Object?> config = {};
  List<Map<String, Object?>> commandesCloud = [];

  @override
  Future<List<ResultatEnvoi>> pousser({
    required String appareil,
    required String restaurantId,
    required List<ElementEnvoi> elements,
  }) async {
    appelsPush++;
    if (enPanne) throw const ErreurReseau('Réseau indisponible');
    tailleLots.add(elements.length);
    final res = <ResultatEnvoi>[];
    for (final e in elements) {
      if (refuser.contains(e.id)) {
        res.add(
          ResultatEnvoi(
            id: e.id,
            type: e.type,
            ok: false,
            message: 'refusé (test)',
          ),
        );
        continue;
      }
      arrivee.add('${e.type}:${e.id}');
      switch (e.type) {
        case 'session':
          final deja = sessions[e.id];
          if (deja == null || deja['fermee_le'] == null) {
            sessions[e.id] = e.data;
          }
        case 'commande':
          _appliquerCommande(e.id, e.data);
        case 'mouvement':
          mouvements.putIfAbsent(e.id, () => e.data);
        case 'operation':
          operations.putIfAbsent(e.id, () => e.data);
        case 'remboursement':
          remboursements.putIfAbsent(e.id, () => e.data);
        case 'produit':
          produits[e.id] = e.data;
        case 'stock':
          final table = e.data['table']! as String;
          final lignes = stock.putIfAbsent(table, () => {});
          if (e.data['supprime'] == true) {
            lignes.remove(e.id);
          } else {
            lignes[e.id] = e.data['row']! as Map<String, Object?>;
          }
      }
      res.add(ResultatEnvoi(id: e.id, type: e.type, ok: true));
    }
    if (perdreReponse) {
      perdreReponse = false;
      throw const ErreurReseau('Connexion coupée avant la réponse');
    }
    return res;
  }

  void _appliquerCommande(String id, Map<String, Object?> data) {
    final o = Map<String, Object?>.from(data['order']! as Map<String, Object?>);
    final existante = commandes[id];
    final items = <String, Object?>{
      ...?(existante?['items'] as Map<String, Object?>?),
    };
    for (final l
        in (data['items']! as List<Object?>).cast<Map<String, Object?>>()) {
      items[l['id']! as String] = l;
    }
    final paiements = <String, Object?>{
      ...?(existante?['payments'] as Map<String, Object?>?),
    };
    for (final p
        in (data['payments']! as List<Object?>).cast<Map<String, Object?>>()) {
      paiements[p['id']! as String] = p;
    }
    // Le statut n'avance que.
    final avant =
        (existante?['order'] as Map<String, Object?>?)?['status'] as String?;
    if (avant != null) {
      final ra = _rang[avant] ?? -1;
      final rn = _rang[o['status']] ?? -1;
      if (avant == 'cancelled' || avant == 'paid' || rn < ra) {
        o['status'] = avant;
      }
    }
    commandes[id] = {'order': o, 'items': items, 'payments': paiements};
  }

  @override
  Future<Map<String, Object?>> tirerConfig(String restaurantId) async {
    appelsConfig++;
    if (enPanne) throw const ErreurReseau('Réseau indisponible');
    return config;
  }

  @override
  Future<LotCommandes> tirerCommandes(
    String restaurantId, {
    String? depuis,
    int limite = 200,
  }) async {
    if (enPanne) throw const ErreurReseau('Réseau indisponible');
    final triees =
        commandesCloud
            .where(
              (c) =>
                  depuis == null ||
                  ((c['order']! as Map)['maj']! as String).compareTo(depuis) >=
                      0,
            )
            .toList()
          ..sort(
            (a, b) => ((a['order']! as Map)['maj']! as String).compareTo(
              (b['order']! as Map)['maj']! as String,
            ),
          );
    final page = triees.take(limite).toList();
    return LotCommandes(
      commandes: page,
      curseur: page.isEmpty
          ? null
          : (page.last['order']! as Map)['maj']! as String,
    );
  }
}
