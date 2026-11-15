import 'dart:async';

import 'package:flutter/material.dart';
import 'package:guesto_lan/guesto_lan.dart';

import '../data/notification_sounds.dart';
import 'ecran_lan_commande.dart';
import 'lan_session.dart';

/// Mode « salle hors ligne » : le téléphone parle à la caisse sur le Wi-Fi du
/// restaurant. Trois étapes : appairage (une fois), code PIN, plan de salle.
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
    if (!_charge) return const Scaffold(body: Center(child: CircularProgressIndicator()));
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
    return _Salle(onDeconnexion: () async {
      await _session.deconnecter();
      if (mounted) setState(() {});
    });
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
    if (saisie.isEmpty) return setState(() => _erreur = "Saisissez l'adresse de la caisse.");
    final parts = saisie.split(':');
    final port = parts.length > 1 ? int.tryParse(parts[1]) : 8787;
    if (port == null) return setState(() => _erreur = 'Port invalide.');
    setState(() {
      _occupe = true;
      _erreur = null;
    });
    try {
      await LanSession.instance.appairer(hote: parts[0], port: port, code: _code.text.trim(), nom: _nom.text.trim());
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
              Text(_recherche ? 'Recherche de la caisse…' : (_trouvees.isEmpty ? 'Aucune caisse trouvée' : 'Caisses trouvées'), style: Theme.of(context).textTheme.titleSmall),
              const Spacer(),
              TextButton(onPressed: _recherche ? null : _chercher, child: const Text('Chercher')),
            ],
          ),
          for (final c in _trouvees)
            ListTile(
              key: Key('caisse-${c.hote}'),
              leading: const Icon(Icons.point_of_sale),
              title: Text(c.restaurant),
              subtitle: Text('${c.hote}:${c.port}'),
              onTap: () => setState(() => _adresse.text = '${c.hote}:${c.port}'),
            ),
          const SizedBox(height: 8),
          TextField(key: const Key('lan-adresse'), controller: _adresse, keyboardType: TextInputType.url, decoration: const InputDecoration(labelText: 'Adresse de la caisse', hintText: '192.168.1.20:8787')),
          TextField(key: const Key('lan-code'), controller: _code, keyboardType: TextInputType.number, maxLength: 6, decoration: const InputDecoration(labelText: "Code d'appairage (6 chiffres)")),
          TextField(key: const Key('lan-nom'), controller: _nom, decoration: const InputDecoration(labelText: 'Nom de cet appareil')),
          if (_erreur != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(_erreur!, key: const Key('lan-erreur'), style: TextStyle(color: Theme.of(context).colorScheme.error))),
          const SizedBox(height: 16),
          FilledButton(key: const Key('lan-appairer'), onPressed: _occupe ? null : _appairer, child: Text(_occupe ? 'Appairage…' : 'Appairer')),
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
        actions: [TextButton(onPressed: widget.onOublier, child: const Text('Autre caisse'))],
      ),
      body: Center(
        child: SingleChildScrollView(
          child: Column(
            children: [
              const Text('Votre code'),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [for (var i = 0; i < 4; i++) Padding(padding: const EdgeInsets.all(6), child: Icon(i < _saisie.length ? Icons.circle : Icons.circle_outlined))],
              ),
              SizedBox(height: 28, child: _erreur == null ? null : Text(_erreur!, key: const Key('lan-pin-erreur'), style: TextStyle(color: Theme.of(context).colorScheme.error))),
              for (final ligne in const [['1', '2', '3'], ['4', '5', '6'], ['7', '8', '9'], ['', '0', '<']])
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
                                      ? () => setState(() => _saisie = _saisie.isEmpty ? '' : _saisie.substring(0, _saisie.length - 1))
                                      : () => _touche(c),
                                  child: Text(c, style: Theme.of(context).textTheme.titleLarge),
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

// ── Plan de salle ───────────────────────────────────────────────────────────

class _Salle extends StatefulWidget {
  const _Salle({required this.onDeconnexion});
  final VoidCallback onDeconnexion;

  @override
  State<_Salle> createState() => _EtatSalle();
}

class _EtatSalle extends State<_Salle> {
  final _s = LanSession.instance;
  List<LanTable> _tables = const [];
  String? _erreur;
  StreamSubscription<LanEvenement>? _flux;
  Timer? _reconnexion;

  @override
  void initState() {
    super.initState();
    _recharger();
    _ecouter();
  }

  @override
  void dispose() {
    _reconnexion?.cancel();
    _flux?.cancel();
    super.dispose();
  }

  void _ecouter() {
    _flux?.cancel();
    _flux = _s.client!.evenements().listen(
      (e) {
        if (!mounted) return;
        if (e.type == 'salle') _recharger();
        if (e.type == 'notification') {
          _jouer(e.son);
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text('${e.titre ?? ''} — ${e.corps ?? ''}')));
        }
      },
      onError: (_) => _planifierReconnexion(),
      onDone: _planifierReconnexion,
    );
  }

  /// La connexion tombe (Wi-Fi, caisse redémarrée) : on retente toutes les 3 s.
  void _planifierReconnexion() {
    if (!mounted) return;
    _reconnexion?.cancel();
    _reconnexion = Timer(const Duration(seconds: 3), () {
      if (mounted) {
        _ecouter();
        _recharger();
      }
    });
  }

  void _jouer(String? son) {
    final s = switch (son) {
      'pret' => NotifSound.pret,
      'appel_paiement' => NotifSound.paiement,
      'commande_a_confirmer' => NotifSound.nouvelleCommande,
      'message' => NotifSound.message,
      _ => NotifSound.info,
    };
    NotificationSounds.play(s);
  }

  Future<void> _recharger() async {
    try {
      final t = await _s.client!.salle();
      if (mounted) {
        setState(() {
          _tables = t;
          _erreur = null;
        });
      }
    } on ErreurLan catch (e) {
      if (!mounted) return;
      if (e.nonAutorise) return widget.onDeconnexion();
      setState(() => _erreur = e.message);
    }
  }

  Future<void> _ouvrir(LanTable t) async {
    try {
      final c = await _s.client!.ouvrirCommande(t.id);
      if (!mounted) return;
      await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => EcranLanCommande(commandeId: c.id)));
      _recharger();
    } on ErreurLan catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: Text('${_s.restaurant} · ${_s.acteur?.nom ?? ''}'),
        actions: [IconButton(key: const Key('lan-quitter'), icon: const Icon(Icons.lock_outline), onPressed: widget.onDeconnexion)],
      ),
      body: Column(
        children: [
          if (_erreur != null) Container(width: double.infinity, color: scheme.errorContainer, padding: const EdgeInsets.all(8), child: Text(_erreur!)),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _recharger,
              child: GridView.extent(
                padding: const EdgeInsets.all(12),
                maxCrossAxisExtent: 160,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                children: [
                  for (final t in _tables)
                    InkWell(
                      key: Key('lan-table-${t.id}'),
                      borderRadius: BorderRadius.circular(14),
                      onTap: () => _ouvrir(t),
                      child: Container(
                        decoration: BoxDecoration(color: t.occupee ? scheme.primaryContainer : scheme.surfaceContainerHighest, borderRadius: BorderRadius.circular(14)),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(t.label, style: Theme.of(context).textTheme.titleLarge),
                            Text(t.occupee ? dtLan(t.total ?? 0) : 'Libre'),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
