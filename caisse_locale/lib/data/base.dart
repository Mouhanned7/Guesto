import 'package:drift/drift.dart';

part 'base.g.dart';

// Schéma local de la caisse. Les noms de tables et de colonnes suivent ceux du
// cloud (Supabase) pour éviter une couche de traduction à la synchronisation
// (étape 4). Écarts assumés, listés en tête de chaque table.
//
// ── Conventions ─────────────────────────────────────────────────────────────
//  · ARGENT en MILLIMES entiers (12,500 TND = 12500), jamais de double ;
//  · taux de TVA et pourcentages en CENTIÈMES de pour cent (19,00 % = 1900) ;
//  · identifiants = UUID texte générés sur place (aucune collision possible
//    à la synchronisation) ;
//  · dates en UTC, stockées en texte ISO 8601 (millisecondes conservées).

/// `restaurants` : une seule ligne, celle du restaurant de cette caisse.
@DataClassName('RestaurantLocal')
class Restaurants extends Table {
  @override
  String get tableName => 'restaurants';

  TextColumn get id => text()();
  TextColumn get nom => text()();
  IntColumn get tvaTauxDefaut => integer().withDefault(const Constant(1900))();
  IntColumn get fraisLivraisonDefaut =>
      integer().withDefault(const Constant(0))();
  TextColumn get fuseau => text().withDefault(const Constant('Africa/Tunis'))();

  /// Parcours de commande (`parcours-commande.sql`).
  BoolColumn get sansConfirmationServeur =>
      boolean().withDefault(const Constant(false))();
  BoolColumn get sansPreparation =>
      boolean().withDefault(const Constant(false))();
  BoolColumn get sansPrete => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

/// `tables` (le mot est réservé en Dart : la classe s'appelle SalleTables).
@DataClassName('TableSalle')
class SalleTables extends Table {
  @override
  String get tableName => 'tables';

  TextColumn get id => text()();
  TextColumn get label => text()();
  IntColumn get places => integer().withDefault(const Constant(2))();
  BoolColumn get actif => boolean().withDefault(const Constant(true))();
  IntColumn get ordre => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('Categorie')
class Categories extends Table {
  @override
  String get tableName => 'categories';

  TextColumn get id => text()();
  TextColumn get nom => text()();
  IntColumn get ordre => integer().withDefault(const Constant(0))();
  BoolColumn get actif => boolean().withDefault(const Constant(true))();

  /// Couleur de la touche (ARGB), réglable par le restaurant.
  IntColumn get couleur => integer().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('Produit')
class Products extends Table {
  @override
  String get tableName => 'products';

  TextColumn get id => text()();
  TextColumn get categorieId => text().nullable().references(Categories, #id)();
  TextColumn get nom => text()();
  IntColumn get prix => integer()();

  /// `promo_price` : prix d'offre, ignoré s'il n'est pas strictement inférieur.
  IntColumn get prixPromo => integer().nullable()();

  /// `tva_taux` : NULL = taux par défaut du restaurant.
  IntColumn get tauxTva => integer().nullable()();
  BoolColumn get disponible => boolean().withDefault(const Constant(true))();
  IntColumn get ordre => integer().withDefault(const Constant(0))();

  /// Types au choix (`products.variants`) : liste JSON de libellés. Le choix
  /// s'écrit dans la note de la ligne, sans effet sur le prix.
  TextColumn get variantes => text().withDefault(const Constant('[]'))();

  /// Suppléments (`products.supplements`) : JSON `[{"name": "Nutella", "price": 2}]`.
  /// Leur prix s'ajoute au prix unitaire, leur nom rejoint la note.
  TextColumn get supplements => text().withDefault(const Constant('[]'))();

  @override
  Set<Column> get primaryKey => {id};
}

/// `servers` : tout le personnel qui se connecte par PIN. `role` ∈ serveur,
/// caissier, manager, owner. Le hash est un bcrypt (`$2a$`), compatible avec
/// `servers.pin_hash` du cloud (`crypt(pin, gen_salt('bf'))`).
@DataClassName('Personnel')
class Servers extends Table {
  @override
  String get tableName => 'servers';

  TextColumn get id => text()();
  TextColumn get nom => text()();
  TextColumn get role => text().withDefault(const Constant('serveur'))();
  TextColumn get pinHash => text().nullable()();
  BoolColumn get actif => boolean().withDefault(const Constant(true))();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('PlageHappyHourLocale')
class HappyHours extends Table {
  @override
  String get tableName => 'happy_hours';

  TextColumn get id => text()();
  TextColumn get nom => text()();

  /// Jours 0 (dimanche) … 6, séparés par des virgules. Vide = tous les jours.
  TextColumn get jours => text().withDefault(const Constant(''))();
  TextColumn get debut => text()();
  TextColumn get fin => text()();
  IntColumn get pourcent => integer()();

  /// Identifiants de catégories séparés par des virgules. Vide = toutes.
  TextColumn get categories => text().withDefault(const Constant(''))();
  BoolColumn get actif => boolean().withDefault(const Constant(true))();

  @override
  Set<Column> get primaryKey => {id};
}

/// `orders`. Écarts avec le cloud : `table_id` seul (pas de `restaurant_id`,
/// la caisse n'a qu'un restaurant) ; `statut` porte les valeurs SQL de
/// `order_status` ; `origine` vaut `caisse` ici.
@DataClassName('Commande')
@TableIndex(name: 'orders_table_statut', columns: {#tableId, #statut})
class Orders extends Table {
  @override
  String get tableName => 'orders';

  TextColumn get id => text()();
  TextColumn get tableId => text().references(SalleTables, #id)();
  TextColumn get serveurId => text().nullable().references(Servers, #id)();

  /// Numéro de ticket, continu sur cette caisse.
  IntColumn get numero => integer()();
  TextColumn get statut => text().withDefault(const Constant('confirmed'))();
  TextColumn get statutPaiement =>
      text().withDefault(const Constant('unpaid'))();
  TextColumn get canal => text().withDefault(const Constant('sur_place'))();
  IntColumn get couverts => integer().withDefault(const Constant(1))();
  IntColumn get remiseMontant => integer().withDefault(const Constant(0))();
  TextColumn get remiseMotif => text().nullable()();
  IntColumn get fraisLivraison => integer().withDefault(const Constant(0))();
  TextColumn get adresseLivraison => text().nullable()();
  TextColumn get origine => text().withDefault(const Constant('caisse'))();

  /// Maintenu par [totalCommande] de guesto_core après chaque geste.
  IntColumn get total => integer().withDefault(const Constant(0))();

  DateTimeColumn get creeLe => dateTime()();
  DateTimeColumn get soumisLe => dateTime().nullable()();
  DateTimeColumn get confirmeLe => dateTime().nullable()();
  DateTimeColumn get preparationLe => dateTime().nullable()();
  DateTimeColumn get serviLe => dateTime().nullable()();
  DateTimeColumn get payeLe => dateTime().nullable()();
  DateTimeColumn get annuleLe => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// `order_items`. Écart : `convive` est le NOM du convive (instantané), pas une
/// référence à `order_participants` (non repris à l'étape 2).
@DataClassName('LigneCommandeLocale')
@TableIndex(name: 'order_items_order', columns: {#commandeId})
class OrderItems extends Table {
  @override
  String get tableName => 'order_items';

  TextColumn get id => text()();
  TextColumn get commandeId => text().references(Orders, #id)();
  TextColumn get produitId => text().nullable().references(Products, #id)();

  /// Instantanés pris à l'ajout : libellé, prix et taux ne se recalculent pas.
  TextColumn get nom => text()();
  IntColumn get prixUnitaire => integer()();
  IntColumn get tauxTva => integer().withDefault(const Constant(1900))();
  IntColumn get quantite => integer().withDefault(const Constant(1))();
  TextColumn get note => text().nullable()();
  IntColumn get remise => integer().withDefault(const Constant(0))();
  BoolColumn get offert => boolean().withDefault(const Constant(false))();

  /// `item_status = 'rejected'` : la ligne reste en base, hors total.
  BoolColumn get rejetee => boolean().withDefault(const Constant(false))();
  TextColumn get motifAnnulation => text().nullable()();
  TextColumn get convive => text().nullable()();

  /// Quantité déjà imprimée sur un bon de cuisine / bar. Ce qui reste à
  /// envoyer = `quantite - quantiteEnvoyee` : un plat ajouté APRÈS l'envoi ne
  /// réimprime que la différence.
  IntColumn get quantiteEnvoyee => integer().withDefault(const Constant(0))();

  /// Unités signalées PRÊTES par l'écran du poste (cuisine, bar…). Quand toutes
  /// les lignes sont prêtes, la commande passe « Prête ».
  IntColumn get quantitePrete => integer().withDefault(const Constant(0))();
  DateTimeColumn get creeLe => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

/// `payments`. `etat` : `succeeded` ou `refunded` (comme `payment_state`).
@DataClassName('Reglement')
@TableIndex(name: 'payments_order', columns: {#commandeId, #etat})
class Payments extends Table {
  @override
  String get tableName => 'payments';

  TextColumn get id => text()();
  TextColumn get commandeId => text().references(Orders, #id)();
  TextColumn get moyen => text()();
  TextColumn get etat => text().withDefault(const Constant('succeeded'))();
  IntColumn get montant => integer()();
  IntColumn get pourboire => integer().withDefault(const Constant(0))();
  TextColumn get convive => text().nullable()();
  TextColumn get encaisseParId => text().nullable().references(Servers, #id)();
  TextColumn get nomEncaisseur => text().nullable()();
  TextColumn get note => text().nullable()();
  DateTimeColumn get creeLe => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('SessionCaisse')
class CaisseSessions extends Table {
  @override
  String get tableName => 'caisse_sessions';

  TextColumn get id => text()();
  IntColumn get numeroZ => integer().nullable()();
  DateTimeColumn get ouverteLe => dateTime()();
  TextColumn get ouvertePar => text().nullable().references(Servers, #id)();
  IntColumn get fondInitial => integer().withDefault(const Constant(0))();
  DateTimeColumn get fermeeLe => dateTime().nullable()();
  TextColumn get fermeePar => text().nullable()();
  IntColumn get especesComptees => integer().nullable()();
  TextColumn get note => text().nullable()();

  /// Le Z FIGÉ : le rapport complet (JSON) écrit à la clôture. Il ne se
  /// recalcule JAMAIS — un rapport de caisse qui bouge n'en est pas un
  /// (`caisse-sessions.sql`, trouvaille n° 12).
  TextColumn get rapportFige => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('MouvementCaisse')
class CaisseMouvements extends Table {
  @override
  String get tableName => 'caisse_mouvements';

  TextColumn get id => text()();
  TextColumn get sessionId => text().references(CaisseSessions, #id)();

  /// `entree` ou `sortie`.
  TextColumn get sens => text()();
  IntColumn get montant => integer()();
  TextColumn get motif => text()();
  DateTimeColumn get creeLe => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

/// `caisse_operations` : le journal nominatif des actes sensibles. Contrairement
/// au cloud (`on delete set null`), l'auteur est GARDÉ sous forme de nom figé
/// (trouvaille n° 18 de l'inventaire).
@DataClassName('OperationCaisse')
@TableIndex(name: 'caisse_operations_date', columns: {#creeLe})
class CaisseOperations extends Table {
  @override
  String get tableName => 'caisse_operations';

  TextColumn get id => text()();
  TextColumn get sessionId => text().nullable()();
  TextColumn get type => text()();
  TextColumn get serveurId => text().nullable()();
  TextColumn get nomAffiche => text()();
  TextColumn get commandeId => text().nullable()();
  IntColumn get montant => integer().nullable()();
  TextColumn get motif => text().nullable()();
  DateTimeColumn get creeLe => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

/// File d'envoi vers le cloud. Chaque écriture métier y ajoute une ligne DANS
/// LA MÊME TRANSACTION (principe du plan, §6). À l'étape 2 elle ne contient que
/// « cette ligne a changé » ; la charge utile est reconstruite à l'envoi
/// (étape 4), ce qui rend le rejeu idempotent.
@DataClassName('EnvoiEnAttente')
class SyncOutbox extends Table {
  @override
  String get tableName => 'sync_outbox';

  IntColumn get id => integer().autoIncrement()();
  TextColumn get entite => text()();
  TextColumn get entiteId => text()();

  /// `upsert` ou `delete`.
  TextColumn get op => text()();
  DateTimeColumn get creeLe => dateTime()();
  IntColumn get tentatives => integer().withDefault(const Constant(0))();
  TextColumn get derniereErreur => text().nullable()();
}

/// `stations` : un poste de production (cuisine, bar…) = des catégories + une
/// sortie. `imprimante` : `tcp:192.168.1.50:9100`, `memoire` (essais) ou vide.
@DataClassName('StationLocale')
class Stations extends Table {
  @override
  String get tableName => 'stations';

  TextColumn get id => text()();
  TextColumn get nom => text()();

  /// `printer` ou `display` (écran de poste : rien à imprimer ici).
  TextColumn get genre => text().withDefault(const Constant('printer'))();

  /// Catégories couvertes, séparées par des virgules. VIDE = tout le menu.
  TextColumn get categories => text().withDefault(const Constant(''))();
  TextColumn get imprimante => text().withDefault(const Constant(''))();
  BoolColumn get actif => boolean().withDefault(const Constant(true))();
  IntColumn get ordre => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}

/// File d'impression, PERSISTANTE : une imprimante éteinte, un papier fini ou
/// un redémarrage en plein service ne perdent aucun ticket. Un travail ne
/// disparaît qu'une fois sorti (ou abandonné à la main).
@DataClassName('TravailImpression')
@TableIndex(name: 'print_jobs_etat', columns: {#etat, #prochaineTentative})
class PrintJobs extends Table {
  @override
  String get tableName => 'print_jobs';

  TextColumn get id => text()();

  /// `bon`, `addition`, `rapport`, `tiroir`, `test`.
  TextColumn get genre => text()();

  /// Où l'envoyer : `caisse` (imprimante du tiroir) ou l'identifiant d'une station.
  TextColumn get cible => text()();
  TextColumn get titre => text()();

  /// Octets ESC/POS déjà encodés : le contenu est FIGÉ à la création.
  BlobColumn get contenu => blob()();

  /// Aperçu texte (écran de contrôle, journal).
  TextColumn get apercu => text().withDefault(const Constant(''))();

  /// `en_attente`, `imprime` ou `abandonne`.
  TextColumn get etat => text().withDefault(const Constant('en_attente'))();
  IntColumn get tentatives => integer().withDefault(const Constant(0))();
  TextColumn get derniereErreur => text().nullable()();
  DateTimeColumn get creeLe => dateTime()();
  DateTimeColumn get prochaineTentative => dateTime().nullable()();
  DateTimeColumn get imprimeLe => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Réglages de la caisse (clé / valeur) : imprimante du tiroir, largeur du
/// ticket, ouverture automatique du tiroir…
@DataClassName('ReglageLocal')
class Reglages extends Table {
  @override
  String get tableName => 'reglages';

  TextColumn get cle => text()();
  TextColumn get valeur => text()();

  @override
  Set<Column> get primaryKey => {cle};
}

/// Remboursement d'une note DÉJÀ PAYÉE. Une note payée ne se modifie jamais :
/// on rembourse (avoir), par un acte nominatif réservé aux responsables, qui
/// sort de la caisse du jour et apparaît dans le Z.
@DataClassName('RemboursementLocal')
@TableIndex(name: 'remboursements_date', columns: {#creeLe})
class Remboursements extends Table {
  @override
  String get tableName => 'remboursements';

  TextColumn get id => text()();
  TextColumn get commandeId => text().references(Orders, #id)();
  IntColumn get montant => integer()();
  TextColumn get moyen => text()();
  TextColumn get motif => text()();
  TextColumn get acteurId => text().nullable()();
  TextColumn get nomActeur => text()();
  TextColumn get sessionId => text().nullable()();
  DateTimeColumn get creeLe => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Stock. Quantités en MILLIÈMES d'unité (1,250 kg = 1250), coûts en millimes
/// par unité entière : aucun `double`.
@DataClassName('Ingredient')
class Ingredients extends Table {
  @override
  String get tableName => 'ingredients';

  TextColumn get id => text()();
  TextColumn get nom => text()();

  /// `kg`, `L`, `pièce`…
  TextColumn get unite => text().withDefault(const Constant('pièce'))();
  IntColumn get stock => integer().withDefault(const Constant(0))();

  /// En dessous (ou égal), l'ingrédient est signalé.
  IntColumn get seuil => integer().withDefault(const Constant(0))();

  /// Coût moyen pondéré, millimes par unité.
  IntColumn get coutMoyen => integer().withDefault(const Constant(0))();
  TextColumn get fournisseurId => text().nullable()();
  BoolColumn get actif => boolean().withDefault(const Constant(true))();

  @override
  Set<Column> get primaryKey => {id};
}

/// Fiche technique : ce qu'UNE portion d'un produit consomme.
@DataClassName('LigneRecette')
@TableIndex(name: 'recettes_produit', columns: {#produitId})
class Recettes extends Table {
  @override
  String get tableName => 'recettes';

  TextColumn get id => text()();
  TextColumn get produitId => text().references(Products, #id)();
  TextColumn get ingredientId => text().references(Ingredients, #id)();
  IntColumn get quantite => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Journal du stock : le stock d'un ingrédient est la somme de ses mouvements.
/// `type` : vente, achat, perte, inventaire, ajustement.
@DataClassName('MouvementStock')
@TableIndex(
  name: 'mouvements_stock_ingredient',
  columns: {#ingredientId, #creeLe},
)
class MouvementsStock extends Table {
  @override
  String get tableName => 'mouvements_stock';

  TextColumn get id => text()();
  TextColumn get ingredientId => text().references(Ingredients, #id)();
  TextColumn get type => text()();

  /// Signé : négatif = sortie.
  IntColumn get quantite => integer()();
  IntColumn get coutUnitaire => integer().nullable()();

  /// Commande, achat ou inventaire à l'origine.
  TextColumn get reference => text().nullable()();
  TextColumn get note => text().nullable()();
  TextColumn get acteurNom => text().withDefault(const Constant(''))();
  DateTimeColumn get creeLe => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('Fournisseur')
class Fournisseurs extends Table {
  @override
  String get tableName => 'fournisseurs';

  TextColumn get id => text()();
  TextColumn get nom => text()();
  TextColumn get telephone => text().nullable()();
  BoolColumn get actif => boolean().withDefault(const Constant(true))();

  @override
  Set<Column> get primaryKey => {id};
}

/// Réception de marchandises (bon de livraison).
@DataClassName('Achat')
class Achats extends Table {
  @override
  String get tableName => 'achats';

  TextColumn get id => text()();
  TextColumn get fournisseurId => text().nullable()();
  TextColumn get reference => text().nullable()();
  IntColumn get total => integer().withDefault(const Constant(0))();
  TextColumn get acteurNom => text().withDefault(const Constant(''))();
  DateTimeColumn get creeLe => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('LigneAchat')
class AchatLignes extends Table {
  @override
  String get tableName => 'achat_lignes';

  TextColumn get id => text()();
  TextColumn get achatId => text().references(Achats, #id)();
  TextColumn get ingredientId => text().references(Ingredients, #id)();
  IntColumn get quantite => integer()();
  IntColumn get coutUnitaire => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Pointage du personnel : arrivée, départ.
@DataClassName('Pointage')
class Pointages extends Table {
  @override
  String get tableName => 'pointages';

  TextColumn get id => text()();
  TextColumn get personnelId => text()();
  TextColumn get nomPersonnel => text()();
  DateTimeColumn get entreLe => dateTime()();
  DateTimeColumn get sortieLe => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Appareils appairés au réseau local (téléphones des serveurs, écrans
/// cuisine). On ne garde que le HASH du jeton.
@DataClassName('Appareil')
class Appareils extends Table {
  @override
  String get tableName => 'appareils';

  TextColumn get id => text()();
  TextColumn get nom => text()();

  /// `serveur` ou `cuisine`.
  TextColumn get genre => text()();
  TextColumn get jetonHash => text()();
  TextColumn get stationId => text().nullable()();
  BoolColumn get actif => boolean().withDefault(const Constant(true))();
  DateTimeColumn get creeLe => dateTime()();
  DateTimeColumn get vuLe => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

@DriftDatabase(
  tables: [
    Restaurants,
    SalleTables,
    Categories,
    Products,
    Servers,
    HappyHours,
    Orders,
    OrderItems,
    Payments,
    CaisseSessions,
    CaisseMouvements,
    CaisseOperations,
    SyncOutbox,
    Stations,
    PrintJobs,
    Reglages,
    Remboursements,
    Ingredients,
    Recettes,
    MouvementsStock,
    Fournisseurs,
    Achats,
    AchatLignes,
    Pointages,
    Appareils,
  ],
)
class CaisseDb extends _$CaisseDb {
  CaisseDb(super.e);

  @override
  int get schemaVersion => 4;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onUpgrade: (m, de, vers) async {
      if (de < 2) {
        await m.createTable(stations);
        await m.createTable(printJobs);
        await m.createTable(reglages);
        await m.addColumn(caisseSessions, caisseSessions.fermeePar);
        await m.addColumn(caisseSessions, caisseSessions.note);
        await m.addColumn(caisseSessions, caisseSessions.rapportFige);
        await m.addColumn(orderItems, orderItems.quantiteEnvoyee);
      }
      if (de < 3) {
        // Remboursements, stock, pointage, appareils du réseau local, options.
        await m.createTable(remboursements);
        await m.createTable(ingredients);
        await m.createTable(recettes);
        await m.createTable(mouvementsStock);
        await m.createTable(fournisseurs);
        await m.createTable(achats);
        await m.createTable(achatLignes);
        await m.createTable(pointages);
        await m.createTable(appareils);
        await m.addColumn(products, products.variantes);
        await m.addColumn(products, products.supplements);
      }
      if (de < 4) {
        await m.addColumn(orderItems, orderItems.quantitePrete);
      }
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}
