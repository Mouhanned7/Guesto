import 'package:flutter/material.dart';
import 'package:guesto_core/guesto_core.dart';

import '../data/services.dart';
import '../sync/cloud_api.dart';
import '../sync/liaison_cloud.dart';
import '../sync/moteur_sync.dart';
import '../theme/caisse_tokens.dart';

/// Rattache la caisse à un restaurant du cloud. Le mot de passe sert une seule
/// fois à ouvrir la session ; il n'est pas conservé.
Future<void> ouvrirLiaison(BuildContext context) => showDialog<void>(
  context: context,
  builder: (_) => const _DialogueLiaison(),
);

class _DialogueLiaison extends StatefulWidget {
  const _DialogueLiaison();

  @override
  State<_DialogueLiaison> createState() => _EtatDialogueLiaison();
}

class _EtatDialogueLiaison extends State<_DialogueLiaison> {
  final _url = TextEditingController(
    text: const String.fromEnvironment('SUPABASE_URL'),
  );
  final _cle = TextEditingController(
    text: const String.fromEnvironment('SUPABASE_ANON_KEY'),
  );
  final _email = TextEditingController();
  final _mdp = TextEditingController();
  List<RestaurantCloud>? _restaurants;
  String? _erreur;
  bool _occupe = false;

  Future<void> _connecter() async {
    final s = ServicesScope.of(context);
    setState(() {
      _occupe = true;
      _erreur = null;
    });
    try {
      final r = await s.liaison.connecter(
        url: _url.text.trim(),
        clePublique: _cle.text.trim(),
        email: _email.text.trim(),
        motDePasse: _mdp.text,
      );
      if (!mounted) return;
      setState(() => _restaurants = r);
    } on ErreurCloud catch (e) {
      if (mounted) setState(() => _erreur = e.message);
    } on ErreurReseau catch (e) {
      if (mounted) setState(() => _erreur = 'Réseau : ${e.message}');
    } finally {
      if (mounted) setState(() => _occupe = false);
    }
  }

  Future<void> _lier(RestaurantCloud r) async {
    final s = ServicesScope.of(context);
    setState(() => _occupe = true);
    try {
      await s.moteur.lier(r.id);
      await s.moteur.synchroniser(config: true);
      if (mounted) Navigator.pop(context);
    } on RegleCaisseException catch (e) {
      if (mounted) setState(() => _erreur = e.message);
    } finally {
      if (mounted) setState(() => _occupe = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final liste = _restaurants;
    return AlertDialog(
      title: const Text('Liaison au cloud'),
      content: SizedBox(
        width: 460,
        child: liste == null
            ? Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    key: const Key('liaison-url'),
                    controller: _url,
                    decoration: const InputDecoration(
                      labelText: 'Adresse Supabase',
                    ),
                  ),
                  TextField(
                    key: const Key('liaison-cle'),
                    controller: _cle,
                    decoration: const InputDecoration(
                      labelText: 'Clé publique',
                    ),
                  ),
                  TextField(
                    key: const Key('liaison-email'),
                    controller: _email,
                    decoration: const InputDecoration(
                      labelText: 'E-mail du responsable',
                    ),
                  ),
                  TextField(
                    key: const Key('liaison-mdp'),
                    controller: _mdp,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'Mot de passe (non conservé)',
                    ),
                  ),
                  if (_erreur != null)
                    Padding(
                      padding: const EdgeInsets.only(top: CaisseTokens.espace),
                      child: Text(
                        _erreur!,
                        key: const Key('liaison-erreur'),
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                ],
              )
            : Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Quel restaurant cette caisse sert-elle ?'),
                  const SizedBox(height: CaisseTokens.espace),
                  if (liste.isEmpty)
                    const Text('Aucun restaurant dont vous êtes responsable.'),
                  for (final r in liste)
                    ListTile(
                      title: Text(r.nom),
                      onTap: _occupe ? null : () => _lier(r),
                    ),
                  if (_erreur != null)
                    Text(
                      _erreur!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                ],
              ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Fermer'),
        ),
        if (liste == null)
          FilledButton(
            key: const Key('liaison-connecter'),
            onPressed: _occupe ? null : _connecter,
            child: const Text('Se connecter'),
          ),
      ],
    );
  }
}

/// Pastille d'état de la synchronisation, au pied de la barre latérale.
class PastilleSync extends StatelessWidget {
  const PastilleSync({super.key});

  @override
  Widget build(BuildContext context) {
    final s = ServicesScope.of(context);
    return ValueListenableBuilder<EtatSync>(
      valueListenable: s.moteur.etat,
      builder: (context, e, _) {
        if (!e.lie) return const SizedBox.shrink();
        final (icone, texte, couleur) = switch (e) {
          EtatSync(enLigne: false) => (
            Icons.cloud_off,
            e.enAttente > 0
                ? 'Hors ligne · ${e.enAttente} en attente'
                : 'Hors ligne',
            Theme.of(context).colorScheme.error,
          ),
          EtatSync(derniereErreur: != null) => (
            Icons.cloud_off_outlined,
            '${e.enAttente} en attente · erreur',
            CaisseTokens.attention,
          ),
          EtatSync(enAttente: > 0) => (
            Icons.cloud_upload_outlined,
            '${e.enAttente} à envoyer',
            CaisseTokens.attention,
          ),
          _ => (Icons.cloud_done_outlined, 'À jour', CaisseTokens.succes),
        };
        return Tooltip(
          message: e.derniereErreur ?? texte,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icone, color: couleur, size: 18),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    texte,
                    key: const Key('etat-sync'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: couleur,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
