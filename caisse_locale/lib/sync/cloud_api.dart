/// Un élément à envoyer au cloud (un lot est une liste de ces éléments).
///
/// `type` ∈ `session`, `commande`, `mouvement`, `operation` ; `data` est le
/// JSON attendu par `caisse_push` (voir `supabase/caisse-hors-ligne.sql`).
class ElementEnvoi {
  const ElementEnvoi({
    required this.type,
    required this.id,
    required this.data,
  });
  final String type;
  final String id;
  final Map<String, Object?> data;

  Map<String, Object?> toJson() => {'type': type, 'id': id, 'data': data};
}

/// Réponse du cloud pour UN élément : chacun réussit ou échoue seul.
class ResultatEnvoi {
  const ResultatEnvoi({
    required this.id,
    required this.type,
    required this.ok,
    this.message,
  });
  final String id;
  final String type;
  final bool ok;
  final String? message;
}

/// Un tirage de commandes nées dans le cloud (convives sur leur téléphone).
class LotCommandes {
  const LotCommandes({required this.commandes, required this.curseur});
  final List<Map<String, Object?>> commandes;

  /// Plus grand `updated_at` du lot, à renvoyer au prochain tirage.
  final String? curseur;
}

/// Pas de réseau, ou serveur injoignable : on garde tout et on réessaie.
class ErreurReseau implements Exception {
  const ErreurReseau(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Le cloud a répondu, mais REFUSE l'appel entier (non autorisé, mauvaise
/// version du patch SQL…). Ce n'est pas une panne réseau : réessayer tel quel
/// ne servira à rien, il faut que quelqu'un lise le message.
class ErreurCloud implements Exception {
  const ErreurCloud(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Ce que le moteur de synchronisation sait demander au cloud. Une seule
/// implémentation réelle (Supabase) et un cloud fictif pour les tests.
abstract class CloudApi {
  Future<List<ResultatEnvoi>> pousser({
    required String appareil,
    required String restaurantId,
    required List<ElementEnvoi> elements,
  });

  /// Instantané complet de la configuration (carte, tables, personnel…).
  Future<Map<String, Object?>> tirerConfig(String restaurantId);

  Future<LotCommandes> tirerCommandes(
    String restaurantId, {
    String? depuis,
    int limite = 200,
  });
}
