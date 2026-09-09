import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import 'package:app_serveur/data/server_repository.dart';
import 'package:app_serveur/theme/app_colors.dart';

/// LE PASSE-PLAT — scanner la commande affichée sur le téléphone du convive.
///
/// ── Pourquoi ça existe ─────────────────────────────────────────────────────
/// Le cas qui compte n'est pas « le convive n'ose pas envoyer ». C'est **le
/// restaurant coupé du réseau, le convive en 4G** : il charge très bien l'app
/// depuis le cloud et compose sa commande, mais celle-ci ne peut pas atteindre
/// une cuisine hors ligne. L'écran, lui, passe toujours — aucun réseau commun
/// n'est nécessaire entre les deux téléphones.
///
/// ── ⚠️ LES PRIX NE VIENNENT JAMAIS DU QR ──────────────────────────────────
/// Le code ne porte que des références de produits (le slug). Le prix est relu
/// en base par `produitsParSlugs`, avec la même règle d'offre que la saisie
/// manuelle. Un QR forgé ne peut donc pas offrir un plat : au pire il demande
/// des produits réels, que le serveur voit et valide.
///
/// ── Un slug inconnu REFUSE, il ne s'ignore pas ────────────────────────────
/// Menu changé depuis que le convive a chargé la page, produit retiré : le
/// plat manque. On le dit, en le nommant. Une commande amputée d'un plat que
/// personne ne remarque est bien pire qu'une erreur lisible.
class PassePlatScan extends StatefulWidget {
  const PassePlatScan({super.key});

  @override
  State<PassePlatScan> createState() => _PassePlatScanState();
}

class _PassePlatScanState extends State<PassePlatScan> {
  final _controleur = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
    formats: const [BarcodeFormat.qrCode],
  );

  /// Un seul résultat : sans ce verrou, la caméra rend la main dix fois par
  /// seconde et on empile dix écrans de confirmation.
  bool _traite = false;
  String? _erreur;

  @override
  void dispose() {
    _controleur.dispose();
    super.dispose();
  }

  void _lu(BarcodeCapture capture) {
    if (_traite) return;
    final brut = capture.barcodes.firstOrNull?.rawValue;
    if (brut == null || brut.isEmpty) return;

    final commande = CommandeScannee.lire(brut);
    if (commande == null) {
      setState(
        () => _erreur =
            "Ce code n'est pas une commande Guesto. Demandez au convive "
            "d'appuyer sur « Montrer au serveur ».",
      );
      return;
    }

    _traite = true;
    Navigator.of(context).pop(commande);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: const Text('Scanner une commande'),
        actions: [
          IconButton(
            tooltip: 'Lampe',
            icon: const Icon(Icons.flashlight_on_outlined),
            onPressed: () => _controleur.toggleTorch(),
          ),
        ],
      ),
      body: Stack(
        children: [
          MobileScanner(controller: _controleur, onDetect: _lu),

          // Viseur : un cadre suffit. Le vrai point de friction est la lecture
          // à travers une vitre de téléphone sale dans une salle sombre — d'où
          // la lampe, en haut à droite.
          Center(
            child: Container(
              width: 250,
              height: 250,
              decoration: BoxDecoration(
                border: Border.all(color: AppColors.brand, width: 3),
                borderRadius: BorderRadius.circular(22),
              ),
            ),
          ),

          Positioned(
            left: 22,
            right: 22,
            bottom: 34,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_erreur != null)
                  Container(
                    padding: const EdgeInsets.all(14),
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: AppColors.danger,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      _erreur!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        height: 1.4,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                const Text(
                  'Demandez au convive « Montrer au serveur »,\n'
                  'puis visez son écran.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 13.5,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Une ligne telle qu'elle sort du QR — une RÉFÉRENCE, aucun prix.
class LigneScannee {
  final String slug;
  final int qty;

  /// Type et suppléments choisis (« Fraise, + 2 × Nutella »).
  final String options;

  /// Consigne du convive pour ce plat.
  final String consigne;

  const LigneScannee(this.slug, this.qty, this.options, this.consigne);
}

/// La commande décodée. Publique : l'écran de la table la reçoit en retour du
/// scanner, puis résout les slugs avant de confirmer.
class CommandeScannee {
  final String table;
  final String convive;
  final String note;
  final List<LigneScannee> lignes;

  const CommandeScannee(this.table, this.convive, this.note, this.lignes);

  List<String> get slugs => lignes.map((l) => l.slug).toList();

  /// Décode la charge du QR. Renvoie `null` sur tout ce qui n'est pas une
  /// commande Guesto — un QR de Wi-Fi, une URL, un ticket d'un autre système.
  static CommandeScannee? lire(String brut) {
    try {
      final j = jsonDecode(brut);
      if (j is! Map) return null;
      // La version est un CONTRAT : un jour où le format changera, une app
      // serveur ancienne doit refuser proprement plutôt que d'interpréter de
      // travers une commande qu'elle ne comprend plus.
      if (j['v'] != 1) return null;
      final items = j['i'];
      if (items is! List || items.isEmpty) return null;

      final lignes = <LigneScannee>[];
      for (final it in items) {
        if (it is! Map) continue;
        final slug = (it['p'] ?? '').toString().trim();
        if (slug.isEmpty) continue;
        final q = (it['q'] as num?)?.toInt() ?? 1;
        lignes.add(
          LigneScannee(
            slug,
            q < 1 ? 1 : q,
            (it['o'] ?? '').toString(),
            (it['m'] ?? '').toString(),
          ),
        );
      }
      if (lignes.isEmpty) return null;

      return CommandeScannee(
        (j['t'] ?? '').toString(),
        (j['n'] ?? '').toString(),
        (j['c'] ?? '').toString(),
        lignes,
      );
    } catch (_) {
      return null;
    }
  }
}

/// Écran de CONFIRMATION : ce que le serveur voit avant de créer la commande.
///
/// Les prix affichés ici sont ceux relus en base, jamais ceux du QR. C'est cet
/// écran qui rend le passe-plat sûr : le serveur voit exactement ce qui va
/// partir en cuisine, et ce que ça coûte.
class PassePlatConfirmation extends StatelessWidget {
  final CommandeScannee commande;
  final Map<String, MenuItem> resolus;

  const PassePlatConfirmation({
    super.key,
    required this.commande,
    required this.resolus,
  });

  @override
  Widget build(BuildContext context) {
    final connues = commande.lignes
        .where((l) => resolus.containsKey(l.slug))
        .toList();
    final inconnues = commande.lignes
        .where((l) => !resolus.containsKey(l.slug))
        .toList();

    final total = connues.fold<double>(
      0,
      (s, l) => s + (resolus[l.slug]!.price * l.qty),
    );

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(title: const Text('Commande scannée')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        children: [
          if (commande.convive.trim().isNotEmpty || commande.table.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                [
                  if (commande.table.isNotEmpty) commande.table,
                  if (commande.convive.trim().isNotEmpty) commande.convive,
                ].join(' · '),
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),

          // ⚠️ LES PLATS INTROUVABLES, EN PREMIER. Les mettre en bas les aurait
          // fait rater : le serveur valide sans faire défiler.
          if (inconnues.isNotEmpty)
            Container(
              padding: const EdgeInsets.all(14),
              margin: const EdgeInsets.only(bottom: 14),
              decoration: BoxDecoration(
                color: AppColors.tint(AppColors.danger),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.danger, width: 1.4),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${inconnues.length} plat(s) introuvable(s) dans la carte',
                    style: const TextStyle(
                      color: AppColors.danger,
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    '${inconnues.map((l) => l.slug).join(', ')}\n'
                    'Le menu a peut-être changé depuis. Saisissez-les à la '
                    'main, ou prévenez le convive.',
                    style: const TextStyle(
                      color: AppColors.danger,
                      fontSize: 12.5,
                      height: 1.45,
                    ),
                  ),
                ],
              ),
            ),

          for (final l in connues) _ligne(l),

          if (commande.note.trim().isNotEmpty)
            Container(
              padding: const EdgeInsets.all(13),
              margin: const EdgeInsets.only(top: 8),
              decoration: BoxDecoration(
                color: AppColors.tint(AppColors.amber),
                borderRadius: BorderRadius.circular(13),
              ),
              child: Text(
                'Commentaire : ${commande.note}',
                style: const TextStyle(
                  color: AppColors.amber,
                  fontSize: 13.5,
                  height: 1.45,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),

          const SizedBox(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Total',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                '${total.toStringAsFixed(3)} DT',
                style: const TextStyle(
                  color: AppColors.brand,
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'Prix relus dans la carte, pas dans le code scanné.',
            style: TextStyle(color: AppColors.textMuted, fontSize: 11.5),
          ),

          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: FilledButton(
              style: FilledButton.styleFrom(backgroundColor: AppColors.brand),
              onPressed: connues.isEmpty
                  ? null
                  : () => Navigator.of(context).pop(true),
              child: Text(
                connues.isEmpty
                    ? 'Aucun plat exploitable'
                    : 'Créer la commande (${connues.length} plat${connues.length > 1 ? 's' : ''})',
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Annuler'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _ligne(LigneScannee l) {
    final p = resolus[l.slug]!;
    return Container(
      padding: const EdgeInsets.all(12),
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                '${l.qty}×',
                style: const TextStyle(
                  color: AppColors.brand,
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  p.name,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                '${(p.price * l.qty).toStringAsFixed(3)} DT',
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          // SUPPLÉMENTS et CONSIGNE, en évidence : c'est ce qu'il faut
          // préparer, et c'est ce qu'on rate.
          if (l.options.trim().isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6, left: 32),
              child: Text(
                l.options,
                style: const TextStyle(
                  color: AppColors.brand,
                  fontSize: 13.5,
                  height: 1.35,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          if (l.consigne.trim().isNotEmpty)
            Container(
              margin: const EdgeInsets.only(top: 8, left: 32),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: AppColors.tint(AppColors.amber),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                l.consigne,
                style: const TextStyle(
                  color: AppColors.amber,
                  fontSize: 13,
                  height: 1.35,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
