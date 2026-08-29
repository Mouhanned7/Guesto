import 'package:flutter/material.dart';
import '../models/models.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// Generic soft pill badge (tinted bg + colored label), optional leading icon.
class SoftBadge extends StatelessWidget {
  final String label;
  final Color color;
  final IconData? icon;
  final double fontSize;
  const SoftBadge({
    super.key,
    required this.label,
    required this.color,
    this.icon,
    this.fontSize = 11.5,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: icon != null ? 10 : 11,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        color: AppColors.tint(color),
        borderRadius: BorderRadius.circular(AppRadii.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: fontSize + 2, color: color),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

/// Order lifecycle status pill.
class StatusBadge extends StatelessWidget {
  final OrderStatus status;

  /// Parcours du restaurant : une commande dont il ne reste qu'à encaisser
  /// s'affiche « À encaisser » plutôt que par une étape retirée.
  final OrderWorkflow workflow;

  const StatusBadge(
    this.status, {
    super.key,
    this.workflow = OrderWorkflow.full,
  });
  @override
  Widget build(BuildContext context) => SoftBadge(
    label: status.labelFor(workflow),
    color: status.color,
    icon: status.icon,
  );
}

/// Payment status pill.
class PaymentBadge extends StatelessWidget {
  final PaymentStatus status;
  const PaymentBadge(this.status, {super.key});
  @override
  Widget build(BuildContext context) =>
      SoftBadge(label: status.label, color: status.color);
}

/// Small "vérifié" check chip for the profile.
class VerifiedChip extends StatelessWidget {
  const VerifiedChip({super.key});
  @override
  Widget build(BuildContext context) => const SoftBadge(
    label: 'Vérifié',
    color: AppColors.success,
    icon: Icons.verified,
  );
}
