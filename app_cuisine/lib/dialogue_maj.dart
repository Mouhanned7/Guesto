import 'package:flutter/material.dart';

import 'maj.dart';
import 'theme.dart';

/// Propose la mise à jour, si elle existe.
///
/// ── Au démarrage, et seulement là ──────────────────────────────────────────
/// Pas de vérification périodique : une boîte qui s'ouvre en plein coup de feu,
/// par-dessus les commandes, est une boîte qu'on ferme sans lire. Le passe
/// redémarre la tablette au moins une fois par jour — c'est le bon moment, et
/// le seul.
///
/// Silencieux si rien n'est disponible, si le réseau manque ou si le manifeste
/// est illisible : une mise à jour ratée ne doit jamais laisser une cuisine
/// sans écran.
Future<void> proposerMaj(BuildContext context) async {
  final maj = await Maj.chercher();
  if (maj == null || !context.mounted) return;
  await _afficher(context, maj);
}

Future<void> _afficher(BuildContext context, MajDisponible maj) async {
  await showDialog<void>(
    context: context,
    // OBLIGATOIRE : on ne peut plus fermer. La version installée est passée
    // sous le plancher — elle appelle des fonctions qui n'existent plus en
    // base, et la laisser tourner coûte plus cher qu'une interruption.
    barrierDismissible: !maj.obligatoire,
    builder: (_) => _DialogueMaj(maj: maj),
  );
}

class _DialogueMaj extends StatefulWidget {
  final MajDisponible maj;
  const _DialogueMaj({required this.maj});

  @override
  State<_DialogueMaj> createState() => _DialogueMajState();
}

class _DialogueMajState extends State<_DialogueMaj> {
  /// `null` = pas encore commencé · une valeur = progression · -1 = indéterminé.
  double? _progres;
  bool _enCours = false;
  String? _erreur;

  Future<void> _installer() async {
    setState(() {
      _enCours = true;
      _erreur = null;
    });

    // L'AUTORISATION D'ABORD. Sans elle, l'écran d'installation d'Android se
    // referme aussitôt, sans message — et on croit la mise à jour cassée.
    if (!await Maj.peutInstaller()) {
      if (!mounted) return;
      setState(() {
        _enCours = false;
        _erreur =
            'Autorisez « Installer des applications inconnues » pour Guesto '
            'Cuisine, puis réessayez.';
      });
      await Maj.ouvrirReglageInstallation();
      return;
    }

    final chemin = await Maj.telecharger(
      widget.maj,
      onProgres: (p) {
        if (mounted) setState(() => _progres = p ?? -1);
      },
    );
    if (!mounted) return;

    if (chemin == null) {
      setState(() {
        _enCours = false;
        _erreur = 'Téléchargement interrompu. Vérifiez le réseau et réessayez.';
      });
      return;
    }

    await Maj.installer(chemin);
    if (mounted) setState(() => _enCours = false);
  }

  @override
  Widget build(BuildContext context) {
    final m = widget.maj;
    return PopScope(
      canPop: !m.obligatoire,
      child: AlertDialog(
        backgroundColor: Cuisine.carte,
        title: Text(
          m.obligatoire ? 'Mise à jour nécessaire' : 'Mise à jour disponible',
          style: const TextStyle(
            color: Cuisine.texte,
            fontWeight: FontWeight.w800,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Version ${m.versionName}',
              style: const TextStyle(
                color: Cuisine.marque,
                fontWeight: FontWeight.w800,
                fontSize: 15,
              ),
            ),
            if (m.obligatoire) ...[
              const SizedBox(height: 8),
              const Text(
                'Cette version est trop ancienne pour fonctionner avec le '
                'restaurant. L\'écran ne recevra plus les commandes tant '
                'qu\'elle n\'est pas installée.',
                style: TextStyle(
                  color: Cuisine.alerte,
                  height: 1.5,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
            if (m.notes.isNotEmpty) ...[
              const SizedBox(height: 12),
              for (final n in m.notes)
                Padding(
                  padding: const EdgeInsets.only(bottom: 5),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '· ',
                        style: TextStyle(color: Cuisine.texteAttenue),
                      ),
                      Expanded(
                        child: Text(
                          n,
                          style: const TextStyle(
                            color: Cuisine.texteAttenue,
                            height: 1.45,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
            if (_erreur != null) ...[
              const SizedBox(height: 12),
              Text(
                _erreur!,
                style: const TextStyle(
                  color: Cuisine.danger,
                  height: 1.45,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
            if (_enCours) ...[
              const SizedBox(height: 16),
              LinearProgressIndicator(
                // Valeur négative = le serveur n'annonce pas la taille : barre
                // indéterminée plutôt qu'une progression inventée.
                value: (_progres ?? -1) < 0 ? null : _progres,
                color: Cuisine.marque,
                backgroundColor: Cuisine.voile(Cuisine.marque, 0.2),
              ),
              const SizedBox(height: 8),
              const Text(
                'Téléchargement… laissez l\'écran allumé.',
                style: TextStyle(color: Cuisine.texteAttenue, fontSize: 12),
              ),
            ],
          ],
        ),
        actions: [
          if (!m.obligatoire && !_enCours)
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text(
                'Plus tard',
                style: TextStyle(color: Cuisine.texteAttenue),
              ),
            ),
          TextButton(
            onPressed: _enCours ? null : _installer,
            child: Text(
              _enCours ? 'En cours…' : 'Installer',
              style: TextStyle(
                color: _enCours ? Cuisine.texteAttenue : Cuisine.marque,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
