import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:share_plus/share_plus.dart';
import 'package:app_serveur/data/server_repository.dart';
import 'package:app_serveur/lan/lan_session.dart';
import 'package:app_serveur/data/session.dart';
import 'package:app_serveur/models/models.dart';
import 'package:app_serveur/theme/app_colors.dart';
import 'package:app_serveur/theme/app_theme.dart';
import 'package:app_serveur/util/format.dart';
import 'package:app_serveur/widgets/widgets.dart';
import 'package:app_serveur/screens/orders/table_history_screen.dart';
import 'cv_screen.dart';

/// « Profil » — hub de compte du serveur connecté (données Supabase + logout).
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _repo = ServerRepo.instance;
  // Non `final` : changer la photo doit pouvoir relancer le chargement.
  late Future<(ServerProfile, List<Restaurant>)> _future = _load();
  bool _uploadingAvatar = false;

  Future<(ServerProfile, List<Restaurant>)> _load() async {
    final results = await Future.wait<dynamic>([
      _repo.myProfile(),
      _repo.linkedRestaurants(),
    ]);
    return (results[0] as ServerProfile, results[1] as List<Restaurant>);
  }

  /// Remplace la photo de profil.
  ///
  /// Par défaut, c'est le selfie de la vérification d'identité. Il prouve
  /// l'identité, mais ne représente pas forcément bien le serveur auprès des
  /// clients : il doit pouvoir le remplacer lui-même.
  ///
  /// `maxWidth`/`imageQuality` : la photo est redimensionnée AVANT l'envoi.
  /// Un cliché brut de téléphone pèse plusieurs mégaoctets, pour un rendu
  /// affiché à 78 px.
  Future<void> _changeAvatar() async {
    if (_uploadingAvatar) return;

    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 800,
      imageQuality: 85,
    );
    if (picked == null || !mounted) return;

    setState(() => _uploadingAvatar = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final bytes = await picked.readAsBytes();
      final ext = picked.path.split('.').last.toLowerCase();
      await _repo.updateMyAvatar(
        bytes: bytes,
        extension: ext == 'png' ? 'png' : 'jpg',
      );
      if (!mounted) return;
      setState(() {
        _uploadingAvatar = false;
        _future = _load(); // recharge le profil avec la nouvelle URL
      });
      messenger.showSnackBar(
        const SnackBar(content: Text('Photo mise à jour')),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _uploadingAvatar = false);
      messenger.showSnackBar(
        SnackBar(
          content: Text('Photo non enregistrée : $e'),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  Future<void> _logout() async {
    // Mode salle hors ligne : on rend le téléphone à l'écran du code PIN (le
    // serveur suivant s'y connecte), sans toucher à la session en ligne.
    if (_repo.enLocal) {
      await LanSession.instance.deconnecter();
      ServerRepo.revenirEnLigne();
      if (!mounted) return;
      Navigator.pushNamedAndRemoveUntil(context, '/lan', (r) => false);
      return;
    }
    await Session.signOut();
    _repo.clearCache();
    if (!mounted) return;
    Navigator.pushNamedAndRemoveUntil(context, '/login', (r) => false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: FutureBuilder<(ServerProfile, List<Restaurant>)>(
        future: _future,
        builder: (context, snap) {
          if (!snap.hasData) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.brand),
            );
          }
          final s = snap.data!.$1;
          final restaurants = snap.data!.$2;
          return SafeArea(
            top: false,
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                _hero(s),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: StatTile(
                          icon: Icons.receipt_long,
                          value: '${s.ordersServed}',
                          label: 'Commandes',
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: StatTile(
                          icon: Icons.star,
                          value: rating(s.rating),
                          label: 'Note',
                          color: AppColors.star,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: StatTile(
                          icon: Icons.workspace_premium,
                          value: '${s.yearsExperience} ans',
                          label: 'Expérience',
                        ),
                      ),
                    ],
                  ),
                ),
                if (restaurants.isNotEmpty) ...[
                  const Padding(
                    padding: EdgeInsets.fromLTRB(20, 10, 20, 0),
                    child: SectionHeader('Mes établissements'),
                  ),
                  SizedBox(
                    height: 92,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      itemCount: restaurants.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 12),
                      itemBuilder: (_, i) => _establishmentCard(restaurants[i]),
                    ),
                  ),
                ],
                const SizedBox(height: 22),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    children: [
                      _menuRow(
                        context,
                        Icons.badge_outlined,
                        'Mon CV public',
                        AppColors.brand,
                        () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const CvScreen()),
                        ),
                      ),
                      const SizedBox(height: 10),
                      // L'écran d'une table ne montre que le service en cours :
                      // c'est ici qu'on retrouve les tables déjà encaissées.
                      _menuRow(
                        context,
                        Icons.history,
                        'Historique des tables',
                        AppColors.success,
                        () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const TableHistoryScreen(),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      _menuRow(
                        context,
                        Icons.stars,
                        'Points & pourboires (bientôt)',
                        AppColors.star,
                        () => Navigator.pushNamed(context, '/points'),
                      ),
                      const SizedBox(height: 10),
                      _menuRow(
                        context,
                        Icons.mail_outline,
                        'Invitations d\'équipe',
                        AppColors.info,
                        () => Navigator.pushNamed(context, '/invitations'),
                      ),
                      const SizedBox(height: 10),
                      _menuRow(
                        context,
                        Icons.chat_bubble_outline,
                        'Messages',
                        AppColors.violet,
                        () => Navigator.pushNamed(context, '/messages'),
                      ),
                      const SizedBox(height: 10),
                      // Fil direct avec le superadmin (équipe Guesto) —
                      // distinct des messages clients, indexés par table.
                      _menuRow(
                        context,
                        Icons.support_agent,
                        'Contacter Guesto',
                        AppColors.amber,
                        () => Navigator.pushNamed(context, '/support'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: GhostButton(
                    label: 'Se déconnecter',
                    icon: Icons.logout,
                    color: AppColors.danger,
                    onPressed: _logout,
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          );
        },
      ),
    );
  }

  /// Petit bouton rond translucide du bandeau (copier / partager le code).
  Widget _heroAction({
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
  }) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: .18),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 15, color: Colors.white),
        ),
      ),
    );
  }

  Widget _hero(ServerProfile s) {
    return GradientHeader(
      child: Column(
        children: [
          // Photo modifiable — la pastille appareil photo le signale, sinon
          // rien n'indique qu'on peut la changer.
          InkWell(
            borderRadius: BorderRadius.circular(999),
            onTap: _changeAvatar,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Avatar(
                  url: s.avatar,
                  name: s.name,
                  size: 78,
                  ringColor: Colors.white,
                ),
                if (_uploadingAvatar)
                  const Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.black45,
                      ),
                      child: Center(
                        child: SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.4,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                Positioned(
                  right: -2,
                  bottom: -2,
                  child: Container(
                    width: 26,
                    height: 26,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.brand,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                    child: const Icon(
                      Icons.photo_camera,
                      size: 13,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(s.name, style: AppText.h2.copyWith(color: Colors.white)),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .18),
                  borderRadius: BorderRadius.circular(AppRadii.pill),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.badge, size: 14, color: Colors.white),
                    const SizedBox(width: 5),
                    Text(
                      s.srvCode,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
              // Copier le code SRV : l'owner le saisit dans son back-office
              // pour inviter le serveur — autant éviter la faute de frappe.
              const SizedBox(width: 8),
              _heroAction(
                icon: Icons.copy,
                tooltip: 'Copier le code',
                onTap: () async {
                  await Clipboard.setData(ClipboardData(text: s.srvCode));
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Code ${s.srvCode} copié'),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                },
              ),
              const SizedBox(width: 6),
              // Partage (WhatsApp, Facebook, Instagram… via la feuille de
              // partage du téléphone) : le serveur diffuse son code aux
              // restaurants qui recrutent.
              _heroAction(
                icon: Icons.share,
                tooltip: 'Partager mon code',
                onTap: () => Share.share(
                  'Je suis serveur sur Guesto 🍽\n'
                  'Mon code serveur : ${s.srvCode}\n'
                  'Invitez-moi à rejoindre votre équipe depuis votre '
                  'back-office Guesto (Serveurs → Inviter par code).',
                  subject: 'Mon code serveur Guesto — ${s.srvCode}',
                ),
              ),
              if (s.verification == VerificationStatus.verified) ...[
                const SizedBox(width: 8),
                const VerifiedChip(),
              ],
            ],
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.star, size: 18, color: AppColors.star),
              const SizedBox(width: 6),
              Text(
                rating(s.rating),
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                '(${s.reviewCount} avis)',
                style: TextStyle(
                  fontSize: 12.5,
                  color: Colors.white.withValues(alpha: .85),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _establishmentCard(Restaurant r) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: SizedBox(
        width: 150,
        height: 92,
        child: Stack(
          fit: StackFit.expand,
          children: [
            AppImage(r.cover, width: 150, height: 92),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    Colors.black.withValues(alpha: .72),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    r.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    r.city,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w500,
                      color: Colors.white.withValues(alpha: .85),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _menuRow(
    BuildContext context,
    IconData icon,
    String label,
    Color color,
    VoidCallback onTap,
  ) {
    return SurfaceCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.tint(color),
              borderRadius: BorderRadius.circular(AppRadii.sm),
            ),
            child: Icon(icon, size: 20, color: color),
          ),
          const SizedBox(width: 14),
          Expanded(child: Text(label, style: AppText.title)),
          const Icon(Icons.chevron_right, color: AppColors.textMuted),
        ],
      ),
    );
  }
}
