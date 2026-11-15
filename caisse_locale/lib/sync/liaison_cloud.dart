import 'package:supabase/supabase.dart';

import '../data/reglages_depot.dart';
import 'cloud_api.dart';
import 'supabase_cloud_api.dart';

/// Le cloud vu par le moteur : tant qu'on n'est pas connecté, tout appel
/// échoue comme une panne réseau (la caisse continue de fonctionner).
class CloudProxy implements CloudApi {
  CloudApi? delegue;

  CloudApi get _api =>
      delegue ?? (throw const ErreurReseau('Caisse non connectée au cloud'));

  @override
  Future<List<ResultatEnvoi>> pousser({
    required String appareil,
    required String restaurantId,
    required List<ElementEnvoi> elements,
  }) => _api.pousser(
    appareil: appareil,
    restaurantId: restaurantId,
    elements: elements,
  );

  @override
  Future<Map<String, Object?>> tirerConfig(String restaurantId) =>
      _api.tirerConfig(restaurantId);

  @override
  Future<LotCommandes> tirerCommandes(
    String restaurantId, {
    String? depuis,
    int limite = 200,
  }) => _api.tirerCommandes(restaurantId, depuis: depuis, limite: limite);
}

class RestaurantCloud {
  const RestaurantCloud(this.id, this.nom);
  final String id;
  final String nom;
}

/// Connexion du responsable à Supabase. Le mot de passe n'est JAMAIS gardé ;
/// seul le jeton de renouvellement l'est (réglage local), pour que la caisse
/// se reconnecte seule au démarrage.
///
/// ⚠️ Le jeton est stocké en clair dans la base locale. À confier au
/// trousseau du système avant mise en service.
class LiaisonCloud {
  LiaisonCloud(this.proxy, this.reglages);

  final CloudProxy proxy;
  final ReglagesDepot reglages;
  SupabaseClient? _client;

  static const _cleJeton = 'cloud_jeton';
  static const _cleUrl = 'cloud_url';
  static const _cleCle = 'cloud_cle_publique';

  bool get connecte => proxy.delegue != null;

  Future<List<RestaurantCloud>> connecter({
    required String url,
    required String clePublique,
    required String email,
    required String motDePasse,
  }) async {
    final client = SupabaseClient(url, clePublique);
    try {
      final r = await client.auth.signInWithPassword(
        email: email,
        password: motDePasse,
      );
      final session = r.session;
      if (session == null) throw const ErreurCloud('Connexion refusée.');
      await reglages.ecrireSansEnvoi(_cleUrl, url);
      await reglages.ecrireSansEnvoi(_cleCle, clePublique);
      if (session.refreshToken != null) {
        await reglages.ecrireSansEnvoi(_cleJeton, session.refreshToken!);
      }
    } on AuthException catch (e) {
      throw ErreurCloud(e.message);
    }
    _client = client;
    proxy.delegue = SupabaseCloudApi(client);
    return restaurants();
  }

  /// Les restaurants dont la personne connectée est responsable.
  Future<List<RestaurantCloud>> restaurants() async {
    final c = _client;
    if (c == null) return const [];
    final uid = c.auth.currentUser?.id;
    if (uid == null) return const [];
    final rows = await c
        .from('restaurants')
        .select('id, name')
        .eq('owner_id', uid);
    return [
      for (final r in rows)
        RestaurantCloud(r['id'] as String, r['name'] as String),
    ];
  }

  /// Au démarrage : se reconnecte avec le jeton gardé. Silencieux en cas d'échec
  /// (hors ligne, jeton expiré) : la caisse reste utilisable.
  Future<bool> restaurerSession() async {
    final url = await reglages.lire(_cleUrl);
    final cle = await reglages.lire(_cleCle);
    final jeton = await reglages.lire(_cleJeton);
    if (url == null || cle == null || jeton == null) return false;
    try {
      final client = SupabaseClient(url, cle);
      final r = await client.auth.setSession(jeton);
      final nouveau = r.session?.refreshToken;
      if (nouveau != null) await reglages.ecrireSansEnvoi(_cleJeton, nouveau);
      _client = client;
      proxy.delegue = SupabaseCloudApi(client);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> deconnecter() async {
    proxy.delegue = null;
    await _client?.auth.signOut();
    _client = null;
  }
}
