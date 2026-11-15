import 'package:flutter/material.dart';
import 'package:guesto_core/guesto_core.dart';

import '../data/depot_base.dart';
import '../data/services.dart';

String dt(int millimes) => '${formaterMillimes(millimes)} DT';

/// Exécute un geste et affiche son refus (message du SQL, en français) sans
/// planter. Renvoie `true` si le geste a réussi.
Future<bool> tenter(BuildContext context, Future<void> Function() geste) async {
  try {
    await geste();
    return true;
  } on RegleCaisseException catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(e.message)));
    }
    return false;
  }
}

/// Demande un texte (motif, montant…) dans une boîte de dialogue.
Future<String?> demanderTexte(
  BuildContext context, {
  required String titre,
  String? indication,
  String? valeur,
  TextInputType clavier = TextInputType.text,
  String confirmer = 'Valider',
}) {
  final c = TextEditingController(text: valeur);
  return showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(titre),
      content: TextField(
        controller: c,
        autofocus: true,
        keyboardType: clavier,
        decoration: InputDecoration(hintText: indication),
        onSubmitted: (v) => Navigator.pop(ctx, v),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Annuler'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, c.text),
          child: Text(confirmer),
        ),
      ],
    ),
  );
}

/// Lit « 10 » ou « 12,5 » (un pourcentage saisi à la main) en centièmes de
/// pour cent : 10 % = 1000, 12,5 % = 1250. Au plus 2 décimales ; `null` si le
/// texte n'est pas un nombre.
int? lirePourcentCentiemes(String texte) {
  final milli = lireMillimes(texte); // « 12,5 » → 12500 (trois décimales)
  return milli == null ? null : milli ~/ 10;
}

void message(BuildContext context, String texte) {
  if (!context.mounted) return;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(texte)));
}

/// Demande le code d'un RESPONSABLE (manager ou propriétaire) pour couvrir un
/// acte précis. Renvoie la personne identifiée, ou `null` (annulé, code faux,
/// pas responsable, caisse verrouillée).
Future<Acteur?> demanderAutorisation(BuildContext context) async {
  final s = ServicesScope.of(context);
  final pin = await demanderTexte(
    context,
    titre: 'Autorisation du responsable',
    indication: 'Code du responsable (4 chiffres)',
    clavier: TextInputType.number,
    confirmer: 'Autoriser',
  );
  if (pin == null || !context.mounted) return null;
  try {
    final a = await s.personnel.identifierParPin(pin.trim());
    if (!context.mounted) return null;
    if (a == null || !a.roleCaisse.estResponsable) {
      message(context, 'Code du responsable incorrect.');
      return null;
    }
    return a;
  } on RegleCaisseException catch (e) {
    if (!context.mounted) return null;
    message(context, e.message);
    return null;
  }
}

/// Exécute un geste qui peut demander un droit. Premier essai avec la personne
/// connectée ; si le droit manque, la caisse demande le code d'un responsable et
/// REJOUE le geste avec lui. Le geste reçoit le responsable (`null` au premier
/// essai) : selon le dépôt, il le passe en `autorisePar` ou agit en son nom.
Future<bool> tenterAvecAutorisation(
  BuildContext context,
  Future<void> Function(Acteur? responsable) geste,
) async {
  try {
    await geste(null);
    return true;
  } on DroitInsuffisant {
    if (!context.mounted) return false;
    final auto = await demanderAutorisation(context);
    if (auto == null || !context.mounted) return false;
    return tenter(context, () => geste(auto));
  } on RegleCaisseException catch (e) {
    if (!context.mounted) return false;
    message(context, e.message);
    return false;
  }
}
