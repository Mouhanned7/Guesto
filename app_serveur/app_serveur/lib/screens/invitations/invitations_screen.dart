import 'package:flutter/material.dart';
import 'package:app_serveur/models/models.dart';
import 'package:app_serveur/data/mock_data.dart';
import 'package:app_serveur/theme/app_colors.dart';
import 'package:app_serveur/theme/app_theme.dart';
import 'package:app_serveur/widgets/widgets.dart';

/// Team invitations sent to this server by restaurant owners.
/// Accept / decline updates local state only (no backend).
class InvitationsScreen extends StatefulWidget {
  const InvitationsScreen({super.key});

  @override
  State<InvitationsScreen> createState() => _InvitationsScreenState();
}

class _InvitationsScreenState extends State<InvitationsScreen> {
  // Local decision per invitation id (defaults to the model's status).
  final Map<String, InvitationStatus> _statuses = {};

  @override
  void initState() {
    super.initState();
    for (final inv in MockData.invitations) {
      _statuses[inv.id] = inv.status;
    }
  }

  int get _pendingCount =>
      _statuses.values.where((s) => s == InvitationStatus.pending).length;

  void _accept(Invitation inv) {
    setState(() => _statuses[inv.id] = InvitationStatus.accepted);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            'Invitation acceptée — bienvenue chez ${inv.restaurantName}',
          ),
        ),
      );
  }

  void _decline(Invitation inv) {
    setState(() => _statuses[inv.id] = InvitationStatus.declined);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Invitation refusée')));
  }

  @override
  Widget build(BuildContext context) {
    final invitations = MockData.invitations;

    return Scaffold(
      body: SafeArea(
        child: invitations.isEmpty
            ? Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  children: [
                    const SizedBox(height: 8),
                    ScreenHeader(
                      title: 'Invitations d\'équipe',
                      subtitle: '0 en attente',
                    ),
                    const SizedBox(height: 60),
                    EmptyState(
                      icon: Icons.mail_outline,
                      title: 'Aucune invitation',
                      subtitle:
                          'Partagez votre code ${MockData.server.srvCode} avec les restaurants.',
                    ),
                  ],
                ),
              )
            : ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                children: [
                  ScreenHeader(
                    title: 'Invitations d\'équipe',
                    subtitle: '$_pendingCount en attente',
                  ),
                  const SizedBox(height: 20),
                  for (final inv in invitations) ...[
                    _invitationCard(inv),
                    const SizedBox(height: 16),
                  ],
                ],
              ),
      ),
    );
  }

  Widget _invitationCard(Invitation inv) {
    final status = _statuses[inv.id] ?? InvitationStatus.pending;
    return SurfaceCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _cover(inv),
          const SizedBox(height: 14),
          Row(
            children: [
              const Icon(Icons.person_outline, size: 15, color: AppColors.textMuted),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Invité par ${inv.invitedBy} · ${inv.timeAgo}',
                  style: AppText.small,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              SoftBadge(
                label: '${inv.tableCount} tables',
                color: AppColors.info,
                icon: Icons.table_restaurant_outlined,
              ),
            ],
          ),
          const SizedBox(height: 16),
          _actionArea(inv, status),
        ],
      ),
    );
  }

  Widget _cover(Invitation inv) {
    final accent = Color(inv.accentColor);
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Stack(
        children: [
          AppImage(inv.cover, width: double.infinity, height: 120),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    Colors.black.withValues(alpha: 0.62),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            top: 10,
            left: 10,
            child: Container(
              width: 34,
              height: 34,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: accent,
                borderRadius: BorderRadius.circular(AppRadii.sm),
              ),
              child: Text(
                inv.restaurantName.characters.first.toUpperCase(),
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ),
          ),
          Positioned(
            left: 14,
            right: 14,
            bottom: 12,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  inv.restaurantName,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Icon(
                      Icons.place_outlined,
                      size: 13,
                      color: Colors.white.withValues(alpha: 0.85),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        inv.city,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: Colors.white.withValues(alpha: 0.85),
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _actionArea(Invitation inv, InvitationStatus status) {
    switch (status) {
      case InvitationStatus.accepted:
        return const Align(
          alignment: Alignment.centerLeft,
          child: SoftBadge(
            label: 'Acceptée',
            color: AppColors.success,
            icon: Icons.check_circle,
            fontSize: 12.5,
          ),
        );
      case InvitationStatus.declined:
        return const Align(
          alignment: Alignment.centerLeft,
          child: SoftBadge(
            label: 'Refusée',
            color: AppColors.danger,
            icon: Icons.cancel,
            fontSize: 12.5,
          ),
        );
      case InvitationStatus.pending:
        return Row(
          children: [
            Expanded(
              child: PrimaryButton(
                label: 'Accepter',
                icon: Icons.check,
                expand: false,
                height: 48,
                onPressed: () => _accept(inv),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: GhostButton(
                label: 'Refuser',
                icon: Icons.close,
                expand: false,
                height: 48,
                color: AppColors.danger,
                onPressed: () => _decline(inv),
              ),
            ),
          ],
        );
    }
  }
}
