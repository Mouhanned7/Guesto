import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'package:app_serveur/data/server_repository.dart';
import 'package:app_serveur/theme/app_colors.dart';
import 'package:app_serveur/widgets/widgets.dart';

/// Vérification d'identité CIN — étape 2 du parcours d'inscription.
///
/// Le serveur photographie sa CIN (recto + verso) et prend un selfie. Les
/// trois pièces partent dans le bucket privé `id-cards` (dossier = son uuid),
/// puis la demande est soumise à l'ÉQUIPE GUESTO (superadmin) qui approuve ou
/// refuse. Le code SRV-XXXX n'est délivré qu'après cette validation humaine.
class IdCaptureScreen extends StatefulWidget {
  const IdCaptureScreen({super.key});

  @override
  State<IdCaptureScreen> createState() => _IdCaptureScreenState();
}

enum _Doc { recto, verso, selfie }

class _IdCaptureScreenState extends State<IdCaptureScreen> {
  final _repo = ServerRepo.instance;
  final _picker = ImagePicker();

  final _shots = <_Doc, Uint8List>{};
  bool _sending = false;
  String _cin = '';

  @override
  void initState() {
    super.initState();
    _loadCin();
  }

  Future<void> _loadCin() async {
    try {
      final v = await _repo.myVerification();
      if (mounted) setState(() => _cin = v.cin);
    } catch (_) {
      /* affichage seulement */
    }
  }

  Future<void> _capture(_Doc doc) async {
    if (_sending) return;
    try {
      // Selfie → caméra frontale ; CIN → caméra arrière (meilleure netteté).
      final shot = await _picker.pickImage(
        source: ImageSource.camera,
        preferredCameraDevice: doc == _Doc.selfie
            ? CameraDevice.front
            : CameraDevice.rear,
        maxWidth: 1600,
        imageQuality: 82,
      );
      if (shot == null) return;
      final bytes = await shot.readAsBytes();
      if (!mounted) return;
      setState(() => _shots[doc] = bytes);
    } catch (_) {
      _toast('Appareil photo indisponible.');
    }
  }

  bool get _complete => _shots.length == _Doc.values.length;

  Future<void> _submit() async {
    if (!_complete || _sending) return;
    setState(() => _sending = true);
    try {
      final recto = await _repo.uploadIdDocument(
        kind: 'recto',
        bytes: _shots[_Doc.recto]!,
      );
      final verso = await _repo.uploadIdDocument(
        kind: 'verso',
        bytes: _shots[_Doc.verso]!,
      );
      final selfie = await _repo.uploadIdDocument(
        kind: 'selfie',
        bytes: _shots[_Doc.selfie]!,
      );
      await _repo.submitVerification(
        rectoPath: recto,
        versoPath: verso,
        selfiePath: selfie,
      );
      if (!mounted) return;
      Navigator.pushNamedAndRemoveUntil(
        context,
        '/verify-pending',
        (r) => false,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _sending = false);
      _toast('Envoi impossible : $e');
    }
  }

  void _toast(String m) => ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(m), backgroundColor: AppColors.danger));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          DeepHeader(
            title: 'Vérification d\'identité',
            subtitle: 'Étape obligatoire avant d\'obtenir votre code',
            bottom: Column(
              children: [
                Row(
                  children: [
                    _step('1', AppColors.success, textColor: AppColors.bg),
                    _line(AppColors.brand),
                    _step('2', AppColors.brand),
                    _line(AppColors.surfaceHi),
                    _step(
                      '3',
                      AppColors.surfaceAlt,
                      textColor: AppColors.textFaint,
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: const [
                    Text(
                      'Infos',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w500,
                        color: AppColors.success,
                      ),
                    ),
                    Text(
                      'Identité',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w500,
                        color: AppColors.brand,
                      ),
                    ),
                    Text(
                      'Code',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textFaint,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(24, 18, 24, 24),
              children: [
                Text.rich(
                  TextSpan(
                    text:
                        'Photographiez votre CIN (recto et verso) et prenez un selfie. L\'équipe Guesto vérifie que la photo correspond au numéro ',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w400,
                      height: 1.55,
                      color: AppColors.textMuted,
                    ),
                    children: [
                      TextSpan(
                        text: _cin.isEmpty ? 'déclaré' : _cin,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const TextSpan(text: '.'),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                _captureCard(_Doc.recto, Icons.badge_outlined, 'CIN — Recto'),
                const SizedBox(height: 11),
                _captureCard(_Doc.verso, Icons.badge_outlined, 'CIN — Verso'),
                const SizedBox(height: 11),
                _captureCard(
                  _Doc.selfie,
                  Icons.person_outline,
                  'Selfie de vérification',
                ),
                const SizedBox(height: 18),
                // ---- note sécurité -------------------------------------------
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.info.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Row(
                    children: const [
                      Icon(
                        Icons.shield_outlined,
                        size: 18,
                        color: Color(0xFF6BA0F5),
                      ),
                      SizedBox(width: 9),
                      Expanded(
                        child: Text(
                          'Vos documents sont stockés dans un espace privé et utilisés uniquement par l\'équipe Guesto pour la vérification d\'unicité.',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w400,
                            height: 1.45,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Opacity(
                  opacity: _complete && !_sending ? 1 : 0.5,
                  child: Material(
                    color: AppColors.brand,
                    borderRadius: BorderRadius.circular(15),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(15),
                      onTap: _complete && !_sending ? _submit : null,
                      child: SizedBox(
                        height: 54,
                        child: Center(
                          child: _sending
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.4,
                                    color: Colors.white,
                                  ),
                                )
                              : const Text(
                                  'Envoyer pour vérification',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                        ),
                      ),
                    ),
                  ),
                ),
                if (!_complete) ...[
                  const SizedBox(height: 10),
                  Text(
                    'Les 3 pièces sont nécessaires (${_shots.length}/3).',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textFaint,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _step(String n, Color bg, {Color textColor = Colors.white}) {
    return Container(
      width: 24,
      height: 24,
      alignment: Alignment.center,
      decoration: BoxDecoration(shape: BoxShape.circle, color: bg),
      child: Text(
        n,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: textColor,
        ),
      ),
    );
  }

  Widget _line(Color color) => Expanded(
    child: Container(
      height: 2,
      margin: const EdgeInsets.symmetric(horizontal: 6),
      color: color,
    ),
  );

  /// Carte d'une pièce : vignette de l'aperçu si capturée, sinon invite à
  /// photographier. Un appui (re)lance l'appareil photo.
  Widget _captureCard(_Doc doc, IconData icon, String title) {
    final shot = _shots[doc];
    final done = shot != null;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _capture(doc),
        child: Container(
          padding: const EdgeInsets.all(11),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: done
                  ? AppColors.success.withValues(alpha: 0.4)
                  : AppColors.surfaceHi,
            ),
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: done
                    ? Image.memory(
                        shot,
                        width: 66,
                        height: 48,
                        fit: BoxFit.cover,
                      )
                    : Container(
                        width: 66,
                        height: 48,
                        decoration: BoxDecoration(
                          color: AppColors.bg,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(icon, size: 22, color: AppColors.textFaint),
                      ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      done
                          ? 'Photo ajoutée — appuyez pour refaire'
                          : 'Appuyez pour photographier',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: done ? AppColors.success : AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              if (done)
                const Icon(
                  Icons.check_circle_outline,
                  size: 20,
                  color: AppColors.success,
                )
              else
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: AppColors.brand,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: const Icon(
                    Icons.photo_camera_outlined,
                    size: 17,
                    color: Colors.white,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
