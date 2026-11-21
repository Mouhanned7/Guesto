import 'dart:async';

import 'package:flutter/material.dart';
import 'package:guesto_lan/guesto_lan.dart';

import '../data/server_repository.dart';
import '../navigation/main_shell.dart';
import 'lan_session.dart';

/// Mode « salle hors ligne » : le téléphone parle à la caisse sur le Wi-Fi du
/// restaurant. Deux étapes : appairage (une fois), puis code PIN — et ce sont
/// ensuite les ÉCRANS HABITUELS de l'application (plan de salle, commandes,
/// menu, notifications, stats, profil) qui s'ouvrent, branchés sur la caisse.
/// Le mode hors ligne n'a donc pas une fonction de moins.
class EcranLan extends StatefulWidget {
  const EcranLan({super.key});

  @override
  State<EcranLan> createState() => _EtatEcranLan();
}

class _EtatEcranLan extends State<EcranLan> {
  final _session = LanSession.instance;
  bool _charge = false;

  @override
  void initState() {
    super.initState();
    _session.charger().then((_) {
      if (mounted) setState(() => _charge = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_charge) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (!_session.appaire) {
      return _Appairage(onFini: () => setState(() {}));
    }
    if (!_session.connecte) {
      return _Pin(
        onFini: () => setState(() {}),
        onOublier: () async {
          await _session.oublier();
          if (mounted) setState(() {});
        },
      );
    }
    // Connecté (PIN) : on bascule la source de données sur la caisse et on
    // ouvre l'application normale.
    WidgetsBinding.instance.addPostFrameCallback((_) => _ouvrirSalle());
    return const Scaffold(body: Center(child: CircularProgressIndicator()));
  }

  bool _ouverte = false;

  void _ouvrirSalle() {
    if (_ouverte || !mounted) return;
    _ouverte = true;
    ServerRepo.utiliser(
      DepotLan(
        client: _session.client!,
        acteur: _session.acteur!,
        nomRestaurant: _session.restaurant,
      ),
    );
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const MainShell()),
      (_) => false,
    );
  }
}

// ── Appairage ───────────────────────────────────────────────────────────────

class _Appairage extends StatefulWidget {
  const _Appairage({required this.onFini});
  final VoidCallback onFini;

  @override
  State<_Appairage> createState() => _EtatAppairage();
}

class _EtatAppairage extends State<_Appairage> {
  final _adresse = TextEditingController();
  final _code = TextEditingController();
  final _nom = TextEditingController(text: 'Téléphone serveur');
  List<CaisseTrouvee> _trouvees = const [];
  bool _recherche = false;
  bool _occupe = false;
  String? _erreur;

  @override
  void initState() {
    super.initState();
    _chercher();
  }

  Future<void> _chercher() async {
    setState(() => _recherche = true);
    try {
      final l = await Decouverte.chercher();
      if (mounted) setState(() => _trouvees = l);
    } catch (_) {
      // Pas de diffusion possible (réseau isolé) : la saisie manuelle suffit.
    } finally {
      if (mounted) setState(() => _recherche = false);
    }
  }

  Future<void> _appairer() async {
    final saisie = _adresse.text.trim();
    if (saisie.isEmpty) {
      return setState(() => _erreur = "Saisissez l'adresse de la caisse.");
    }
    final parts = saisie.split(':');
    final port = parts.length > 1 ? int.tryParse(parts[1]) : 8787;
    if (port == null) return setState(() => _erreur = 'Port invalide.');
    setState(() {
      _occupe = true;
      _erreur = null;
    });
    try {
      await LanSession.instance.appairer(
        hote: parts[0],
        port: port,
        code: _code.text.trim(),
        nom: _nom.text.trim(),
      );
      widget.onFini();
    } on ErreurLan catch (e) {
      if (mounted) setState(() => _erreur = e.message);
    } finally {
      if (mounted) setState(() => _occupe = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mode salle hors ligne')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            "Sur la caisse : menu → « Appareils (réseau local) » → « Appairer un appareil ». "
            "Le téléphone doit être sur le même Wi-Fi que la caisse.",
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Text(
                _recherche
                    ? 'Recherche de la caisse…'
                    : (_trouvees.isEmpty
                          ? 'Aucune caisse trouvée'
                          : 'Caisses trouvées'),
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const Spacer(),
              TextButton(
                onPressed: _recherche ? null : _chercher,
                child: const Text('Chercher'),
              ),
            ],
          ),
          for (final c in _trouvees)
            ListTile(
              key: Key('caisse-${c.hote}'),
              leading: const Icon(Icons.point_of_sale),
              title: Text(c.restaurant),
              subtitle: Text('${c.hote}:${c.port}'),
              onTap: () =>
                  setState(() => _adresse.text = '${c.hote}:${c.port}'),
            ),
          const SizedBox(height: 8),
          TextField(
            key: const Key('lan-adresse'),
            controller: _adresse,
            keyboardType: TextInputType.url,
            decoration: const InputDecoration(
              labelText: 'Adresse de la caisse',
              hintText: '192.168.1.20:8787',
            ),
          ),
          TextField(
            key: const Key('lan-code'),
            controller: _code,
            keyboardType: TextInputType.number,
            maxLength: 6,
            decoration: const InputDecoration(
              labelText: "Code d'appairage (6 chiffres)",
            ),
          ),
          TextField(
            key: const Key('lan-nom'),
            controller: _nom,
            decoration: const InputDecoration(labelText: 'Nom de cet appareil'),
          ),
          if (_erreur != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                _erreur!,
                key: const Key('lan-erreur'),
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          const SizedBox(height: 16),
          FilledButton(
            key: const Key('lan-appairer'),
            onPressed: _occupe ? null : _appairer,
            child: Text(_occupe ? 'Appairage…' : 'Appairer'),
          ),
        ],
      ),
    );
  }
}

// ── PIN ─────────────────────────────────────────────────────────────────────

class _Pin extends StatefulWidget {
  const _Pin({required this.onFini, required this.onOublier});
  final VoidCallback onFini;
  final VoidCallback onOublier;

  @override
  State<_Pin> createState() => _EtatPin();
}

class _EtatPin extends State<_Pin> {
  String _saisie = '';
  String? _erreur;
  bool _occupe = false;

  Future<void> _touche(String c) async {
    if (_occupe || _saisie.length >= 4) return;
    setState(() {
      _saisie += c;
      _erreur = null;
    });
    if (_saisie.length < 4) return;
    setState(() => _occupe = true);
    try {
      await LanSession.instance.connexionPin(_saisie);
      widget.onFini();
    } on ErreurLan catch (e) {
      if (!mounted) return;
      setState(() {
        _saisie = '';
        _erreur = e.message;
      });
      if (e.nonAutorise && e.message.contains('appairé')) widget.onOublier();
    } finally {
      if (mounted) setState(() => _occupe = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final resto = LanSession.instance.restaurant;
    return Scaffold(
      appBar: AppBar(
        title: Text(resto.isEmpty ? 'Salle hors ligne' : resto),
        actions: [
          TextButton(
            onPressed: widget.onOublier,
            child: const Text('Autre caisse'),
          ),
        ],
      ),
      body: Center(
        child: SingleChildScrollView(
          child: Column(
            children: [
              const Text('Votre code'),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < 4; i++)
                    Padding(
                      padding: const EdgeInsets.all(6),
                      child: Icon(
                        i < _saisie.length
                            ? Icons.circle
                            : Icons.circle_outlined,
                      ),
                    ),
                ],
              ),
              SizedBox(
                height: 28,
                child: _erreur == null
                    ? null
                    : Text(
                        _erreur!,
                        key: const Key('lan-pin-erreur'),
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
              ),
              for (final ligne in const [
                ['1', '2', '3'],
                ['4', '5', '6'],
                ['7', '8', '9'],
                ['', '0', '<'],
              ])
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final c in ligne)
                      Padding(
                        padding: const EdgeInsets.all(6),
                        child: SizedBox(
                          width: 76,
                          height: 64,
                          child: c.isEmpty
                              ? null
                              : OutlinedButton(
                                  key: Key('lan-touche-$c'),
                                  onPressed: c == '<'
                                      ? () => setState(
                                          () => _saisie = _saisie.isEmpty
                                              ? ''
                                              : _saisie.substring(
                                                  0,
                                                  _saisie.length - 1,
                                                ),
                                        )
                                      : () => _touche(c),
                                  child: Text(
                                    c,
                                    style: Theme.of(
                                      context,
                                    ).textTheme.titleLarge,
                                  ),
                                ),
                        ),
                      ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}
