import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// Une caisse trouvée sur le réseau.
class CaisseTrouvee {
  const CaisseTrouvee(
      {required this.hote, required this.port, required this.restaurant});
  final String hote;
  final int port;
  final String restaurant;
}

/// Découverte par DIFFUSION UDP (port 8788) : le téléphone crie « GUESTO ? »,
/// la caisse répond avec son nom et son port. Pas de plugin natif, donc rien à
/// autoriser sur Android ; si le routeur isole les appareils, on saisit l'adresse
/// affichée par la caisse.
class Decouverte {
  Decouverte._();

  static const portDecouverte = 8788;
  static const question = 'GUESTO?';

  /// Cherche pendant [duree]. [diffusion] : adresses de diffusion à interroger
  /// (par défaut `255.255.255.255`).
  static Future<List<CaisseTrouvee>> chercher({
    Duration duree = const Duration(seconds: 2),
    List<String> diffusion = const ['255.255.255.255'],
    int port = portDecouverte,
  }) async {
    final socket = await RawDatagramSocket.bind(InternetAddress.anyIPv4, 0);
    socket.broadcastEnabled = true;
    final trouvees = <String, CaisseTrouvee>{};
    final sub = socket.listen((e) {
      if (e != RawSocketEvent.read) return;
      final d = socket.receive();
      if (d == null) return;
      try {
        final j = jsonDecode(utf8.decode(d.data)) as Map<String, Object?>;
        if (j['guesto'] != 1) return;
        trouvees[d.address.address] = CaisseTrouvee(
            hote: d.address.address,
            port: (j['port'] as num).toInt(),
            restaurant: '${j['restaurant']}');
      } catch (_) {
        // Paquet étranger : ignoré.
      }
    });
    for (final a in diffusion) {
      socket.send(utf8.encode(question), InternetAddress(a), port);
    }
    await Future<void>.delayed(duree);
    await sub.cancel();
    socket.close();
    return trouvees.values.toList();
  }
}
