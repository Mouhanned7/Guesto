import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:guesto_caisse/data/base.dart';
import 'package:guesto_caisse/data/catalogue.dart';
import 'package:guesto_caisse/data/commandes_depot.dart';
import 'package:guesto_caisse/data/demo.dart';
import 'package:guesto_caisse/data/encaissement_depot.dart';
import 'package:guesto_caisse/data/impression_depot.dart';
import 'package:guesto_caisse/data/reglages_depot.dart';
import 'package:guesto_caisse/data/admin_depot.dart';
import 'package:guesto_caisse/data/pointage_depot.dart';
import 'package:guesto_caisse/data/rapports_depot.dart';
import 'package:guesto_caisse/data/sauvegarde_depot.dart';
import 'package:guesto_caisse/data/stock_depot.dart';
import 'package:guesto_caisse/data/tickets_depot.dart';
import 'package:guesto_caisse/impression/transports.dart';
import 'package:guesto_caisse/data/personnel_depot.dart';
import 'package:guesto_caisse/data/session_depot.dart';

/// Une caisse complète en mémoire, avec une horloge que le test pilote.
class Banc {
  Banc._(this.db, this.maintenant);

  final CaisseDb db;
  DateTime maintenant;

  late final Catalogue catalogue;
  late final PersonnelDepot personnel;
  late final SessionDepot session;
  late final CommandesDepot commandes;
  late final EncaissementDepot encaissement;
  late final ReglagesDepot reglages;
  late final ImpressionDepot impression;
  late final TicketsDepot tickets;
  late final StockDepot stock;
  late final AdminDepot admin;
  late final PointageDepot pointage;
  late final RapportsDepot rapports;
  late final SauvegardeDepot sauvegarde;

  /// Imprimantes « mémoire » de CE banc, par configuration (`memoire:cuisine`…).
  final Map<String, TransportMemoire> imprimantes = {};
  TransportMemoire imprimante(String configuration) =>
      imprimantes.putIfAbsent(configuration, TransportMemoire.new);

  void avancerDe(Duration d) => maintenant = maintenant.add(d);

  /// 10:00 UTC = 11:00 à Tunis : hors happy hour de la démo (17:00-19:00).
  static Future<Banc> creer({DateTime? heure, bool demo = true}) async {
    final b = Banc._(
      CaisseDb(
        DatabaseConnection(
          NativeDatabase.memory(),
          closeStreamsSynchronously: true,
        ),
      ),
      heure ?? DateTime.utc(2026, 11, 15, 10),
    );
    if (demo) await chargerDemoSiVide(b.db, logRoundsPin: 4);
    b.catalogue = Catalogue(b.db);
    await b.catalogue.charger();
    DateTime h() => b.maintenant;
    b.personnel = PersonnelDepot(b.db, horloge: h);
    b.reglages = ReglagesDepot(b.db, horloge: h);
    b.impression = ImpressionDepot(
      b.db,
      b.reglages,
      horloge: h,
      fabrique: (c) => c.isEmpty ? const TransportAucun() : b.imprimante(c),
    );
    b.commandes = CommandesDepot(b.db, b.catalogue, horloge: h);
    b.session = SessionDepot(b.db, b.commandes, horloge: h);
    b.encaissement = EncaissementDepot(
      b.db,
      b.commandes,
      horloge: h,
      impression: b.impression,
    );
    b.tickets = TicketsDepot(
      b.db,
      b.commandes,
      b.session,
      b.impression,
      b.reglages,
      b.catalogue,
      horloge: h,
    );
    b.stock = StockDepot(b.db, b.commandes, b.catalogue, horloge: h);
    b.admin = AdminDepot(b.db, b.catalogue, b.reglages, horloge: h);
    b.pointage = PointageDepot(b.db, horloge: h);
    b.rapports = RapportsDepot(b.db, b.catalogue, b.commandes, horloge: h);
    b.sauvegarde = SauvegardeDepot(b.db, horloge: h);
    return b;
  }

  Future<void> fermer() => db.close();

  Future<int> compter(String table) async {
    final r = await db
        .customSelect('SELECT COUNT(*) AS n FROM $table')
        .getSingle();
    return r.read<int>('n');
  }
}
