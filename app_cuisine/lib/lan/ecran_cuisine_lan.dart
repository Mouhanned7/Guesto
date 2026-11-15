import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:guesto_lan/guesto_lan.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../theme.dart';

/// Écran de poste en RÉSEAU LOCAL : il lit les bons sur la caisse et lui dit
/// quand une assiette est prête. Aucun compte, aucune connexion Internet :
/// l'écran est appairé à la caisse avec un code, puis à un poste (cuisine, bar…).
class EcranCuisineLan extends StatefulWidget {
  const EcranCuisineLan({super.key});

  @override
  State<EcranCuisineLan> createState() => _EtatCuisineLan();
}

class _EtatCuisineLan extends State<EcranCuisineLan> {
  static const _cleHote = 'cuisine_lan_hote';
  static const _clePort = 'cuisine_lan_port';
  static const _cleJeton = 'cuisine_lan_jeton';
  static const _clePoste = 'cuisine_lan_poste';

  ClientLan? _client;
  String? _posteId;
  List<LanPoste> _postes = const [];
  List<LanBon> _bons = const [];
  String? _erreur;
  Timer? _minuteur;
  StreamSubscription<LanEvenement>? _flux;
  final _sonneur = AudioPlayer();
  bool _charge = false;
  Set<String> _vus = {};

  final _adresse = TextEditingController();
  final _code = TextEditingController();

  @override
  void initState() {
    super.initState();
    _restaurer();
  }

  @override
  void dispose() {
    _minuteur?.cancel();
    _flux?.cancel();
    _sonneur.dispose();
    super.dispose();
  }

  Future<void> _restaurer() async {
    final p = await SharedPreferences.getInstance();
    final hote = p.getString(_cleHote);
    final jeton = p.getString(_cleJeton);
    if (hote != null && jeton != null) {
      _client = ClientLan(hote: hote, port: p.getInt(_clePort) ?? 8787, jeton: jeton);
      _posteId = p.getString(_clePoste);
      await _chargerPostes();
      if (_posteId != null) _demarrer();
    }
    if (mounted) setState(() => _charge = true);
  }

  Future<void> _appairer() async {
    final parts = _adresse.text.trim().split(':');
    if (parts[0].isEmpty) return setState(() => _erreur = "Saisissez l'adresse de la caisse.");
    final port = parts.length > 1 ? int.tryParse(parts[1]) : 8787;
    if (port == null) return setState(() => _erreur = 'Port invalide.');
    try {
      final c = ClientLan(hote: parts[0], port: port);
      await c.appairer(code: _code.text.trim(), nom: 'Écran de poste', genre: 'cuisine');
      final p = await SharedPreferences.getInstance();
      await p.setString(_cleHote, parts[0]);
      await p.setInt(_clePort, port);
      await p.setString(_cleJeton, c.jeton!);
      _client = c;
      await _chargerPostes();
      if (mounted) setState(() => _erreur = null);
    } on ErreurLan catch (e) {
      if (mounted) setState(() => _erreur = e.message);
    }
  }

  Future<void> _chargerPostes() async {
    try {
      final l = await _client!.postes();
      if (mounted) setState(() => _postes = l);
    } on ErreurLan catch (e) {
      if (mounted) setState(() => _erreur = e.message);
    }
  }

  Future<void> _choisirPoste(LanPoste p) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_clePoste, p.id);
    setState(() => _posteId = p.id);
    _demarrer();
  }

  Future<void> _oublier() async {
    final prefs = await SharedPreferences.getInstance();
    for (final k in [_cleHote, _clePort, _cleJeton, _clePoste]) {
      await prefs.remove(k);
    }
    _minuteur?.cancel();
    _flux?.cancel();
    setState(() {
      _client = null;
      _posteId = null;
      _bons = const [];
    });
  }

  void _demarrer() {
    _relire();
    // Les événements préviennent tout de suite ; le minuteur rattrape si le
    // Wi-Fi a coupé la connexion.
    _minuteur?.cancel();
    _minuteur = Timer.periodic(const Duration(seconds: 3), (_) => _relire());
    _flux?.cancel();
    _flux = _client!.evenements().listen((e) {
      if (e.type == 'salle') _relire();
    }, onError: (_) {});
  }

  Future<void> _relire() async {
    final c = _client, p = _posteId;
    if (c == null || p == null) return;
    try {
      final bons = await c.bons(p);
      final ids = {for (final b in bons) for (final l in b.lignes) l.id};
      final nouveaux = ids.difference(_vus);
      if (mounted) {
        setState(() {
          _bons = bons;
          _erreur = null;
        });
      }
      if (nouveaux.isNotEmpty && _vus.isNotEmpty) _sonner();
      _vus = ids;
    } on ErreurLan catch (e) {
      if (mounted) setState(() => _erreur = e.message);
    }
  }

  Future<void> _sonner() async {
    try {
      await _sonneur.stop();
      await _sonneur.play(AssetSource('sounds/commande_a_confirmer.mp3'));
    } catch (_) {
      // Un son raté ne doit jamais interrompre un service.
    }
  }

  Future<void> _pret(LanLigne l) async {
    try {
      await _client!.marquerPret(l.id);
      await _relire();
    } on ErreurLan catch (e) {
      if (mounted) setState(() => _erreur = e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_charge) return const Scaffold(backgroundColor: Cuisine.fond, body: Center(child: CircularProgressIndicator()));
    if (_client == null) return _ecranAppairage();
    if (_posteId == null) return _ecranPoste();
    return Scaffold(
      backgroundColor: Cuisine.fond,
      appBar: AppBar(
        backgroundColor: Cuisine.carte,
        title: Text(_postes.where((p) => p.id == _posteId).map((p) => p.nom).firstOrNull ?? 'Poste', style: const TextStyle(color: Cuisine.texte)),
        actions: [TextButton(onPressed: _oublier, child: const Text('Autre caisse'))],
      ),
      body: Column(
        children: [
          if (_erreur != null) Container(width: double.infinity, color: Cuisine.voile(Cuisine.danger), padding: const EdgeInsets.all(8), child: Text(_erreur!, style: const TextStyle(color: Cuisine.texte))),
          Expanded(
            child: _bons.isEmpty
                ? const Center(child: Text('Rien à préparer', key: Key('cuisine-vide'), style: TextStyle(color: Cuisine.texteAttenue, fontSize: 20)))
                : ListView(
                    padding: const EdgeInsets.all(12),
                    children: [
                      for (final b in _bons)
                        Card(
                          key: Key('bon-${b.commandeId}'),
                          color: Cuisine.carte,
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Table ${b.tableLabel} · n° ${b.numero}', style: const TextStyle(color: Cuisine.marque, fontSize: 20, fontWeight: FontWeight.w900)),
                                const Divider(),
                                for (final l in b.lignes)
                                  Padding(
                                    padding: const EdgeInsets.symmetric(vertical: 6),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text('${l.quantiteEnvoyee - l.quantitePrete} × ${l.nom}', style: const TextStyle(color: Cuisine.texte, fontSize: 22, fontWeight: FontWeight.w800)),
                                              if (l.note != null) Text('➜ ${l.note}', style: const TextStyle(color: Cuisine.alerte, fontSize: 16, fontWeight: FontWeight.w700)),
                                            ],
                                          ),
                                        ),
                                        FilledButton(
                                          key: Key('pret-${l.id}'),
                                          style: FilledButton.styleFrom(backgroundColor: Cuisine.succes, minimumSize: const Size(96, 52)),
                                          onPressed: () => _pret(l),
                                          child: const Text('Prêt'),
                                        ),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _ecranAppairage() => Scaffold(
        backgroundColor: Cuisine.fond,
        appBar: AppBar(backgroundColor: Cuisine.carte, title: const Text('Réseau local', style: TextStyle(color: Cuisine.texte))),
        body: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const Text(
              "Sur la caisse : menu → « Appareils (réseau local) » → « Appairer un appareil ». Cet écran doit être sur le même Wi-Fi.",
              style: TextStyle(color: Cuisine.texteAttenue),
            ),
            const SizedBox(height: 16),
            TextField(key: const Key('cuisine-adresse'), controller: _adresse, style: const TextStyle(color: Cuisine.texte), decoration: const InputDecoration(labelText: 'Adresse de la caisse', hintText: '192.168.1.20:8787')),
            TextField(key: const Key('cuisine-code'), controller: _code, keyboardType: TextInputType.number, maxLength: 6, style: const TextStyle(color: Cuisine.texte), decoration: const InputDecoration(labelText: "Code d'appairage")),
            if (_erreur != null) Text(_erreur!, style: const TextStyle(color: Cuisine.danger)),
            const SizedBox(height: 12),
            FilledButton(key: const Key('cuisine-appairer'), onPressed: _appairer, child: const Text('Appairer')),
          ],
        ),
      );

  Widget _ecranPoste() => Scaffold(
        backgroundColor: Cuisine.fond,
        appBar: AppBar(backgroundColor: Cuisine.carte, title: const Text('Quel poste ?', style: TextStyle(color: Cuisine.texte))),
        body: ListView(
          children: [
            for (final p in _postes)
              ListTile(key: Key('poste-${p.id}'), title: Text(p.nom, style: const TextStyle(color: Cuisine.texte, fontSize: 20)), onTap: () => _choisirPoste(p)),
            if (_postes.isEmpty) const ListTile(title: Text('Aucun poste configuré sur la caisse.', style: TextStyle(color: Cuisine.texteAttenue))),
          ],
        ),
      );
}
