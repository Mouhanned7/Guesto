import 'package:flutter/material.dart';
import 'package:guesto_lan/guesto_lan.dart';

import '../ecran_commandes.dart';
import '../poste.dart';
import '../theme.dart';

/// APPAIRAGE EN RÉSEAU LOCAL — l'écran de poste travaille avec la caisse, sans
/// Internet.
///
/// Il ne fait QUE l'appairage : une fois la caisse et le poste choisis, c'est
/// l'écran des commandes habituel qui s'ouvre — mêmes cartes, mêmes boutons,
/// même historique qu'en ligne. Le mode local n'a pas d'écran à lui, donc pas
/// une fonction de moins.
class EcranCuisineLan extends StatefulWidget {
  const EcranCuisineLan({super.key});

  @override
  State<EcranCuisineLan> createState() => _EtatCuisineLan();
}

class _EtatCuisineLan extends State<EcranCuisineLan> {
  final _adresse = TextEditingController();
  final _code = TextEditingController();
  final _nom = TextEditingController(text: 'Écran cuisine');

  List<CaisseTrouvee> _trouvees = const [];
  bool _recherche = false;
  bool _envoi = false;
  String? _erreur;

  /// Après l'appairage : les postes de la caisse, à choisir.
  List<LanPoste>? _postes;

  @override
  void initState() {
    super.initState();
    _chercher();
  }

  @override
  void dispose() {
    _adresse.dispose();
    _code.dispose();
    _nom.dispose();
    super.dispose();
  }

  Future<void> _chercher() async {
    setState(() => _recherche = true);
    try {
      final l = await Decouverte.chercher();
      if (!mounted) return;
      setState(() {
        _trouvees = l;
        if (l.length == 1 && _adresse.text.isEmpty) {
          _adresse.text = '${l.first.hote}:${l.first.port}';
        }
      });
    } catch (_) {
      // Pas de diffusion possible (réseau isolé) : on saisit l'adresse à la main.
    } finally {
      if (mounted) setState(() => _recherche = false);
    }
  }

  Future<void> _appairer() async {
    final parts = _adresse.text.trim().split(':');
    if (parts[0].isEmpty) {
      return setState(() => _erreur = "Saisissez l'adresse de la caisse.");
    }
    final port = parts.length > 1 ? int.tryParse(parts[1]) : 8787;
    if (port == null) return setState(() => _erreur = 'Port invalide.');
    if (_code.text.trim().length != 6) {
      return setState(() => _erreur = 'Le code compte six chiffres.');
    }
    setState(() {
      _envoi = true;
      _erreur = null;
    });
    try {
      final postes = await Poste.instance.appairerLocal(
        hote: parts[0],
        port: port,
        code: _code.text,
        nom: _nom.text.trim().isEmpty ? 'Écran cuisine' : _nom.text.trim(),
      );
      if (!mounted) return;
      if (postes.length == 1) return await _choisir(postes.first);
      setState(() => _postes = postes);
    } on ErreurLan catch (e) {
      if (mounted) setState(() => _erreur = e.message);
    } finally {
      if (mounted) setState(() => _envoi = false);
    }
  }

  Future<void> _choisir(LanPoste p) async {
    await Poste.instance.choisirPosteLocal(p);
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const EcranCommandes()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Cuisine.fond,
      appBar: AppBar(
        backgroundColor: Cuisine.fond,
        foregroundColor: Cuisine.texte,
        elevation: 0,
        title: const Text('Réseau local'),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: ListView(
              padding: const EdgeInsets.all(28),
              children: _postes == null ? _formulaire() : _choixPoste(),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _formulaire() => [
    const Icon(Icons.wifi_tethering, size: 56, color: Cuisine.marque),
    const SizedBox(height: 18),
    const Text(
      'Écran de poste sans Internet',
      textAlign: TextAlign.center,
      style: TextStyle(
        color: Cuisine.texte,
        fontSize: 24,
        fontWeight: FontWeight.w900,
      ),
    ),
    const SizedBox(height: 10),
    const Text(
      'Sur la caisse : menu → « Appareils (réseau local) » → « Appairer un '
      'appareil ». Cet écran doit être sur le même Wi-Fi que la caisse.',
      textAlign: TextAlign.center,
      style: TextStyle(
        color: Cuisine.texteAttenue,
        fontSize: 14.5,
        height: 1.5,
      ),
    ),
    const SizedBox(height: 24),
    Row(
      children: [
        Expanded(
          child: Text(
            _recherche
                ? 'Recherche de la caisse…'
                : (_trouvees.isEmpty
                      ? 'Aucune caisse trouvée'
                      : 'Caisses trouvées'),
            style: const TextStyle(color: Cuisine.texte, fontSize: 15),
          ),
        ),
        TextButton(
          key: const Key('cuisine-chercher'),
          onPressed: _recherche ? null : _chercher,
          child: const Text(
            'Chercher',
            style: TextStyle(color: Cuisine.marque),
          ),
        ),
      ],
    ),
    for (final c in _trouvees)
      Card(
        color: Cuisine.carte,
        child: ListTile(
          leading: const Icon(Icons.point_of_sale, color: Cuisine.marque),
          title: Text(
            c.restaurant,
            style: const TextStyle(color: Cuisine.texte),
          ),
          subtitle: Text(
            '${c.hote}:${c.port}',
            style: const TextStyle(color: Cuisine.texteAttenue),
          ),
          onTap: () => setState(() => _adresse.text = '${c.hote}:${c.port}'),
        ),
      ),
    const SizedBox(height: 12),
    _champ(_adresse, 'Adresse de la caisse', '192.168.1.20:8787'),
    const SizedBox(height: 14),
    _champ(
      _code,
      "Code d'appairage (6 chiffres)",
      '',
      clavier: TextInputType.number,
      longueur: 6,
    ),
    const SizedBox(height: 14),
    _champ(_nom, 'Nom de cet écran', 'Écran cuisine'),
    if (_erreur != null) ...[
      const SizedBox(height: 14),
      Text(
        _erreur!,
        key: const Key('cuisine-erreur'),
        style: const TextStyle(color: Cuisine.danger, fontSize: 14.5),
      ),
    ],
    const SizedBox(height: 22),
    SizedBox(
      height: 58,
      child: FilledButton(
        key: const Key('cuisine-appairer'),
        style: FilledButton.styleFrom(
          backgroundColor: Cuisine.marque,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
        ),
        onPressed: _envoi ? null : _appairer,
        child: _envoi
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: Colors.white,
                ),
              )
            : const Text('Appairer'),
      ),
    ),
  ];

  List<Widget> _choixPoste() => [
    const Text(
      'Quel poste est cet écran ?',
      textAlign: TextAlign.center,
      style: TextStyle(
        color: Cuisine.texte,
        fontSize: 22,
        fontWeight: FontWeight.w900,
      ),
    ),
    const SizedBox(height: 18),
    for (final p in _postes!)
      Card(
        color: Cuisine.carte,
        child: ListTile(
          key: Key('poste-${p.id}'),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 8,
          ),
          title: Text(
            p.nom,
            style: const TextStyle(color: Cuisine.texte, fontSize: 20),
          ),
          trailing: const Icon(
            Icons.chevron_right,
            color: Cuisine.texteAttenue,
          ),
          onTap: () => _choisir(p),
        ),
      ),
    if (_postes!.isEmpty)
      const Text(
        'Aucun poste configuré sur la caisse (Gestion → Postes).',
        textAlign: TextAlign.center,
        style: TextStyle(color: Cuisine.texteAttenue),
      ),
  ];

  Widget _champ(
    TextEditingController c,
    String libelle,
    String exemple, {
    TextInputType? clavier,
    int? longueur,
  }) => TextField(
    controller: c,
    keyboardType: clavier,
    maxLength: longueur,
    style: const TextStyle(color: Cuisine.texte, fontSize: 18),
    decoration: InputDecoration(
      labelText: libelle,
      hintText: exemple.isEmpty ? null : exemple,
      labelStyle: const TextStyle(color: Cuisine.texteAttenue),
      hintStyle: TextStyle(color: Cuisine.voile(Cuisine.texteAttenue, .4)),
      filled: true,
      fillColor: Cuisine.carte,
      counterStyle: const TextStyle(color: Cuisine.texteAttenue),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
    ),
  );
}
