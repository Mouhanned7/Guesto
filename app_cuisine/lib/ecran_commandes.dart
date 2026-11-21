import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'dialogue_maj.dart';
import 'ecran_appairage.dart';
import 'poste.dart';
import 'theme.dart';

/// L'ÉCRAN DE POSTE — il remplace le ticket papier.
///
/// C'est la contrainte qui décide de tout : un ticket se lit **en diagonale, à
/// un mètre, les mains occupées**, et **il se raye ligne par ligne**.
///
///   · **UNE CARTE PAR ASSIETTE**, avec son propre bouton. Une commande de six
///     plats ne se termine pas d'un coup : on sort l'entrée, puis le plat.
///   · **Deux assiettes du même plat restent séparées** — l'une « sans
///     oignons », l'autre non : les confondre ferait rayer la mauvaise.
///   · **Le PLAT est le plus gros élément**, pas la table. Le cuisinier cherche
///     ce qu'il doit préparer ; la table ne sert qu'au moment de dresser.
///   · **Une photo par carte** : on reconnaît une assiette avant d'avoir lu son
///     nom.
///
/// ── Téléphone et TABLETTE ne sont pas le même poste ────────────────────────
/// Sur un téléphone tenu en main, on lit à 30 cm et l'écran est étroit : le
/// bouton occupe toute la largeur, sous le plat.
///
/// Sur une tablette fixée au passe, on lit à un mètre et il reste de la place à
/// droite. Deux choses changent :
///   · **tout grossit de moitié** (`_echelleTablette`) — c'est la distance de
///     lecture qui l'impose, pas le goût ;
///   · **le bouton passe à droite, sur 30 % de la largeur**, les détails
///     gardant les 70 % restants. Il monte alors sur toute la hauteur de la
///     carte : une cible qu'on vise sans regarder, et qui ne pousse plus le
///     plat suivant hors de l'écran.
///
/// ── Scrutation, pas temps réel ─────────────────────────────────────────────
/// Le code d'appairage n'est pas une session Supabase : on ne peut pas
/// s'abonner à `postgres_changes`. On relit toutes les 3 secondes — sur un
/// écran qui ne fait que ça, c'est indiscernable du temps réel, et infiniment
/// plus simple à dépanner.
class EcranCommandes extends StatefulWidget {
  const EcranCommandes({super.key});

  @override
  State<EcranCommandes> createState() => _EcranCommandesState();
}

/// Au-delà de cette largeur, on est sur une tablette de passe et non dans une
/// main. C'est l'heuristique standard de Flutter, et elle vaut aussi pour un
/// téléphone tenu à l'horizontale — ce qui est exactement le bon comportement.
const double _seuilTablette = 600;

/// « Chaque case +50 % ». Un seul facteur pour tout l'écran : tailles de
/// police, marges, photo, boutons. Le poser une fois évite qu'un élément reste
/// à sa taille de téléphone au milieu d'une carte agrandie.
const double _echelleTablette = 1.5;

class _EcranCommandesState extends State<EcranCommandes> {
  List<LignePoste> _lignes = const [];
  Timer? _minuteur;
  bool _premierChargement = true;
  String? _erreur;

  /// `false` = à préparer · `true` = terminées aujourd'hui.
  bool _historique = false;

  /// Filtre libre : nom de plat, surtout — les deux autres filtres couvrent
  /// mieux la table et la commande.
  String _filtre = '';
  final _champFiltre = TextEditingController();

  /// Table choisie dans la liste, ou `null` = toutes.
  String? _table;

  /// Commande choisie dans la liste, ou `null` = toutes.
  int? _commande;

  /// Assiettes déjà vues : une NOUVELLE doit s'annoncer au son.
  final Set<String> _vues = {};

  /// LE JINGLE DE LA CHARTE, pas un bip système.
  ///
  /// `commande_a_confirmer.mp3` est déjà ce que la salle et la caisse
  /// entendent quand du travail arrive : une salle où les trois écrans disent
  /// la même chose s'apprend en un service. `SystemSound.play` donnait un son
  /// différent sur chaque tablette, et parfois aucun.
  ///
  /// Le lecteur est gardé pour toute la vie de l'écran : en recréer un à
  /// chaque commande laisserait des ressources audio ouvertes derrière soi.
  final _sonneur = AudioPlayer();

  Future<void> _sonner() async {
    try {
      // `stop` d'abord : deux commandes à trois secondes d'écart ne doivent
      // pas se superposer en un bruit indistinct.
      await _sonneur.stop();
      await _sonneur.play(AssetSource('sounds/commande_a_confirmer.mp3'));
    } catch (_) {
      // Volume coupé, sortie audio occupée, fichier absent : le vibreur reste,
      // et l'écran affiche la commande de toute façon. Un son raté ne doit
      // jamais interrompre un service.
    }
  }

  @override
  void initState() {
    super.initState();
    _relire();
    _minuteur = Timer.periodic(const Duration(seconds: 3), (_) => _relire());

    // MISE A JOUR : au demarrage, et seulement la. Une boite qui s ouvre en
    // plein coup de feu par-dessus les commandes est une boite qu on ferme
    // sans lire. Le passe redemarre la tablette au moins une fois par jour.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) proposerMaj(context);
    });
  }

  @override
  void dispose() {
    _minuteur?.cancel();
    _champFiltre.dispose();
    _sonneur.dispose();
    super.dispose();
  }

  Future<void> _relire() async {
    try {
      final liste = await Poste.instance.lignes(faites: _historique);
      if (!mounted) return;

      // Une assiette qu'on n'avait pas : on la signale. Pas au premier
      // chargement — sinon l'écran sonnerait dix fois en s'allumant — et
      // jamais en mode historique, où « nouveau » ne veut rien dire.
      final nouvelles = liste.where((l) => !_vues.contains(l.cle));
      if (!_premierChargement && !_historique && nouvelles.isNotEmpty) {
        unawaited(_sonner());
        HapticFeedback.heavyImpact();
      }
      _vues
        ..clear()
        ..addAll(liste.map((l) => l.cle));

      setState(() {
        _lignes = liste;
        _erreur = null;
        _premierChargement = false;

        // LE FILTRE NE DOIT PAS SURVIVRE À SON OBJET. La table 7 est
        // encaissée, sa commande disparaît — et sans ceci l'écran resterait
        // vide, filtré sur une table qui n'existe plus, pendant que la cuisine
        // se demande pourquoi plus rien n'arrive.
        if (_table != null && !liste.any((l) => l.table == _table)) {
          _table = null;
        }
        if (_commande != null && !liste.any((l) => l.numero == _commande)) {
          _commande = null;
        }
      });
    } catch (e) {
      if (!mounted) return;
      // Réseau coupé : on GARDE à l'écran ce qui était affiché. Effacer les
      // lignes parce que le Wi-Fi a hoqueté ferait perdre le travail en cours
      // au passe.
      setState(
        () => _erreur = 'Connexion perdue — dernières commandes affichées',
      );
    }
  }

  bool get _filtreActif =>
      _filtre.trim().isNotEmpty || _table != null || _commande != null;

  /// Les tables présentes à l'écran, triées. La liste se construit sur ce qui
  /// est RÉELLEMENT là : proposer une table sans plat en cours mènerait à un
  /// écran vide.
  List<String> get _tables {
    final s =
        _lignes.map((l) => l.table).where((t) => t != '—').toSet().toList()
          ..sort();
    return s;
  }

  /// Les commandes en cours de production sur ce poste, de la plus ancienne à
  /// la plus récente — l'ordre dans lequel on les sort.
  List<int> get _commandes {
    final s = _lignes.map((l) => l.numero).toSet().toList()..sort();
    return s;
  }

  List<LignePoste> get _visibles {
    final f = _filtre.trim().toLowerCase();
    return _lignes.where((l) {
      if (_table != null && l.table != _table) return false;
      if (_commande != null && l.numero != _commande) return false;
      if (f.isEmpty) return true;
      if (l.table.toLowerCase().contains(f)) return true;
      if ('${l.numero}'.contains(f)) return true;
      return l.nom.toLowerCase().contains(f);
    }).toList();
  }

  Future<void> _fait(LignePoste l) async {
    final ok = await Poste.instance.marquerFait(l.itemId, l.unite);
    if (!mounted) return;
    if (ok) {
      // Retrait IMMÉDIAT : la carte disparaît sous le doigt, sans attendre la
      // relecture. Au passe, un bouton qui ne répond pas est un bouton qu'on
      // appuie trois fois.
      setState(
        // Sur `cle` et non `itemId` : les deux autres Margherita de la même
        // ligne doivent RESTER à l'écran.
        () => _lignes = _lignes.where((x) => x.cle != l.cle).toList(),
      );
      _vues.remove(l.cle);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Impossible de marquer cette assiette'),
          backgroundColor: Cuisine.danger,
        ),
      );
    }
  }

  /// Défaire un « fait », depuis l'onglet « Terminées ».
  ///
  /// L'assiette repart dans « À préparer ». La commande, elle, ne redescend
  /// PAS de « Prête » — le cycle ne revient jamais en arrière. On le dit
  /// franchement plutôt que de laisser croire que tout est rattrapé : c'est au
  /// cuisinier de prévenir le serveur.
  Future<void> _annuler(LignePoste l) async {
    final ok = await Poste.instance.annulerFait(l.itemId, l.unite);
    if (!mounted) return;
    if (ok) {
      setState(() => _lignes = _lignes.where((x) => x.cle != l.cle).toList());
      _vues.remove(l.cle);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Remise à préparer. Prévenez le serveur : si la commande était '
            'annoncée « Prête », elle le reste.',
          ),
          backgroundColor: Cuisine.alerte,
          duration: Duration(seconds: 6),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Impossible d\'annuler cette assiette'),
          backgroundColor: Cuisine.danger,
        ),
      );
    }
  }

  Future<void> _deconnecter() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        backgroundColor: Cuisine.carte,
        title: const Text(
          'Déconnecter ce poste ?',
          style: TextStyle(color: Cuisine.texte, fontWeight: FontWeight.w800),
        ),
        content: const Text(
          "L'écran redemandera le code d'appairage. Rien n'est perdu — les "
          'commandes restent en cuisine sur les autres postes.',
          style: TextStyle(color: Cuisine.texteAttenue, height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(d).pop(false),
            child: const Text(
              'Annuler',
              style: TextStyle(color: Cuisine.texteAttenue),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(d).pop(true),
            child: const Text(
              'Déconnecter',
              style: TextStyle(
                color: Cuisine.danger,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    await Poste.instance.oublier();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const EcranAppairage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final large = MediaQuery.of(context).size.shortestSide >= _seuilTablette;
    final e = large ? _echelleTablette : 1.0;
    final visibles = _visibles;

    return Scaffold(
      backgroundColor: Cuisine.fond,
      body: SafeArea(
        child: Column(
          children: [
            _barre(visibles.length, e),
            _filtres(e),
            if (_erreur != null)
              Container(
                width: double.infinity,
                color: Cuisine.voile(Cuisine.danger, 0.18),
                padding: EdgeInsets.symmetric(
                  horizontal: 18 * e,
                  vertical: 9 * e,
                ),
                child: Text(
                  _erreur!,
                  style: TextStyle(
                    color: Cuisine.danger,
                    fontSize: 13 * e,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            Expanded(
              child: _premierChargement
                  ? const Center(
                      child: CircularProgressIndicator(color: Cuisine.marque),
                    )
                  : visibles.isEmpty
                  ? _vide(e)
                  : ListView.separated(
                      padding: EdgeInsets.fromLTRB(12 * e, 12, 12 * e, 36),
                      itemCount: visibles.length,
                      separatorBuilder: (_, _) => SizedBox(height: 14 * e),
                      itemBuilder: (_, i) => KeyedSubtree(
                        key: ValueKey(visibles[i].cle),
                        child: _carte(visibles[i], e, large),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _barre(int nb, double e) => Padding(
    padding: EdgeInsets.fromLTRB(18 * e, 12, 8 * e, 4),
    child: Row(
      children: [
        Expanded(
          child: Text(
            _historique
                ? '$nb terminée${nb > 1 ? 's' : ''}'
                : nb == 0
                ? 'Rien à préparer'
                : '$nb à préparer',
            style: TextStyle(
              color: Cuisine.texte,
              fontSize: 21 * e,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        IconButton(
          onPressed: _deconnecter,
          tooltip: 'Déconnecter ce poste',
          icon: Icon(Icons.logout, color: Cuisine.texteAttenue, size: 22 * e),
        ),
      ],
    ),
  );

  /// Deux rangées de filtres.
  ///
  /// La recherche libre reste — c'est elle qui trouve un PLAT. Mais la table et
  /// la commande, on ne les tape pas : on les CHOISIT dans une liste. Au passe,
  /// avec les mains grasses, taper « 11 » dans un champ est le geste le plus
  /// lent de l'écran, et se tromper d'un chiffre affiche un écran vide sans
  /// dire pourquoi.
  Widget _filtres(double e) => Padding(
    padding: EdgeInsets.fromLTRB(12 * e, 2, 12 * e, 8),
    child: Column(
      children: [
        Row(
          children: [
            SizedBox(width: 10 * e),
            _bascule(e),
          ],
        ),
        SizedBox(height: 8 * e),
        // Row(
        //   children: [
        //     Expanded(
        //       child: _chipFiltre(
        //         e: e,
        //         icone: Icons.table_restaurant_outlined,
        //         actif: _table != null,
        //         libelle: _table ?? 'Toutes les tables',
        //         onTap: () => _choisirTable(e),
        //       ),
        //     ),
        //     SizedBox(width: 8 * e),
        //     Expanded(
        //       child: _chipFiltre(
        //         e: e,
        //         icone: Icons.receipt_long_outlined,
        //         actif: _commande != null,
        //         libelle: _commande == null
        //             ? 'Toutes les commandes'
        //             : 'Commande #$_commande',
        //         onTap: () => _choisirCommande(e),
        //       ),
        //     ),
        //   ],
        // ),
      ],
    ),
  );

  // Filtres masqués pour l'instant (voir le bloc commenté plus haut) :
  // gardés pour les réactiver sans les réécrire.
  // ignore: unused_element
  Widget _chipFiltre({
    required double e,
    required IconData icone,
    required bool actif,
    required String libelle,
    required VoidCallback onTap,
  }) => Material(
    color: actif ? Cuisine.voile(Cuisine.marque, 0.22) : Cuisine.carte,
    borderRadius: BorderRadius.circular(14),
    child: InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        height: 46 * e,
        padding: EdgeInsets.symmetric(horizontal: 12 * e),
        child: Row(
          children: [
            Icon(
              icone,
              size: 19 * e,
              color: actif ? Cuisine.marque : Cuisine.texteAttenue,
            ),
            SizedBox(width: 8 * e),
            Expanded(
              child: Text(
                libelle,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: actif ? Cuisine.marque : Cuisine.texteAttenue,
                  fontSize: 14 * e,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            Icon(
              Icons.expand_more,
              size: 20 * e,
              color: actif ? Cuisine.marque : Cuisine.texteAttenue,
            ),
          ],
        ),
      ),
    ),
  );

  // Filtres masqués pour l'instant (voir le bloc commenté plus haut) :
  // gardés pour les réactiver sans les réécrire.
  // ignore: unused_element
  Future<void> _choisirTable(double e) async {
    final tables = _tables;
    final choix = await _feuille<String?>(
      e: e,
      titre: 'Filtrer par table',
      options: [
        _Option<String?>(null, 'Toutes les tables', _lignes.length),
        for (final t in tables)
          _Option<String?>(t, t, _lignes.where((l) => l.table == t).length),
      ],
      courant: _table,
    );
    if (choix == null) return; // feuille refermée sans choisir
    setState(() => _table = choix.valeur);
  }

  // Filtres masqués pour l'instant (voir le bloc commenté plus haut) :
  // gardés pour les réactiver sans les réécrire.
  // ignore: unused_element
  Future<void> _choisirCommande(double e) async {
    final commandes = _commandes;
    final choix = await _feuille<int?>(
      e: e,
      titre: _historique
          ? 'Filtrer par commande (terminées)'
          : 'Filtrer par commande (en préparation)',
      options: [
        _Option<int?>(null, 'Toutes les commandes', _lignes.length),
        for (final n in commandes)
          _Option<int?>(n, () {
            // Le numéro seul ne parle pas : on rappelle la table, qui est ce
            // que le cuisinier a sous les yeux quand le serveur crie « la 11 ».
            final tables = _lignes
                .where((l) => l.numero == n)
                .map((l) => l.table)
                .toSet()
                .join(', ');
            return tables.isEmpty ? '#$n' : '#$n · $tables';
          }(), _lignes.where((l) => l.numero == n).length),
      ],
      courant: _commande,
    );
    if (choix == null) return;
    setState(() => _commande = choix.valeur);
  }

  /// Feuille de choix, en grand.
  ///
  /// ⚠️ `isScrollControlled` n'est PAS facultatif : sans lui, une feuille est
  /// plafonnée à ~56 % de la hauteur d'écran, et une salle de douze tables
  /// déborde aussitôt (« BOTTOM OVERFLOWED BY … »).
  Future<_Option<T>?> _feuille<T>({
    required double e,
    required String titre,
    required List<_Option<T>> options,
    required T courant,
  }) => showModalBottomSheet<_Option<T>>(
    context: context,
    backgroundColor: Cuisine.carte,
    isScrollControlled: true,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22 * e)),
    ),
    builder: (c) => SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(c).size.height * 0.8,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(20 * e, 18 * e, 20 * e, 10 * e),
              child: Text(
                titre,
                style: TextStyle(
                  color: Cuisine.texte,
                  fontSize: 18 * e,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                padding: EdgeInsets.only(bottom: 12 * e),
                itemCount: options.length,
                itemBuilder: (_, i) {
                  final o = options[i];
                  final actif = o.valeur == courant;
                  return InkWell(
                    onTap: () => Navigator.of(c).pop(o),
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 20 * e,
                        vertical: 14 * e,
                      ),
                      color: actif
                          ? Cuisine.voile(Cuisine.marque, 0.14)
                          : Colors.transparent,
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              o.libelle,
                              style: TextStyle(
                                color: actif ? Cuisine.marque : Cuisine.texte,
                                fontSize: 17 * e,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          Text(
                            '${o.nb}',
                            style: TextStyle(
                              color: Cuisine.texteAttenue,
                              fontSize: 15 * e,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (actif) ...[
                            SizedBox(width: 10 * e),
                            Icon(
                              Icons.check,
                              size: 20 * e,
                              color: Cuisine.marque,
                            ),
                          ],
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    ),
  );

  /// À préparer / Terminées. L'historique est borné à la JOURNÉE : un écran de
  /// passe n'a rien à faire de la semaine dernière, et une requête non bornée
  /// finirait par ramener tout le service d'un restaurant qui tourne depuis un
  /// an.
  Widget _bascule(double e) => Material(
    color: _historique ? Cuisine.voile(Cuisine.marque, 0.22) : Cuisine.carte,
    borderRadius: BorderRadius.circular(14),
    child: InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () {
        setState(() {
          _historique = !_historique;
          _premierChargement = true;
        });
        _relire();
      },
      child: Container(
        height: 46 * e,
        padding: EdgeInsets.symmetric(horizontal: 14 * e),
        alignment: Alignment.center,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              _historique
                  ? Icons.history
                  : Icons.local_fire_department_outlined,
              size: 19 * e,
              color: _historique ? Cuisine.marque : Cuisine.texteAttenue,
            ),
            SizedBox(width: 7 * e),
            Text(
              _historique ? 'Terminées' : 'À préparer',
              style: TextStyle(
                color: _historique ? Cuisine.marque : Cuisine.texteAttenue,
                fontSize: 14 * e,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _vide(double e) => Center(
    child: Padding(
      padding: EdgeInsets.all(30 * e),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            _filtreActif
                ? Icons.search_off
                : _historique
                ? Icons.history
                : Icons.done_all,
            size: 54 * e,
            color: _filtreActif ? Cuisine.texteAttenue : Cuisine.succes,
          ),
          SizedBox(height: 14 * e),
          Text(
            _filtreActif
                ? 'Rien ne correspond'
                : _historique
                ? 'Rien de terminé aujourd’hui'
                : 'Rien à préparer',
            style: TextStyle(
              color: Cuisine.texte,
              fontSize: 19 * e,
              fontWeight: FontWeight.w800,
            ),
          ),
          SizedBox(height: 6 * e),
          Text(
            _filtreActif
                ? 'Effacez les filtres pour tout revoir.'
                : 'Les nouvelles commandes de ce poste\napparaîtront ici automatiquement.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Cuisine.texteAttenue,
              fontSize: 14 * e,
              height: 1.5,
            ),
          ),
          if (_filtreActif) ...[
            SizedBox(height: 16 * e),
            TextButton(
              onPressed: () {
                _champFiltre.clear();
                setState(() {
                  _filtre = '';
                  _table = null;
                  _commande = null;
                });
              },
              child: Text(
                'Tout afficher',
                style: TextStyle(
                  color: Cuisine.marque,
                  fontSize: 16 * e,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ],
      ),
    ),
  );

  /// UNE ASSIETTE = UNE CARTE. C'est le cœur de l'écran.
  Widget _carte(LignePoste l, double e, bool large) {
    // Au-delà de 15 minutes, la carte passe en alerte : c'est le seul repère
    // qui compte au passe — laquelle est en retard.
    final enRetard = !_historique && l.minutes >= 15;

    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        _contexte(l, e, enRetard),
        SizedBox(height: 12 * e),
        _plat(l, e),
        if (l.consigne.trim().isNotEmpty) _consigne(l, e),
      ],
    );

    return Container(
      decoration: BoxDecoration(
        color: Cuisine.carte,
        borderRadius: BorderRadius.circular(20 * e),
        border: Border.all(
          color: enRetard ? Cuisine.alerte : Colors.transparent,
          width: 2.5,
        ),
      ),
      padding: EdgeInsets.fromLTRB(16 * e, 14 * e, 16 * e, 16 * e),
      child: large
          // TABLETTE : 70 % de détails, 30 % de bouton, côte à côte.
          //
          // `IntrinsicHeight` est ce qui permet au bouton de monter sur toute
          // la hauteur de la carte : sans lui, `stretch` n'a pas de hauteur à
          // laquelle s'étirer, la ligne se dimensionnant sur ses enfants.
          ? IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    flex: 7,
                    child: Padding(
                      padding: EdgeInsets.only(right: 14 * e),
                      child: details,
                    ),
                  ),
                  Expanded(flex: 3, child: _bouton(l, e)),
                ],
              ),
            )
          // TÉLÉPHONE : le bouton sous les détails, pleine largeur.
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                details,
                SizedBox(height: 14 * e),
                SizedBox(
                  width: double.infinity,
                  height: _historique ? 60 : 64,
                  child: _bouton(l, e),
                ),
              ],
            ),
    );
  }

  /// CONTEXTE DISCRET : table, commande, minutes. Répété sur chaque carte parce
  /// que les assiettes se traitent dans n'importe quel ordre.
  Widget _contexte(LignePoste l, double e, bool enRetard) => Row(
    children: [
      Container(
        padding: EdgeInsets.symmetric(horizontal: 10 * e, vertical: 4 * e),
        decoration: BoxDecoration(
          color: Cuisine.voile(Cuisine.marque, 0.18),
          borderRadius: BorderRadius.circular(8 * e),
        ),
        // Le libellé de la table porte DÉJÀ son « T » (`tables.label` vaut
        // « T11 ») : en préfixer un second affichait « TT11 ».
        child: Text(
          l.table,
          style: TextStyle(
            color: Cuisine.marque,
            fontSize: 13 * e,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
      // CANAL DE VENTE. Affiché seulement quand il n'est PAS « sur place » :
      // le cas normal n'a pas besoin d'être annoncé, et un badge sur chaque
      // carte finirait par ne plus être lu. À emporter et livraison, eux,
      // changent le geste — on dresse ou on emballe.
      if (l.canalLibelle.isNotEmpty) ...[
        SizedBox(width: 8 * e),
        Container(
          padding: EdgeInsets.symmetric(horizontal: 9 * e, vertical: 4 * e),
          decoration: BoxDecoration(
            color: Cuisine.alerte,
            borderRadius: BorderRadius.circular(8 * e),
          ),
          child: Text(
            l.canalLibelle,
            style: TextStyle(
              color: Colors.black,
              fontSize: 12 * e,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.4,
            ),
          ),
        ),
      ],
      SizedBox(width: 8 * e),
      Expanded(
        child: Text(
          '#${l.numero} · ${l.convive}',
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: Cuisine.texteAttenue,
            fontSize: 12.5 * e,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      if (!_historique)
        Text(
          // HEURE VOULUE quand il y en a une : « pour 20h15 » est ce qui
          // compte pour une commande à emporter, pas depuis combien de temps
          // elle attend. Le compteur de minutes ne dit rien d'utile sur un
          // plat qu'on ne doit pas encore préparer.
          l.heureVoulue != null
              ? 'pour ${l.heureVoulue!.toLocal().hour.toString().padLeft(2, '0')}h'
                    '${l.heureVoulue!.toLocal().minute.toString().padLeft(2, '0')}'
              : '${l.minutes} min',
          style: TextStyle(
            color: l.heureVoulue != null
                ? Cuisine.alerte
                : (enRetard ? Cuisine.alerte : Cuisine.texteAttenue),
            fontSize: 14 * e,
            fontWeight: FontWeight.w900,
          ),
        ),
    ],
  );

  Widget _plat(LignePoste l, double e) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _photo(l.image, e),
      SizedBox(width: 14 * e),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // UNE CARTE = UNE ASSIETTE. On n'affiche donc pas de quantité :
                // quand la ligne en compte plusieurs, on montre le RANG
                // (« 2 / 3 »), qui dit combien il en reste et distingue trois
                // cartes autrement identiques.
                if (l.unitesTotal > 1) ...[
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 10 * e,
                      vertical: 4 * e,
                    ),
                    decoration: BoxDecoration(
                      color: Cuisine.marque,
                      borderRadius: BorderRadius.circular(10 * e),
                    ),
                    child: Text(
                      '${l.unite} / ${l.unitesTotal}',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 19 * e,
                        height: 1.3,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  SizedBox(width: 10 * e),
                ],
                Expanded(
                  // LE PLAT — l'élément le plus gros de l'écran.
                  child: Text(
                    l.nom,
                    style: TextStyle(
                      color: Cuisine.texte,
                      fontSize: 24 * e,
                      height: 1.2,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            // SUPPLÉMENTS ET TYPE : c'est ce qu'il faut préparer, et c'est ce
            // qu'on rate. UNE LIGNE CHACUN — « + frite, + 2 × Nutella, Fraise »
            // sur une seule ligne se lit comme une phrase, et l'œil en saute un.
            // Empilés, ils se comptent d'un coup d'œil.
            for (final part in _detailsNote(l.note))
              Padding(
                padding: EdgeInsets.only(top: 6 * e),
                child: Text(
                  part,
                  style: TextStyle(
                    color: Cuisine.marque,
                    fontSize: 17 * e,
                    height: 1.3,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
          ],
        ),
      ),
    ],
  );

  /// CONSIGNE DU CONVIVE : encadrée, en capitales, pleine largeur. Elle peut
  /// porter une allergie — c'est la ligne à ne jamais manquer.
  Widget _consigne(LignePoste l, double e) => Container(
    margin: EdgeInsets.only(top: 11 * e),
    padding: EdgeInsets.symmetric(horizontal: 13 * e, vertical: 10 * e),
    decoration: BoxDecoration(
      color: Cuisine.voile(Cuisine.alerte, 0.18),
      borderRadius: BorderRadius.circular(12 * e),
      border: Border.all(
        color: Cuisine.voile(Cuisine.alerte, 0.55),
        width: 1.5,
      ),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.warning_amber_rounded, size: 21 * e, color: Cuisine.alerte),
        SizedBox(width: 9 * e),
        Expanded(
          child: Text(
            l.consigne.toUpperCase(),
            style: TextStyle(
              color: Cuisine.alerte,
              fontSize: 16 * e,
              height: 1.35,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
      ],
    ),
  );

  /// Le bouton de l'assiette.
  ///
  /// Le même emplacement porte les deux gestes selon l'onglet — plein et vert
  /// pour rayer, creux et discret pour défaire. Un bouton d'annulation aussi
  /// voyant que le bouton principal se fait appuyer par erreur, et c'est le
  /// geste qu'on veut rendre délibéré.
  Widget _bouton(LignePoste l, double e) {
    if (!_historique) {
      return Material(
        color: Cuisine.succes,
        borderRadius: BorderRadius.circular(16 * e),
        child: InkWell(
          borderRadius: BorderRadius.circular(16 * e),
          onTap: () => _fait(l),
          child: Center(
            child: Text(
              'FAIT',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontSize: 21 * e,
                fontWeight: FontWeight.w900,
                letterSpacing: 3,
              ),
            ),
          ),
        ),
      );
    }
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(16 * e),
      child: InkWell(
        borderRadius: BorderRadius.circular(16 * e),
        onTap: () => _annuler(l),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16 * e),
            border: Border.all(color: Cuisine.alerte, width: 1.6),
          ),
          padding: EdgeInsets.symmetric(horizontal: 8 * e, vertical: 8 * e),
          child: Center(
            child: Text(
              'REMETTRE À PRÉPARER',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Cuisine.alerte,
                fontSize: 15 * e,
                height: 1.25,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.8,
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// La photo du plat. Absente ou illisible, elle laisse une vignette neutre :
  /// le texte suffit à préparer, une image manquante ne doit rien casser.
  Widget _photo(String url, double e) {
    final taille = 82.0 * e;
    final vignette = Container(
      width: taille,
      height: taille,
      color: Cuisine.voile(Cuisine.texteAttenue, 0.12),
      child: Icon(Icons.restaurant, color: Cuisine.texteAttenue, size: 28 * e),
    );

    return ClipRRect(
      borderRadius: BorderRadius.circular(14 * e),
      child: SizedBox(
        width: taille,
        height: taille,
        child: url.isEmpty
            ? vignette
            : Image.network(
                url,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => vignette,
              ),
      ),
    );
  }
}

/// Découpe la note en LIGNES : le type au choix, puis un supplément par ligne.
///
/// La note est composée côté serveur par `prixFacture` :
/// `[type, "+ Nutella", "+ 2 × Fromage"].join(", ")`. On coupe donc sur une
/// virgule SUIVIE d'un « + », et non sur toute virgule — sans quoi un type
/// nommé « Tomate, mozzarella » se retrouverait scindé en deux.
List<String> _detailsNote(String note) {
  final n = note.trim();
  if (n.isEmpty) return const [];
  return n
      .split(RegExp(r',\s*(?=\+)'))
      .map((p) => p.trim())
      .where((p) => p.isNotEmpty)
      .toList();
}

/// Une entrée de la feuille de filtre : sa valeur, son libellé, et le NOMBRE
/// d'assiettes concernées — c'est ce chiffre qui rend la liste utile, il dit
/// où est le travail avant même de filtrer.
class _Option<T> {
  final T valeur;
  final String libelle;
  final int nb;
  const _Option(this.valeur, this.libelle, this.nb);
}
