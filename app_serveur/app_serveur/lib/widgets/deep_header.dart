import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

/// Header sombre de la maquette : fond #080A0D arrondi en bas (28px),
/// bouton retour carré 38px, titre + sous-titre, contenu optionnel dessous.
class DeepHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final bool showBack;
  final Widget? leading; // remplace le bouton retour (ex: avatar)
  final Widget? trailing;
  final Widget? bottom; // chips / stepper sous la ligne de titre

  const DeepHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.showBack = true,
    this.leading,
    this.trailing,
    this.bottom,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        24,
        MediaQuery.of(context).padding.top + 14,
        24,
        bottom == null ? 18 : 16,
      ),
      decoration: const BoxDecoration(
        color: AppColors.bgDeep,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (showBack) ...[
                const DeepBackButton(),
                const SizedBox(width: 12),
              ] else if (leading != null) ...[
                leading!,
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    ?(subtitle == null
                        ? null
                        : Text(
                            subtitle!,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textMuted,
                            ),
                          )),
                  ],
                ),
              ),
              ?trailing,
            ],
          ),
          if (bottom != null) ...[const SizedBox(height: 14), bottom!],
        ],
      ),
    );
  }
}

/// Bouton retour carré, partagé par TOUS les en-têtes de l'app.
///
/// 48 px : le serveur navigue debout, téléphone dans une main — les 38 px
/// d'origine (et pire, les simples icônes nues de certains écrans) se
/// rataient trop souvent. C'est la cible tactile minimale recommandée,
/// et le fond clair le rend visible sur les headers sombres.
class DeepBackButton extends StatelessWidget {
  const DeepBackButton({super.key});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => Navigator.of(context).maybePop(),
        child: const SizedBox(
          width: 48,
          height: 48,
          child: Icon(Icons.arrow_back_ios_new, size: 20, color: Colors.white),
        ),
      ),
    );
  }
}

/// Petit carré d'icône (38-44px) sur fond sombre, utilisé dans les headers.
class SquareIconBox extends StatelessWidget {
  final IconData icon;
  final double size;
  final double radius;
  final Color? background;
  final Color? iconColor;
  final VoidCallback? onTap;

  const SquareIconBox(
    this.icon, {
    super.key,
    this.size = 38,
    this.radius = 12,
    this.background,
    this.iconColor,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: background ?? AppColors.surface,
      borderRadius: BorderRadius.circular(radius),
      child: InkWell(
        borderRadius: BorderRadius.circular(radius),
        onTap: onTap,
        child: SizedBox(
          width: size,
          height: size,
          child: Icon(
            icon,
            size: size * 0.48,
            color: iconColor ?? Colors.white,
          ),
        ),
      ),
    );
  }
}
