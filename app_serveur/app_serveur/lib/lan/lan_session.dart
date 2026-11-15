import 'package:guesto_lan/guesto_lan.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// L'appairage de ce téléphone avec la caisse, et la personne connectée.
/// Mémorisés pour ne pas re-saisir le code à chaque fois ; seule la connexion
/// par PIN se refait à chaque service.
class LanSession {
  LanSession._();
  static final instance = LanSession._();

  static const _cleHote = 'lan_hote';
  static const _clePort = 'lan_port';
  static const _cleJeton = 'lan_jeton';
  static const _cleNom = 'lan_restaurant';

  ClientLan? client;
  LanActeur? acteur;
  String restaurant = '';

  bool get appaire => client?.jeton != null;
  bool get connecte => appaire && acteur != null && client?.session != null;

  /// Recharge l'appairage mémorisé.
  Future<void> charger() async {
    final p = await SharedPreferences.getInstance();
    final hote = p.getString(_cleHote);
    final jeton = p.getString(_cleJeton);
    if (hote == null || jeton == null) return;
    client?.fermer();
    client = ClientLan(hote: hote, port: p.getInt(_clePort) ?? 8787, jeton: jeton);
    restaurant = p.getString(_cleNom) ?? '';
  }

  /// Appaire ce téléphone avec la caisse [hote]:[port] grâce au [code] affiché sur
  /// la caisse. Le jeton obtenu est mémorisé.
  Future<void> appairer({required String hote, required int port, required String code, required String nom}) async {
    final c = ClientLan(hote: hote, port: port);
    final nomResto = await c.sante();
    await c.appairer(code: code, nom: nom, genre: 'serveur');
    final p = await SharedPreferences.getInstance();
    await p.setString(_cleHote, hote);
    await p.setInt(_clePort, port);
    await p.setString(_cleJeton, c.jeton!);
    await p.setString(_cleNom, nomResto);
    client?.fermer();
    client = c;
    restaurant = nomResto;
    acteur = null;
  }

  Future<void> connexionPin(String pin) async {
    acteur = await client!.connexionPin(pin);
  }

  Future<void> deconnecter() async {
    try {
      await client?.deconnexion();
    } catch (_) {}
    acteur = null;
  }

  /// Oublie la caisse (téléphone prêté, caisse changée).
  Future<void> oublier() async {
    await deconnecter();
    final p = await SharedPreferences.getInstance();
    await p.remove(_cleHote);
    await p.remove(_clePort);
    await p.remove(_cleJeton);
    await p.remove(_cleNom);
    client?.fermer();
    client = null;
    restaurant = '';
  }
}

/// Millimes → « 12.500 DT » (jamais de décimaux flottants).
String dtLan(int millimes) {
  final signe = millimes < 0 ? '-' : '';
  final v = millimes.abs();
  return '$signe${v ~/ 1000}.${(v % 1000).toString().padLeft(3, '0')} DT';
}
