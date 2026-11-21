import 'package:flutter/material.dart';
import 'lan/ecran_cuisine_lan.dart';
import 'package:flutter/services.dart';

import 'ecran_commandes.dart';
import 'poste.dart';
import 'theme.dart';

/// APPAIRAGE — le seul écran de configuration de l'application.
///
/// On y saisit le code à six caractères du poste, lu dans le back-office
/// (Postes → l'écran affiche son code en gros). Il est enregistré et ne sera
/// plus jamais redemandé.
///
/// C'est toute l'authentification de cette application : pas de compte, pas de
/// mot de passe. Un cuisinier ne doit pas gérer d'identifiants, et le
/// téléphone du passe ne quitte pas la cuisine.
class EcranAppairage extends StatefulWidget {
  const EcranAppairage({super.key});

  @override
  State<EcranAppairage> createState() => _EcranAppairageState();
}

class _EcranAppairageState extends State<EcranAppairage> {
  final _champ = TextEditingController();
  bool _verification = false;
  String? _erreur;

  @override
  void dispose() {
    _champ.dispose();
    super.dispose();
  }

  Future<void> _valider() async {
    final code = _champ.text.trim().toUpperCase();
    if (code.length != 6) {
      setState(() => _erreur = 'Le code compte six caractères.');
      return;
    }

    setState(() {
      _verification = true;
      _erreur = null;
    });

    final ok = await Poste.instance.verifier(code);
    if (!mounted) return;

    if (!ok) {
      setState(() {
        _verification = false;
        _erreur = 'Code refusé. Vérifiez-le dans le back-office, Postes.';
      });
      return;
    }

    await Poste.instance.enregistrer(code);
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const EcranCommandes()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Cuisine.fond,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Icon(
                  Icons.restaurant_menu,
                  size: 56,
                  color: Cuisine.marque,
                ),
                const SizedBox(height: 20),
                const Text(
                  'Écran de poste',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Cuisine.texte,
                    fontSize: 26,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Saisissez le code du poste, affiché dans le back-office\n'
                  'à la page « Postes ». Une seule fois.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Cuisine.texteAttenue,
                    fontSize: 14.5,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 28),

                TextField(
                  controller: _champ,
                  autofocus: true,
                  textAlign: TextAlign.center,
                  textCapitalization: TextCapitalization.characters,
                  maxLength: 6,
                  // Le code ne contient ni O/0 ni I/1 : le clavier n'a donc pas
                  // à proposer de chiffres ambigus, mais on laisse la saisie
                  // libre — corriger une frappe vaut mieux que la refuser.
                  inputFormatters: [UpperCaseFormatter()],
                  style: const TextStyle(
                    color: Cuisine.texte,
                    fontSize: 34,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 12,
                  ),
                  decoration: InputDecoration(
                    counterText: '',
                    hintText: 'ABC234',
                    hintStyle: TextStyle(
                      color: Cuisine.voile(Cuisine.texteAttenue, .35),
                      fontSize: 30,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 12,
                    ),
                    filled: true,
                    fillColor: Cuisine.carte,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: const EdgeInsets.symmetric(vertical: 20),
                  ),
                  onSubmitted: (_) => _valider(),
                ),

                if (_erreur != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _erreur!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Cuisine.danger,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],

                const SizedBox(height: 22),
                Material(
                  color: Cuisine.marque,
                  borderRadius: BorderRadius.circular(15),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(15),
                    onTap: _verification ? null : _valider,
                    child: SizedBox(
                      height: 58,
                      child: Center(
                        child: _verification
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2.4,
                                ),
                              )
                            : const Text(
                                'Connecter ce poste',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                // Plus d'Internet ? L'écran lit les bons directement sur la
                // caisse, sur le Wi-Fi du restaurant.
                TextButton.icon(
                  key: const Key('mode-reseau-local'),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const EcranCuisineLan(),
                    ),
                  ),
                  icon: const Icon(
                    Icons.wifi_tethering,
                    color: Cuisine.texteAttenue,
                  ),
                  label: const Text(
                    'Mode réseau local (sans Internet)',
                    style: TextStyle(color: Cuisine.texteAttenue),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Met la saisie en capitales à la volée.
///
/// Le code est stocké en majuscules et comparé tel quel côté SQL
/// (`upper(btrim(...))`). Laisser passer des minuscules obligerait le
/// cuisinier à comprendre pourquoi « abc234 » est refusé.
class UpperCaseFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue avant,
    TextEditingValue apres,
  ) {
    return TextEditingValue(
      text: apres.text.toUpperCase(),
      selection: apres.selection,
    );
  }
}
