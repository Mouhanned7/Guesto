import 'package:flutter/material.dart';

import 'package:app_serveur/data/update_service.dart';
import 'package:app_serveur/theme/app_colors.dart';

/// Feuille « Nouvelle version disponible ».
///
/// Elle télécharge l'APK devant le serveur, avec sa progression, puis ouvre
/// l'écran d'installation d'Android. Le seul geste qui lui reste est de
/// confirmer — impossible de faire moins hors Play Store.
///
/// Une mise à jour OBLIGATOIRE (version passée sous le plancher du manifeste)
/// ne se referme pas : ni bouton « Plus tard », ni retour arrière. À ce
/// moment-là, l'ancienne application ment au serveur, et la laisser tourner
/// coûte plus cher qu'un service interrompu.
Future<void> afficherMiseAJour(BuildContext context, AppUpdate maj) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppColors.surface,
    isScrollControlled: true,
    isDismissible: !maj.obligatoire,
    enableDrag: !maj.obligatoire,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
    ),
    builder: (_) => PopScope(
      canPop: !maj.obligatoire,
      child: _CorpsMiseAJour(maj: maj),
    ),
  );
}

class _CorpsMiseAJour extends StatefulWidget {
  final AppUpdate maj;
  const _CorpsMiseAJour({required this.maj});

  @override
  State<_CorpsMiseAJour> createState() => _CorpsMiseAJourState();
}

class _CorpsMiseAJourState extends State<_CorpsMiseAJour> {
  bool _enCours = false;
  double? _progres;
  String? _erreur;

  Future<void> _lancer() async {
    if (_enCours) return;
    setState(() {
      _enCours = true;
      _erreur = null;
      _progres = null;
    });

    // L'autorisation d'installer se donne PAR APPLICATION depuis Android 8, et
    // uniquement depuis les paramètres. Sans elle, l'écran d'installation se
    // referme aussitôt : on l'obtient AVANT de télécharger 55 Mo.
    if (!await UpdateService.peutInstaller()) {
      if (!mounted) return;
      setState(() {
        _enCours = false;
        _erreur =
            'Autorisez Guesto à installer des applications, puis revenez ici.';
      });
      await UpdateService.ouvrirReglageInstallation();
      return;
    }

    final chemin = await UpdateService.telecharger(
      widget.maj,
      onProgres: (p) {
        if (mounted) setState(() => _progres = p);
      },
    );
    if (!mounted) return;

    if (chemin == null) {
      setState(() {
        _enCours = false;
        _erreur =
            'Téléchargement interrompu. Vérifiez la connexion et réessayez.';
      });
      return;
    }

    final ok = await UpdateService.installer(chemin);
    if (!mounted) return;
    setState(() {
      _enCours = false;
      if (!ok) _erreur = 'Installation impossible à ouvrir. Réessayez.';
    });
  }

  @override
  Widget build(BuildContext context) {
    final maj = widget.maj;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 16, 22, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!maj.obligatoire)
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.textMuted.withValues(alpha: .35),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
            const SizedBox(height: 16),
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.tint(AppColors.brand, 0.16),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.system_update,
                    color: AppColors.brand,
                    size: 23,
                  ),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        maj.obligatoire
                            ? 'Mise à jour nécessaire'
                            : 'Nouvelle version disponible',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        'Version ${maj.versionName}',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (maj.obligatoire) ...[
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.tint(AppColors.amber, 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  'Cette version de l\'application n\'est plus compatible avec '
                  'le service : certaines commandes ou notifications ne vous '
                  'parviendraient pas correctement.',
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.45,
                    fontWeight: FontWeight.w600,
                    color: AppColors.amber,
                  ),
                ),
              ),
            ],
            if (maj.notes.isNotEmpty) ...[
              const SizedBox(height: 16),
              ...maj.notes.map(
                (n) => Padding(
                  padding: const EdgeInsets.only(bottom: 7),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(top: 2),
                        child: Icon(
                          Icons.check_circle,
                          size: 15,
                          color: AppColors.success,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          n,
                          style: const TextStyle(
                            fontSize: 13,
                            height: 1.4,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            if (_erreur != null) ...[
              const SizedBox(height: 12),
              Text(
                _erreur!,
                style: const TextStyle(
                  fontSize: 12.5,
                  height: 1.4,
                  fontWeight: FontWeight.w600,
                  color: AppColors.danger,
                ),
              ),
            ],
            if (_enCours) ...[
              const SizedBox(height: 18),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: _progres,
                  minHeight: 7,
                  backgroundColor: AppColors.tint(AppColors.textMuted, 0.18),
                  valueColor: const AlwaysStoppedAnimation(AppColors.brand),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _progres == null
                    ? 'Téléchargement…'
                    : 'Téléchargement ${(_progres! * 100).round()} %',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textMuted,
                ),
              ),
            ],
            const SizedBox(height: 18),
            Material(
              color: AppColors.brand,
              borderRadius: BorderRadius.circular(15),
              child: InkWell(
                borderRadius: BorderRadius.circular(15),
                onTap: _enCours ? null : _lancer,
                child: SizedBox(
                  height: 52,
                  width: double.infinity,
                  child: Center(
                    child: Text(
                      _enCours ? 'Patientez…' : 'Mettre à jour maintenant',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (!maj.obligatoire)
              TextButton(
                onPressed: _enCours ? null : () => Navigator.of(context).pop(),
                child: const Text(
                  'Plus tard',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textMuted,
                  ),
                ),
              ),
            const SizedBox(height: 4),
            const Text(
              'Android vous demandera de confirmer l\'installation : c\'est '
              'normal, l\'application n\'est pas distribuée par le Play Store.',
              style: TextStyle(
                fontSize: 11.5,
                height: 1.4,
                fontWeight: FontWeight.w500,
                color: AppColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
