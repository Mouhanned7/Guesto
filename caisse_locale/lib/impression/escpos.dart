import 'dart:typed_data';

import 'document.dart';

/// Encodeur ESC/POS : transforme un [DocumentImp] en octets pour une imprimante
/// à tickets. Page de code CP858 (français + €) ; un caractère inconnu devient
/// `?` plutôt que de corrompre la ligne.
class EscPos {
  EscPos._();

  static const _esc = 0x1B;
  static const _gs = 0x1D;

  /// `ESC p m t1 t2` : broche 2, 25 ms d'impulsion, 250 ms de repos. Un
  /// tiroir n'est qu'un électro-aimant : aucun retour d'état possible.
  static const impulsionTiroir = [0x1B, 0x70, 0x00, 0x19, 0xFA];

  static Uint8List encoder(DocumentImp doc, {int largeur = 42}) {
    final o = BytesBuilder();
    o.add([_esc, 0x40]); // initialiser
    o.add([_esc, 0x74, 19]); // page de code CP858
    var avaitContenu = false;

    for (final op in doc.ops) {
      switch (op) {
        case OpTexte():
          final l = op.grand ? largeur ~/ 2 : largeur;
          _style(o, gras: op.gras, grand: op.grand);
          o.add([_esc, 0x61, op.alignement.index]);
          for (final ligne in decouper(op.texte, l)) {
            o.add(encoderTexte(ligne));
            o.addByte(0x0A);
          }
          o.add([_esc, 0x61, 0]);
          _style(o, gras: false, grand: false);
          avaitContenu = true;
        case OpColonnes():
          _style(o, gras: op.gras, grand: op.grand);
          o.add(
            encoderTexte(
              mettreEnColonnes(
                op.gauche,
                op.droite,
                op.grand ? largeur ~/ 2 : largeur,
              ),
            ),
          );
          o.addByte(0x0A);
          _style(o, gras: false, grand: false);
          avaitContenu = true;
        case OpSeparateur():
          o.add(encoderTexte('-' * largeur));
          o.addByte(0x0A);
          avaitContenu = true;
        case OpSaut():
          for (var i = 0; i < op.lignes; i++) {
            o.addByte(0x0A);
          }
        case OpTiroir():
          o.add(impulsionTiroir);
      }
    }
    if (avaitContenu) {
      o.add([0x0A, 0x0A, 0x0A, 0x0A]); // avancer le papier avant la coupe
      o.add([_gs, 0x56, 0x42, 0x00]); // coupe partielle
    }
    return o.toBytes();
  }

  static void _style(
    BytesBuilder o, {
    required bool gras,
    required bool grand,
  }) {
    o.add([_esc, 0x45, gras ? 1 : 0]);
    o.add([_gs, 0x21, grand ? 0x11 : 0x00]);
  }

  static const _cp858 = <String, int>{
    'Ç': 0x80,
    'ü': 0x81,
    'é': 0x82,
    'â': 0x83,
    'ä': 0x84,
    'à': 0x85,
    'ç': 0x87,
    'ê': 0x88,
    'ë': 0x89,
    'è': 0x8A,
    'ï': 0x8B,
    'î': 0x8C,
    'É': 0x90,
    'ô': 0x93,
    'ö': 0x94,
    'û': 0x96,
    'ù': 0x97,
    'À': 0xB7,
    'Ê': 0xD2,
    'È': 0xD4,
    'Ù': 0xEB,
    '«': 0xAE,
    '»': 0xAF,
    '°': 0xF8,
    '€': 0xD5,
  };

  static const _remplacements = <String, String>{
    '’': "'",
    '‘': "'",
    '—': '-',
    '–': '-',
    '×': 'x',
    '·': '.',
    '…': '...',
    ' ': ' ',
    ' ': ' ',
    'œ': 'oe',
    'Œ': 'OE',
  };

  /// Texte → octets CP858. Public pour les tests.
  static Uint8List encoderTexte(String texte) {
    final sortie = <int>[];
    for (final c in texte.runes.map(String.fromCharCode)) {
      final r = _remplacements[c] ?? c;
      for (final u in r.runes.map(String.fromCharCode)) {
        final code = u.codeUnitAt(0);
        if (code >= 0x20 && code < 0x7F) {
          sortie.add(code);
        } else if (_cp858[u] != null) {
          sortie.add(_cp858[u]!);
        } else {
          sortie.add(0x3F); // ?
        }
      }
    }
    return Uint8List.fromList(sortie);
  }
}
