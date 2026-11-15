import 'package:flutter/widgets.dart';

import 'base.dart';
import 'catalogue.dart';
import 'commandes_depot.dart';
import 'depot_base.dart';
import 'encaissement_depot.dart';
import 'impression_depot.dart';
import 'reglages_depot.dart';
import '../lan/serveur_lan.dart';
import 'admin_depot.dart';
import 'appareils_depot.dart';
import 'pointage_depot.dart';
import 'rapports_depot.dart';
import 'sauvegarde_depot.dart';
import 'stock_depot.dart';
import 'tickets_depot.dart';
import '../sync/boucle_sync.dart';
import '../sync/liaison_cloud.dart';
import '../sync/moteur_sync.dart';
import 'personnel_depot.dart';
import 'session_depot.dart';

/// Tout ce dont les écrans ont besoin, assemblé une fois au démarrage.
class Services {
  Services(this.db, {Horloge? horloge}) {
    catalogue = Catalogue(db);
    personnel = PersonnelDepot(db, horloge: horloge);
    reglages = ReglagesDepot(db, horloge: horloge);
    impression = ImpressionDepot(db, reglages, horloge: horloge);
    commandes = CommandesDepot(db, catalogue, horloge: horloge);
    session = SessionDepot(db, commandes, horloge: horloge);
    encaissement = EncaissementDepot(
      db,
      commandes,
      horloge: horloge,
      impression: impression,
    );
    tickets = TicketsDepot(
      db,
      commandes,
      session,
      impression,
      reglages,
      catalogue,
      horloge: horloge,
    );
    stock = StockDepot(db, commandes, catalogue, horloge: horloge);
    admin = AdminDepot(db, catalogue, reglages, horloge: horloge);
    appareils = AppareilsDepot(db, horloge: horloge);
    lan = ServeurLan(this);
    pointage = PointageDepot(db, horloge: horloge);
    rapports = RapportsDepot(db, catalogue, commandes, horloge: horloge);
    sauvegarde = SauvegardeDepot(db, horloge: horloge);
    file = FileImpression(impression);
    cloud = CloudProxy();
    liaison = LiaisonCloud(cloud, reglages);
    moteur = MoteurSync(db, cloud, reglages, catalogue, horloge: horloge);
    boucle = BoucleSync(moteur);
    this.horloge = horloge ?? horlogeSysteme;
  }

  final CaisseDb db;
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
  late final ServeurLan lan;
  late final AppareilsDepot appareils;
  late final PointageDepot pointage;
  late final RapportsDepot rapports;
  late final SauvegardeDepot sauvegarde;
  late final FileImpression file;
  late final CloudProxy cloud;
  late final LiaisonCloud liaison;
  late final MoteurSync moteur;
  late final BoucleSync boucle;
  late final Horloge horloge;

  /// La personne connectée par PIN ; `null` = écran de verrouillage.
  final ValueNotifier<Acteur?> acteur = ValueNotifier(null);
}

class ServicesScope extends InheritedWidget {
  const ServicesScope({
    super.key,
    required this.services,
    required super.child,
  });

  final Services services;

  static Services of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ServicesScope>()!.services;

  @override
  bool updateShouldNotify(ServicesScope old) => services != old.services;
}
