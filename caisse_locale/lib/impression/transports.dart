import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'transport_windows.dart';

/// Où partent les octets d'un travail d'impression.
abstract class Transport {
  Future<void> envoyer(Uint8List octets);
}

class ErreurImpression implements Exception {
  const ErreurImpression(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Imprimante réseau : socket brut sur le port 9100 (JetDirect / ESC/POS).
class TransportTcp implements Transport {
  TransportTcp(this.hote, [this.port = 9100]);
  final String hote;
  final int port;

  @override
  Future<void> envoyer(Uint8List octets) async {
    Socket? s;
    try {
      s = await Socket.connect(hote, port, timeout: const Duration(seconds: 3));
      s.add(octets);
      await s.flush();
      await s.close();
    } on SocketException catch (e) {
      throw ErreurImpression(
        'Imprimante injoignable ($hote:$port) : ${e.message}',
      );
    } on TimeoutException {
      throw ErreurImpression(
        'Imprimante injoignable ($hote:$port) : délai dépassé',
      );
    } finally {
      s?.destroy();
    }
  }
}

/// Garde les octets en mémoire : essais, démonstration, tests.
class TransportMemoire implements Transport {
  final List<Uint8List> envois = [];

  /// Simule une imprimante éteinte ou sans papier.
  bool enPanne = false;

  @override
  Future<void> envoyer(Uint8List octets) async {
    if (enPanne) {
      throw const ErreurImpression('Imprimante hors service (simulation)');
    }
    envois.add(octets);
  }
}

class TransportAucun implements Transport {
  const TransportAucun();
  @override
  Future<void> envoyer(Uint8List octets) =>
      Future.error(const ErreurImpression('Aucune imprimante configurée'));
}

typedef FabriqueTransport = Transport Function(String configuration);

/// Imprimantes mémoire PARTAGÉES par nom (configuration `memoire` ou
/// `memoire:cuisine`), utiles en démonstration.
final transportsMemoire = <String, TransportMemoire>{};

/// `tcp:192.168.1.50:9100` · `tcp:192.168.1.50` (port 9100) · `memoire` ·
/// `memoire:nom` · `win:NOM_DU_PARTAGE` (USB sous Windows) · vide.
Transport transportDepuis(String configuration) {
  final c = configuration.trim();
  if (c.isEmpty || c == 'aucune') return const TransportAucun();
  if (c == 'memoire' || c.startsWith('memoire:')) {
    return transportsMemoire.putIfAbsent(c, TransportMemoire.new);
  }
  if (c.startsWith('win:')) return TransportWindows(c.substring(4));
  if (c.startsWith('tcp:')) {
    final p = c.substring(4).split(':');
    return TransportTcp(p[0], p.length > 1 ? int.tryParse(p[1]) ?? 9100 : 9100);
  }
  return const TransportAucun();
}
