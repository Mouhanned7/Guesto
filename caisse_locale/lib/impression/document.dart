enum Alignement { gauche, centre, droite }

sealed class OpImp {
  const OpImp();
}

class OpTexte extends OpImp {
  const OpTexte(
    this.texte, {
    this.alignement = Alignement.gauche,
    this.gras = false,
    this.grand = false,
  });
  final String texte;
  final Alignement alignement;
  final bool gras;

  /// Double largeur ET double hauteur (titres, total).
  final bool grand;
}

class OpColonnes extends OpImp {
  const OpColonnes(
    this.gauche,
    this.droite, {
    this.gras = false,
    this.grand = false,
  });
  final String gauche;
  final String droite;
  final bool gras;
  final bool grand;
}

class OpSeparateur extends OpImp {
  const OpSeparateur();
}

class OpSaut extends OpImp {
  const OpSaut(this.lignes);
  final int lignes;
}

/// Impulsion du tiroir-caisse (relayée par l'imprimante, port « DK »).
class OpTiroir extends OpImp {
  const OpTiroir();
}

/// Un document à imprimer, indépendant du matériel : on le décrit une fois,
/// on le rend en octets ESC/POS pour l'imprimante ([EscPos]) ou en texte pour
/// l'aperçu ([enTexte]).
class DocumentImp {
  DocumentImp();

  final List<OpImp> ops = [];

  DocumentImp texte(
    String t, {
    Alignement alignement = Alignement.gauche,
    bool gras = false,
    bool grand = false,
  }) {
    ops.add(OpTexte(t, alignement: alignement, gras: gras, grand: grand));
    return this;
  }

  DocumentImp centre(String t, {bool gras = false, bool grand = false}) =>
      texte(t, alignement: Alignement.centre, gras: gras, grand: grand);

  DocumentImp colonnes(
    String gauche,
    String droite, {
    bool gras = false,
    bool grand = false,
  }) {
    ops.add(OpColonnes(gauche, droite, gras: gras, grand: grand));
    return this;
  }

  DocumentImp separateur() {
    ops.add(const OpSeparateur());
    return this;
  }

  DocumentImp saut([int lignes = 1]) {
    ops.add(OpSaut(lignes));
    return this;
  }

  DocumentImp tiroir() {
    ops.add(const OpTiroir());
    return this;
  }

  bool get contientTiroir => ops.any((o) => o is OpTiroir);

  /// Aperçu texte (écran de contrôle, journal) : ce que verrait le client, sans
  /// la mise en forme de l'imprimante.
  String enTexte({int largeur = 42}) {
    final b = StringBuffer();
    for (final op in ops) {
      switch (op) {
        case OpTexte():
          final l = op.grand ? largeur ~/ 2 : largeur;
          for (final ligne in decouper(op.texte, l)) {
            b.writeln(switch (op.alignement) {
              Alignement.gauche => ligne,
              Alignement.centre => ligne.padLeft((l + ligne.length) ~/ 2),
              Alignement.droite => ligne.padLeft(l),
            });
          }
        case OpColonnes():
          b.writeln(
            mettreEnColonnes(
              op.gauche,
              op.droite,
              op.grand ? largeur ~/ 2 : largeur,
            ),
          );
        case OpSeparateur():
          b.writeln('-' * largeur);
        case OpSaut():
          for (var i = 0; i < op.lignes; i++) {
            b.writeln();
          }
        case OpTiroir():
          b.writeln('[ouverture du tiroir]');
      }
    }
    return b.toString();
  }
}

/// Coupe un texte en lignes de [largeur] caractères, aux espaces si possible.
List<String> decouper(String texte, int largeur) {
  if (largeur < 1) return [texte];
  final sortie = <String>[];
  for (final brute in texte.split('\n')) {
    var reste = brute;
    while (reste.length > largeur) {
      var coupe = reste.lastIndexOf(' ', largeur);
      if (coupe <= 0) coupe = largeur;
      sortie.add(reste.substring(0, coupe).trimRight());
      reste = reste.substring(coupe).trimLeft();
    }
    sortie.add(reste);
  }
  return sortie;
}

/// `gauche ........ droite` sur [largeur] caractères. Le texte de gauche est
/// tronqué plutôt que de repousser le montant : la colonne des prix doit rester
/// alignée.
String mettreEnColonnes(String gauche, String droite, int largeur) {
  final place = largeur - droite.length - 1;
  final g = place <= 0
      ? ''
      : (gauche.length > place ? gauche.substring(0, place) : gauche);
  return g.padRight(largeur - droite.length) + droite;
}
