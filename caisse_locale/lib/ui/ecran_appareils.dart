import 'package:flutter/material.dart';

import '../data/base.dart';
import '../data/services.dart';
import '../lan/serveur_lan.dart';
import '../theme/caisse_tokens.dart';
import 'outils.dart';

/// Réseau local : état du serveur, code d'appairage des téléphones et des écrans
/// cuisine, liste des appareils appairés.
class EcranAppareils extends StatefulWidget {
  const EcranAppareils({super.key});

  @override
  State<EcranAppareils> createState() => _EtatAppareils();
}

class _EtatAppareils extends State<EcranAppareils> {
  String? _code;
  List<String> _adresses = const [];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    adressesLocales().then((l) {
      if (mounted) setState(() => _adresses = l);
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = ServicesScope.of(context);
    final actif = s.lan.actif;
    return Scaffold(
      appBar: AppBar(title: const Text('Appareils (réseau local)')),
      body: ListView(
        padding: const EdgeInsets.all(CaisseTokens.espace),
        children: [
          ListTile(
            leading: Icon(actif ? Icons.wifi_tethering : Icons.wifi_off),
            title: Text(actif ? 'Réseau local actif' : 'Réseau local arrêté', key: const Key('lan-etat')),
            subtitle: Text(
              actif
                  ? 'Adresse à saisir sur un appareil : ${_adresses.isEmpty ? '—' : _adresses.map((a) => '$a:${s.lan.portEcoute}').join('  ou  ')}'
                  : 'Le serveur démarre avec la caisse. Vérifiez que le port ${s.lan.port} est libre.',
            ),
            trailing: actif
                ? null
                : FilledButton(
                    key: const Key('lan-demarrer'),
                    onPressed: () => tenter(context, () async {
                      await s.lan.demarrer();
                      if (mounted) setState(() {});
                    }),
                    child: const Text('Démarrer'),
                  ),
          ),
          const Divider(),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: CaisseTokens.espace),
            child: Row(
              children: [
                FilledButton(
                  key: const Key('lan-appairer'),
                  onPressed: () => tenterAvecAutorisation(context, (aut) async {
                    final code = s.appareils.ouvrirAppairage(acteur: aut ?? s.acteur.value);
                    if (mounted) setState(() => _code = code);
                  }),
                  child: const Text('Appairer un appareil'),
                ),
                const SizedBox(width: CaisseTokens.espace),
                if (_code != null)
                  Text(_code!, key: const Key('lan-code'), style: const TextStyle(fontSize: 40, fontWeight: FontWeight.bold, letterSpacing: 6)),
              ],
            ),
          ),
          if (_code != null)
            const Text(
              "Sur le téléphone : App Serveur → « Mode salle hors ligne » → saisissez l'adresse de la caisse et ce code. "
              "Il est valable 10 minutes et ne sert qu'une fois.",
            ),
          const Divider(),
          StreamBuilder<List<Appareil>>(
            stream: s.appareils.suivre(),
            builder: (context, snap) {
              final l = snap.data ?? const <Appareil>[];
              if (l.isEmpty) return const ListTile(title: Text('Aucun appareil appairé'));
              return Column(
                children: [
                  for (final a in l)
                    ListTile(
                      key: Key('appareil-${a.id}'),
                      leading: Icon(a.genre == 'cuisine' ? Icons.soup_kitchen_outlined : Icons.phone_android),
                      title: Text(a.nom),
                      subtitle: Text('${a.genre == 'cuisine' ? 'Écran cuisine' : 'Téléphone serveur'}${a.vuLe == null ? '' : ' · vu ${a.vuLe!.toLocal().toString().substring(0, 16)}'}'),
                      trailing: TextButton(
                        onPressed: () => tenterAvecAutorisation(context, (aut) => s.appareils.revoquer(a.id, acteur: aut ?? s.acteur.value)),
                        child: const Text('Révoquer'),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
