import 'package:bcrypt/bcrypt.dart';
import 'package:drift/drift.dart';
import 'package:guesto_core/guesto_core.dart';

import 'base.dart';
import 'catalogue.dart';
import 'depot_base.dart';
import 'reglages_depot.dart';

/// Administration LOCALE : carte, tables, personnel, postes d'impression,
/// réglages. Pour une caisse qui travaille seule (pas de cloud).
///
/// Quand la caisse est LIÉE au cloud, la carte, les tables et le personnel y
/// sont tenus par le back-office : les modifier ici serait écrasé au prochain
/// tirage. Ces gestes sont donc refusés (sauf la mise en rupture, qui remonte
/// au cloud). Les postes d'impression et les réglages sont du matériel local :
/// toujours modifiables.
class AdminDepot extends DepotBase {
  AdminDepot(super.db, this.catalogue, this.reglages, {super.horloge});

  final Catalogue catalogue;
  final ReglagesDepot reglages;

  Future<bool> estLieeAuCloud() async =>
      (await reglages.lire('cloud_restaurant')) != null;

  Future<void> _exigerHorsCloud(String quoi) async {
    if (await estLieeAuCloud()) {
      throw RegleCaisseException(
        'Cette caisse est liée au cloud : $quoi se modifie dans le back-office.',
      );
    }
  }

  String _nonVide(String v, String message) {
    final n = v.trim();
    if (n.isEmpty) throw RegleCaisseException(message);
    return n;
  }

  // ── Carte ─────────────────────────────────────────────────────────────────

  Future<String> creerCategorie(
    String nom, {
    int? couleur,
    Acteur? acteur,
  }) async {
    exiger(acteur, ActionCaisse.gererMenu);
    await _exigerHorsCloud('la carte');
    final n = _nonVide(nom, 'Le nom de la catégorie est obligatoire.');
    final id = nouvelId();
    await db.transaction(() async {
      final m = db.categories.ordre.max();
      final r = await (db.selectOnly(
        db.categories,
      )..addColumns([m])).getSingle();
      await db
          .into(db.categories)
          .insert(
            CategoriesCompanion.insert(
              id: id,
              nom: n,
              ordre: Value((r.read(m) ?? -1) + 1),
              couleur: Value(couleur),
            ),
          );
      await enfiler('categories', id);
      await consigner('carte', motif: 'catégorie créée : $n', acteur: acteur);
    });
    await catalogue.charger();
    return id;
  }

  Future<void> modifierCategorie(
    String id, {
    String? nom,
    bool? actif,
    Acteur? acteur,
  }) async {
    exiger(acteur, ActionCaisse.gererMenu);
    await _exigerHorsCloud('la carte');
    await db.transaction(() async {
      await (db.update(db.categories)..where((c) => c.id.equals(id))).write(
        CategoriesCompanion(
          nom: nom == null
              ? const Value.absent()
              : Value(_nonVide(nom, 'Le nom de la catégorie est obligatoire.')),
          actif: actif == null ? const Value.absent() : Value(actif),
        ),
      );
      await enfiler('categories', id);
    });
    await catalogue.charger();
  }

  /// Crée un produit. [prix] en millimes ; [tauxTvaCentiemes] `null` = taux par
  /// défaut du restaurant ; [variantes] et [supplements] (nom → prix en millimes)
  /// sont les options proposées à la prise de commande.
  Future<String> creerProduit({
    required String nom,
    required int prix,
    String? categorieId,
    int? prixPromo,
    int? tauxTvaCentiemes,
    List<String> variantes = const [],
    Map<String, int> supplements = const {},
    Acteur? acteur,
  }) async {
    exiger(acteur, ActionCaisse.gererMenu);
    await _exigerHorsCloud('la carte');
    final n = _nonVide(nom, 'Le nom du produit est obligatoire.');
    if (prix < 0) {
      throw const RegleCaisseException('Un prix ne peut pas être négatif.');
    }
    if (tauxTvaCentiemes != null &&
        (tauxTvaCentiemes < 0 || tauxTvaCentiemes > 10000)) {
      throw const RegleCaisseException(
        'Le taux de TVA doit être compris entre 0 et 100.',
      );
    }
    final id = nouvelId();
    await db.transaction(() async {
      final m = db.products.ordre.max();
      final r = await (db.selectOnly(db.products)..addColumns([m])).getSingle();
      await db
          .into(db.products)
          .insert(
            ProductsCompanion.insert(
              id: id,
              categorieId: Value(categorieId),
              nom: n,
              prix: prix,
              prixPromo: Value(prixPromo),
              tauxTva: Value(tauxTvaCentiemes),
              ordre: Value((r.read(m) ?? -1) + 1),
              variantes: Value(_jsonListe(variantes)),
              supplements: Value(_jsonSupplements(supplements)),
            ),
          );
      await enfiler('products', id);
      await consigner('carte', motif: 'produit créé : $n', acteur: acteur);
    });
    await catalogue.charger();
    return id;
  }

  Future<void> modifierProduit(
    String id, {
    String? nom,
    int? prix,
    Object? prixPromo = _absent,
    int? tauxTvaCentiemes,
    String? categorieId,
    List<String>? variantes,
    Map<String, int>? supplements,
    Acteur? acteur,
  }) async {
    exiger(acteur, ActionCaisse.gererMenu);
    await _exigerHorsCloud('la carte');
    if (prix != null && prix < 0) {
      throw const RegleCaisseException('Un prix ne peut pas être négatif.');
    }
    await db.transaction(() async {
      await (db.update(db.products)..where((p) => p.id.equals(id))).write(
        ProductsCompanion(
          nom: nom == null
              ? const Value.absent()
              : Value(_nonVide(nom, 'Le nom du produit est obligatoire.')),
          prix: prix == null ? const Value.absent() : Value(prix),
          prixPromo: identical(prixPromo, _absent)
              ? const Value.absent()
              : Value(prixPromo as int?),
          tauxTva: tauxTvaCentiemes == null
              ? const Value.absent()
              : Value(tauxTvaCentiemes),
          categorieId: categorieId == null
              ? const Value.absent()
              : Value(categorieId),
          variantes: variantes == null
              ? const Value.absent()
              : Value(_jsonListe(variantes)),
          supplements: supplements == null
              ? const Value.absent()
              : Value(_jsonSupplements(supplements)),
        ),
      );
      await enfiler('products', id);
      await consigner(
        'carte',
        motif: 'produit modifié : ${nom ?? id}',
        acteur: acteur,
      );
    });
    await catalogue.charger();
  }

  /// Rupture à la main (« on n'a plus de loup ») : un caissier peut retirer un
  /// plat de la carte, ou le remettre. Fonctionne AUSSI quand la caisse est
  /// liée au cloud : la disponibilité remonte.
  Future<void> marquerRupture(
    String produitId,
    bool enRupture, {
    Acteur? acteur,
  }) async {
    exiger(acteur, ActionCaisse.marquerRupture);
    await db.transaction(() async {
      final p = await (db.select(
        db.products,
      )..where((x) => x.id.equals(produitId))).getSingleOrNull();
      if (p == null) throw const RegleCaisseException('Produit introuvable.');
      await (db.update(db.products)..where((x) => x.id.equals(produitId)))
          .write(ProductsCompanion(disponible: Value(!enRupture)));
      await enfiler('products', produitId);
      await consigner(
        'rupture',
        motif: '${p.nom} : ${enRupture ? 'en rupture' : 'remis à la carte'}',
        acteur: acteur,
      );
    });
    await catalogue.charger();
  }

  // ── Tables ────────────────────────────────────────────────────────────────

  Future<String> creerTable(
    String label, {
    int places = 2,
    Acteur? acteur,
  }) async {
    exiger(acteur, ActionCaisse.gererMenu);
    await _exigerHorsCloud('le plan de salle');
    final l = _nonVide(label, 'Le nom de la table est obligatoire.');
    final deja =
        await (db.select(db.salleTables)
              ..where((t) => t.label.equals(l) & t.actif.equals(true)))
            .getSingleOrNull();
    if (deja != null) {
      throw RegleCaisseException('Une table « $l » existe déjà.');
    }
    final id = nouvelId();
    await db.transaction(() async {
      final m = db.salleTables.ordre.max();
      final r = await (db.selectOnly(
        db.salleTables,
      )..addColumns([m])).getSingle();
      await db
          .into(db.salleTables)
          .insert(
            SalleTablesCompanion.insert(
              id: id,
              label: l,
              places: Value(places < 1 ? 1 : places),
              ordre: Value((r.read(m) ?? 0) + 1),
            ),
          );
      await enfiler('tables', id);
    });
    return id;
  }

  Future<void> modifierTable(
    String id, {
    String? label,
    int? places,
    bool? actif,
    Acteur? acteur,
  }) async {
    exiger(acteur, ActionCaisse.gererMenu);
    await _exigerHorsCloud('le plan de salle');
    if (actif == false) {
      final ouverte =
          await (db.select(db.orders)..where(
                (o) =>
                    o.tableId.equals(id) &
                    o.statut.isNotIn(['paid', 'cancelled']),
              ))
              .get();
      if (ouverte.isNotEmpty) {
        throw const RegleCaisseException(
          'Cette table a une note ouverte : soldez-la avant de la désactiver.',
        );
      }
    }
    await db.transaction(() async {
      await (db.update(db.salleTables)..where((t) => t.id.equals(id))).write(
        SalleTablesCompanion(
          label: label == null
              ? const Value.absent()
              : Value(_nonVide(label, 'Le nom de la table est obligatoire.')),
          places: places == null ? const Value.absent() : Value(places),
          actif: actif == null ? const Value.absent() : Value(actif),
        ),
      );
      await enfiler('tables', id);
    });
  }

  // ── Personnel ─────────────────────────────────────────────────────────────

  /// Crée un membre du personnel avec son PIN. Le PIN doit être unique parmi le
  /// personnel actif.
  Future<String> creerPersonnel(
    String nom,
    RoleCaisse role,
    String pin, {
    Acteur? acteur,
  }) async {
    exiger(acteur, ActionCaisse.gererPersonnel);
    await _exigerHorsCloud('le personnel');
    final n = _nonVide(nom, 'Le nom est obligatoire.');
    exigerFormatPin(pin);
    final id = nouvelId();
    await db.transaction(() async {
      for (final p in await (db.select(
        db.servers,
      )..where((s) => s.actif.equals(true))).get()) {
        final h = p.pinHash;
        if (h != null && BCrypt.checkpw(pin, h)) {
          throw const RegleCaisseException(
            "Ce code est déjà utilisé par un autre membre de l'équipe.",
          );
        }
      }
      await db
          .into(db.servers)
          .insert(
            ServersCompanion.insert(
              id: id,
              nom: n,
              role: Value(role.valeur),
              pinHash: Value(BCrypt.hashpw(pin, BCrypt.gensalt())),
            ),
          );
      await enfiler('servers', id);
      await consigner(
        'personnel',
        motif: 'ajouté : $n (${role.libelle})',
        acteur: acteur,
      );
    });
    return id;
  }

  Future<void> modifierPersonnel(
    String id, {
    RoleCaisse? role,
    bool? actif,
    Acteur? acteur,
  }) async {
    exiger(acteur, ActionCaisse.gererPersonnel);
    await _exigerHorsCloud('le personnel');
    await db.transaction(() async {
      if (actif == false || (role != null && role != RoleCaisse.owner)) {
        // Il doit toujours rester un propriétaire actif.
        final owners = await (db.select(
          db.servers,
        )..where((s) => s.role.equals('owner') & s.actif.equals(true))).get();
        if (owners.length == 1 && owners.single.id == id) {
          throw const RegleCaisseException(
            'Il doit rester au moins un propriétaire actif.',
          );
        }
      }
      await (db.update(db.servers)..where((s) => s.id.equals(id))).write(
        ServersCompanion(
          role: role == null ? const Value.absent() : Value(role.valeur),
          actif: actif == null ? const Value.absent() : Value(actif),
        ),
      );
      await enfiler('servers', id);
      await consigner('personnel', motif: 'modifié : $id', acteur: acteur);
    });
  }

  // ── Postes d'impression ───────────────────────────────────────────────────

  Future<List<StationLocale>> stations() => (db.select(
    db.stations,
  )..orderBy([(s) => OrderingTerm.asc(s.ordre)])).get();

  Future<String> creerStation(
    String nom, {
    Set<String> categories = const {},
    String imprimante = '',
    String genre = 'printer',
    Acteur? acteur,
  }) async {
    exiger(acteur, ActionCaisse.configurer);
    final n = _nonVide(nom, 'Le nom du poste est obligatoire.');
    final id = nouvelId();
    await db.transaction(() async {
      final m = db.stations.ordre.max();
      final r = await (db.selectOnly(db.stations)..addColumns([m])).getSingle();
      await db
          .into(db.stations)
          .insert(
            StationsCompanion.insert(
              id: id,
              nom: n,
              genre: Value(genre),
              categories: Value(categories.join(',')),
              imprimante: Value(imprimante.trim()),
              ordre: Value((r.read(m) ?? -1) + 1),
            ),
          );
      await enfiler('stations', id);
    });
    return id;
  }

  Future<void> modifierStation(
    String id, {
    String? nom,
    Set<String>? categories,
    String? imprimante,
    bool? actif,
    Acteur? acteur,
  }) async {
    exiger(acteur, ActionCaisse.configurer);
    await db.transaction(() async {
      await (db.update(db.stations)..where((s) => s.id.equals(id))).write(
        StationsCompanion(
          nom: nom == null
              ? const Value.absent()
              : Value(_nonVide(nom, 'Le nom du poste est obligatoire.')),
          categories: categories == null
              ? const Value.absent()
              : Value(categories.join(',')),
          imprimante: imprimante == null
              ? const Value.absent()
              : Value(imprimante.trim()),
          actif: actif == null ? const Value.absent() : Value(actif),
        ),
      );
      await enfiler('stations', id);
    });
  }

  // ── Réglages ──────────────────────────────────────────────────────────────

  Future<void> reglerImprimanteCaisse(
    String configuration, {
    Acteur? acteur,
  }) async {
    exiger(acteur, ActionCaisse.configurer);
    await reglages.ecrire(ReglagesDepot.imprimanteCaisse, configuration.trim());
  }

  Future<void> reglerLargeurTicket(int colonnes, {Acteur? acteur}) async {
    exiger(acteur, ActionCaisse.configurer);
    if (colonnes != 32 && colonnes != 42 && colonnes != 48) {
      throw const RegleCaisseException(
        'Largeur de ticket : 32 (58 mm), 42 ou 48 (80 mm) colonnes.',
      );
    }
    await reglages.ecrire(ReglagesDepot.largeurTicket, '$colonnes');
  }

  Future<void> reglerTiroirAutomatique(bool actif, {Acteur? acteur}) async {
    exiger(acteur, ActionCaisse.configurer);
    await reglages.ecrire(ReglagesDepot.tiroirAuto, actif ? 'oui' : 'non');
  }
}

const Object _absent = Object();

String _jsonListe(List<String> l) =>
    '[${l.map((e) => '"${e.replaceAll('"', r'\"')}"').join(',')}]';

String _jsonSupplements(Map<String, int> m) =>
    '[${[for (final e in m.entries) '{"name":"${e.key.replaceAll('"', r'\"')}","price":${formaterMillimes(e.value)}}'].join(',')}]';
