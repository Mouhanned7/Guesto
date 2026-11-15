import 'dart:io';
import 'dart:typed_data';

import 'transports.dart';

typedef LanceurProcessus = Future<ProcessResult> Function(
  String exe,
  List<String> args,
);

/// Imprimante USB (ou partagée) sous Windows, SANS pilote spécial : les octets
/// ESC/POS sont copiés tels quels sur le PARTAGE de l'imprimante
/// (`copy /b fichier \\localhost\NOM`). Même principe que la coque Electron
/// (`app_caisse/src/tiroir.js`) : pas de WinUSB, pas de Zadig, le pilote du
/// constructeur reste en place.
///
/// Configuration : `win:NOM_DU_PARTAGE` (machine locale) ou `win:\\\\HOTE\\NOM`.
///
/// ⚠️ NON TESTÉ sur Windows (aucune machine Windows disponible lors de
/// l'écriture) : seule la construction de la commande est testée.
class TransportWindows implements Transport {
  TransportWindows(this.partage, {LanceurProcessus? lanceur, Directory? temp})
    : _lanceur = lanceur ?? ((e, a) => Process.run(e, a, runInShell: false)),
      _temp = temp ?? Directory.systemTemp;

  final String partage;
  final LanceurProcessus _lanceur;
  final Directory _temp;

  /// Destination UNC : `\\localhost\NOM`, sauf si [partage] en est déjà une.
  String get destination =>
      partage.startsWith(r'\\') ? partage : '\\\\localhost\\$partage';

  @override
  Future<void> envoyer(Uint8List octets) async {
    final f = File(
      '${_temp.path}${Platform.pathSeparator}guesto-${DateTime.now().microsecondsSinceEpoch}.bin',
    );
    await f.writeAsBytes(octets, flush: true);
    try {
      final r = await _lanceur('cmd', [
        '/c',
        'copy',
        '/b',
        f.path,
        destination,
      ]);
      if (r.exitCode != 0) {
        throw ErreurImpression(
          'Impression Windows refusée (code ${r.exitCode}) : ${'${r.stderr}${r.stdout}'.trim()}',
        );
      }
    } on ProcessException catch (e) {
      throw ErreurImpression('Impression Windows impossible : ${e.message}');
    } finally {
      if (f.existsSync()) f.deleteSync();
    }
  }
}
