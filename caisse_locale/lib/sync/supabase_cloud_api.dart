import 'dart:async';
import 'dart:io';

import 'package:supabase/supabase.dart';

import 'cloud_api.dart';

/// Implémentation réelle de [CloudApi] : les trois fonctions SQL de
/// `supabase/caisse-hors-ligne.sql`, appelées avec la session du responsable.
///
/// ⚠️ NON TESTÉE contre un vrai Supabase : le patch SQL n'a pas pu être exécuté
/// lors de l'écriture. Le moteur, lui, est testé avec un cloud fictif.
class SupabaseCloudApi implements CloudApi {
  SupabaseCloudApi(this.client);

  final SupabaseClient client;

  Future<T> _appel<T>(Future<T> Function() f) async {
    try {
      return await f().timeout(const Duration(seconds: 20));
    } on SocketException catch (e) {
      throw ErreurReseau(e.message);
    } on TimeoutException {
      throw const ErreurReseau('Délai dépassé');
    } on HttpException catch (e) {
      throw ErreurReseau(e.message);
    } on PostgrestException catch (e) {
      // Le serveur a répondu : ce n'est pas une panne réseau.
      throw ErreurCloud(e.message);
    } on AuthException catch (e) {
      throw ErreurCloud('Session expirée : ${e.message}');
    }
  }

  @override
  Future<List<ResultatEnvoi>> pousser({
    required String appareil,
    required String restaurantId,
    required List<ElementEnvoi> elements,
  }) async {
    final r = await _appel(
      () => client.rpc(
        'caisse_push',
        params: {
          'p_device': appareil,
          'p_restaurant': restaurantId,
          'p_items': [for (final e in elements) e.toJson()],
        },
      ),
    );
    return [
      for (final x in (r as List<dynamic>).cast<Map<String, dynamic>>())
        ResultatEnvoi(
          id: x['id'] as String,
          type: x['type'] as String,
          ok: x['ok'] == true,
          message: x['message'] as String?,
        ),
    ];
  }

  @override
  Future<Map<String, Object?>> tirerConfig(String restaurantId) async {
    final r = await _appel(
      () => client.rpc(
        'caisse_pull_config',
        params: {'p_restaurant': restaurantId},
      ),
    );
    return Map<String, Object?>.from(r as Map);
  }

  @override
  Future<LotCommandes> tirerCommandes(
    String restaurantId, {
    String? depuis,
    int limite = 200,
  }) async {
    final r = await _appel(
      () => client.rpc(
        'caisse_pull_commandes',
        params: {
          'p_restaurant': restaurantId,
          'p_depuis': depuis,
          'p_limite': limite,
        },
      ),
    );
    final m = Map<String, Object?>.from(r as Map);
    return LotCommandes(
      commandes: [
        for (final c in (m['commandes']! as List<dynamic>))
          Map<String, Object?>.from(c as Map),
      ],
      curseur: m['curseur'] as String?,
    );
  }
}
