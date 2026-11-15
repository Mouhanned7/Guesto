/// Argent en MILLIMES entiers : 12,500 TND = `12500`.
///
/// Le SQL stocke `numeric(10,3)` : la conversion est exacte. On n'utilise
/// JAMAIS de `double` pour un montant.
library;

/// `round(a / b)` de Postgres : demi vers l'EXTÉRIEUR du zéro
/// (999,5 → 1000 ; −999,5 → −1000). `b` ne peut pas être nul.
///
/// Ce n'est pas `(a / b).round()` : on reste en arithmétique entière, donc
/// sans erreur de représentation.
int divRound(int a, int b) {
  if (b == 0) throw ArgumentError.value(b, 'b', 'division par zéro');
  final negatif = (a < 0) != (b < 0);
  final aa = a.abs();
  final bb = b.abs();
  final q = (2 * aa + bb) ~/ (2 * bb);
  return negatif ? -q : q;
}

/// Pourcentage de [montant] : [pourcentCentiemes] est en centièmes de pour
/// cent (19,00 % = 1900), comme les `numeric(5,2)` du schéma.
int pourcentDe(int montant, int pourcentCentiemes) =>
    divRound(montant * pourcentCentiemes, 10000);

/// Formate des millimes comme le SQL affiche un `numeric(12,3)` :
/// `7000` → `7.000`.
String formaterMillimes(int millimes) {
  final signe = millimes < 0 ? '-' : '';
  final v = millimes.abs();
  final entier = v ~/ 1000;
  final frac = (v % 1000).toString().padLeft(3, '0');
  return '$signe$entier.$frac';
}

/// Lit « 12.5 », « 12,500 » ou « 12 » en millimes, sans passer par un
/// `double`. Renvoie `null` si le texte n'est pas un montant valide
/// (au plus 3 décimales).
int? lireMillimes(String texte) {
  final t = texte.trim().replaceAll(',', '.');
  final m = RegExp(r'^(-?)(\d+)(?:\.(\d{1,3}))?$').firstMatch(t);
  if (m == null) return null;
  final entier = int.parse(m.group(2)!);
  final frac = int.parse((m.group(3) ?? '').padRight(3, '0'));
  final v = entier * 1000 + frac;
  return m.group(1) == '-' ? -v : v;
}

/// Répartit [total] proportionnellement à [poids] SANS perdre un millime : la
/// somme des parts vaut EXACTEMENT [total] (méthode du plus fort reste ; à
/// égalité de reste, le premier de la liste est servi d'abord).
///
/// Si tous les poids sont nuls, tout va à la première part.
List<int> repartirProportionnellement(int total, List<int> poids) {
  if (poids.isEmpty) return const [];
  final somme = poids.fold<int>(0, (a, b) => a + b);
  if (somme <= 0) {
    return [total, for (var i = 1; i < poids.length; i++) 0];
  }
  final parts = [for (final w in poids) (total * w) ~/ somme];
  final restes = [for (final w in poids) (total * w) % somme];
  var reste = total - parts.fold<int>(0, (a, b) => a + b);
  final ordre = List<int>.generate(poids.length, (i) => i)
    ..sort((a, b) {
      final c = restes[b].compareTo(restes[a]);
      return c != 0 ? c : a.compareTo(b);
    });
  for (final i in ordre) {
    if (reste <= 0) break;
    parts[i]++;
    reste--;
  }
  return parts;
}

/// [total] en [n] parts égales : les premières parts reçoivent le millime en
/// plus (10 000 en 3 → 3334, 3333, 3333).
List<int> partsEgales(int total, int n) {
  if (n < 1) throw ArgumentError.value(n, 'n', 'au moins une part');
  return repartirProportionnellement(total, List<int>.filled(n, 1));
}
