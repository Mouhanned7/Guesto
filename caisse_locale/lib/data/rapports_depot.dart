import 'dart:io';

import 'package:drift/drift.dart';
import 'package:guesto_core/guesto_core.dart';

import 'base.dart';
import 'catalogue.dart';
import 'commandes_depot.dart';
import 'depot_base.dart';

class LigneJour {
  const LigneJour({
    required this.jour,
    required this.tickets,
    required this.total,
  });

  /// `2026-11-15`, à l'heure du restaurant.
  final String jour;
  final int tickets;
  final int total;
  int get panierMoyen => tickets == 0 ? 0 : divRound(total, tickets);
}

class LigneProduit {
  const LigneProduit({
    required this.nom,
    required this.quantite,
    required this.ca,
  });
  final String nom;
  final int quantite;
  final int ca;
}

class LigneSimple {
  const LigneSimple({
    required this.libelle,
    required this.nombre,
    required this.total,
  });
  final String libelle;
  final int nombre;
  final int total;
}

class SyntheseVentes {
  const SyntheseVentes({
    required this.tickets,
    required this.ca,
    required this.couverts,
    required this.remises,
    required this.offerts,
    required this.annulationsNombre,
    required this.annulationsValeur,
    required this.remboursements,
    required this.pourboires,
  });

  final int tickets;

  /// Somme des notes payées, remboursements DÉDUITS.
  final int ca;
  final int couverts;
  final int remises;
  final int offerts;
  final int annulationsNombre;
  final int annulationsValeur;
  final int remboursements;
  final int pourboires;

  int get panierMoyen => tickets == 0 ? 0 : divRound(ca, tickets);
}

class TicketResume {
  const TicketResume({
    required this.commande,
    required this.tableLabel,
    required this.serveur,
  });
  final Commande commande;
  final String tableLabel;
  final String serveur;
}

/// Rapports de gestion, historique des tickets et export comptable. Toutes les
/// périodes sont des intervalles `[du, au[` d'instants UTC ; les jours se lisent
/// à l'heure du restaurant.
class RapportsDepot extends DepotBase {
  RapportsDepot(super.db, this.catalogue, this.commandes, {super.horloge});

  final Catalogue catalogue;
  final CommandesDepot commandes;

  Duration get _decalage =>
      decalageFuseau(catalogue.restaurant?.fuseau ?? 'Africa/Tunis');

  /// Bornes UTC du jour local contenant [instant] : `[minuit local, minuit suivant[`.
  (DateTime, DateTime) jourLocal(DateTime instant) {
    final l = instant.toUtc().add(_decalage);
    final minuitLocal = DateTime.utc(l.year, l.month, l.day);
    final du = minuitLocal.subtract(_decalage);
    return (du, du.add(const Duration(days: 1)));
  }

  Future<List<Commande>> _payees(DateTime du, DateTime au) =>
      (db.select(db.orders)
            ..where(
              (o) =>
                  o.statut.equals('paid') &
                  o.payeLe.isBiggerOrEqualValue(du) &
                  o.payeLe.isSmallerThanValue(au),
            )
            ..orderBy([(o) => OrderingTerm.asc(o.payeLe)]))
          .get();

  Future<List<LigneCommandeLocale>> _lignesDe(Iterable<String> ids) async {
    if (ids.isEmpty) return const [];
    return (db.select(
      db.orderItems,
    )..where((l) => l.commandeId.isIn(ids.toList()))).get();
  }

  Future<List<RemboursementLocal>> _rembs(DateTime du, DateTime au) =>
      (db.select(db.remboursements)..where(
            (r) =>
                r.creeLe.isBiggerOrEqualValue(du) &
                r.creeLe.isSmallerThanValue(au),
          ))
          .get();

  String _jour(DateTime t) {
    final l = t.toUtc().add(_decalage);
    return '${l.year}-${l.month.toString().padLeft(2, '0')}-${l.day.toString().padLeft(2, '0')}';
  }

  // ── Synthèse ──────────────────────────────────────────────────────────────

  Future<SyntheseVentes> synthese(
    DateTime du,
    DateTime au, {
    Acteur? acteur,
  }) async {
    exiger(acteur, ActionCaisse.consulterRapports);
    final notes = await _payees(du, au);
    final lignes = await _lignesDe(notes.map((n) => n.id));
    final rembs = await _rembs(du, au);
    final paiements =
        await (db.select(db.payments)..where(
              (p) =>
                  p.etat.equals('succeeded') &
                  p.creeLe.isBiggerOrEqualValue(du) &
                  p.creeLe.isSmallerThanValue(au),
            ))
            .get();

    var remises = notes.fold<int>(0, (s, n) => s + n.remiseMontant);
    var offerts = 0;
    var annN = 0;
    var annV = 0;
    for (final l in lignes) {
      if (l.rejetee) {
        annN++;
        annV += l.prixUnitaire * l.quantite;
      } else if (l.offert) {
        offerts += l.prixUnitaire * l.quantite;
      } else {
        remises += l.remise;
      }
    }
    final remb = rembs.fold<int>(0, (s, r) => s + r.montant);
    return SyntheseVentes(
      tickets: notes.length,
      ca: notes.fold<int>(0, (s, n) => s + n.total) - remb,
      couverts: notes.fold<int>(0, (s, n) => s + n.couverts),
      remises: remises,
      offerts: offerts,
      annulationsNombre: annN,
      annulationsValeur: annV,
      remboursements: remb,
      pourboires: paiements.fold<int>(0, (s, p) => s + p.pourboire),
    );
  }

  // ── Découpages ────────────────────────────────────────────────────────────

  Future<List<LigneJour>> parJour(
    DateTime du,
    DateTime au, {
    Acteur? acteur,
  }) async {
    exiger(acteur, ActionCaisse.consulterRapports);
    final jours = <String, ({int n, int t})>{};
    for (final n in await _payees(du, au)) {
      final k = _jour(n.payeLe!);
      final e = jours[k];
      jours[k] = (n: (e?.n ?? 0) + 1, t: (e?.t ?? 0) + n.total);
    }
    for (final r in await _rembs(du, au)) {
      final k = _jour(r.creeLe);
      final e = jours[k];
      jours[k] = (n: e?.n ?? 0, t: (e?.t ?? 0) - r.montant);
    }
    return [
      for (final k in jours.keys.toList()..sort())
        LigneJour(jour: k, tickets: jours[k]!.n, total: jours[k]!.t),
    ];
  }

  /// Par produit, d'après les LIGNES (après remise de ligne et « offert »,
  /// avant remise de note). Les plus vendues en premier.
  Future<List<LigneProduit>> parProduit(
    DateTime du,
    DateTime au, {
    Acteur? acteur,
  }) async {
    exiger(acteur, ActionCaisse.consulterRapports);
    final notes = await _payees(du, au);
    final parNom = <String, ({int q, int ca})>{};
    for (final l in await _lignesDe(notes.map((n) => n.id))) {
      if (l.rejetee) continue;
      final net = LigneCommande(
        prixUnitaire: l.prixUnitaire,
        quantite: l.quantite,
        remise: l.remise,
        offerte: l.offert,
      ).net;
      final e = parNom[l.nom];
      parNom[l.nom] = (q: (e?.q ?? 0) + l.quantite, ca: (e?.ca ?? 0) + net);
    }
    return [
      for (final e in parNom.entries)
        LigneProduit(nom: e.key, quantite: e.value.q, ca: e.value.ca),
    ]..sort((a, b) => b.ca.compareTo(a.ca));
  }

  Future<List<LigneSimple>> parCategorie(
    DateTime du,
    DateTime au, {
    Acteur? acteur,
  }) async {
    exiger(acteur, ActionCaisse.consulterRapports);
    final notes = await _payees(du, au);
    final noms = {
      for (final c in await db.select(db.categories).get()) c.id: c.nom,
    };
    final m = <String, ({int n, int t})>{};
    for (final l in await _lignesDe(notes.map((n) => n.id))) {
      if (l.rejetee) continue;
      final cat = l.produitId == null
          ? null
          : catalogue.produit(l.produitId!)?.categorieId;
      final lib = noms[cat] ?? 'Autres';
      final net = LigneCommande(
        prixUnitaire: l.prixUnitaire,
        quantite: l.quantite,
        remise: l.remise,
        offerte: l.offert,
      ).net;
      final e = m[lib];
      m[lib] = (n: (e?.n ?? 0) + l.quantite, t: (e?.t ?? 0) + net);
    }
    return [
      for (final e in m.entries)
        LigneSimple(libelle: e.key, nombre: e.value.n, total: e.value.t),
    ]..sort((a, b) => b.total.compareTo(a.total));
  }

  Future<List<LigneSimple>> parServeur(
    DateTime du,
    DateTime au, {
    Acteur? acteur,
  }) async {
    exiger(acteur, ActionCaisse.consulterRapports);
    final noms = {
      for (final s in await db.select(db.servers).get()) s.id: s.nom,
    };
    final m = <String, ({int n, int t})>{};
    for (final n in await _payees(du, au)) {
      final lib = noms[n.serveurId] ?? 'Non identifié';
      final e = m[lib];
      m[lib] = (n: (e?.n ?? 0) + 1, t: (e?.t ?? 0) + n.total);
    }
    return [
      for (final e in m.entries)
        LigneSimple(libelle: e.key, nombre: e.value.n, total: e.value.t),
    ]..sort((a, b) => b.total.compareTo(a.total));
  }

  /// Par moyen de paiement : règlements encaissés, remboursements déduits.
  Future<List<LigneSimple>> parMoyen(
    DateTime du,
    DateTime au, {
    Acteur? acteur,
  }) async {
    exiger(acteur, ActionCaisse.consulterRapports);
    final m = <String, ({int n, int t})>{};
    for (final p
        in await (db.select(db.payments)..where(
              (p) =>
                  p.etat.equals('succeeded') &
                  p.creeLe.isBiggerOrEqualValue(du) &
                  p.creeLe.isSmallerThanValue(au),
            ))
            .get()) {
      final e = m[p.moyen];
      m[p.moyen] = (n: (e?.n ?? 0) + 1, t: (e?.t ?? 0) + p.montant);
    }
    for (final r in await _rembs(du, au)) {
      final e = m[r.moyen];
      m[r.moyen] = (n: e?.n ?? 0, t: (e?.t ?? 0) - r.montant);
    }
    return [
      for (final e in m.entries)
        LigneSimple(libelle: e.key, nombre: e.value.n, total: e.value.t),
    ]..sort((a, b) => b.total.compareTo(a.total));
  }

  /// Par heure de la journée (heure du restaurant) : savoir quand on vend.
  Future<List<LigneSimple>> parHeure(
    DateTime du,
    DateTime au, {
    Acteur? acteur,
  }) async {
    exiger(acteur, ActionCaisse.consulterRapports);
    final m = <int, ({int n, int t})>{};
    for (final n in await _payees(du, au)) {
      final h = n.payeLe!.toUtc().add(_decalage).hour;
      final e = m[h];
      m[h] = (n: (e?.n ?? 0) + 1, t: (e?.t ?? 0) + n.total);
    }
    return [
      for (final h in m.keys.toList()..sort())
        LigneSimple(
          libelle: '${h.toString().padLeft(2, '0')} h',
          nombre: m[h]!.n,
          total: m[h]!.t,
        ),
    ];
  }

  // ── Historique des tickets ────────────────────────────────────────────────

  /// Tickets récents, filtrables par période, statut, numéro ou table.
  Future<List<TicketResume>> tickets({
    DateTime? du,
    DateTime? au,
    String? statut,
    String? recherche,
    int limite = 200,
    Acteur? acteur,
  }) async {
    exiger(acteur, ActionCaisse.reimprimerTicket);
    final q = db.select(db.orders)
      ..where((o) {
        Expression<bool> c = const Constant(true);
        if (du != null) c = c & o.creeLe.isBiggerOrEqualValue(du);
        if (au != null) c = c & o.creeLe.isSmallerThanValue(au);
        if (statut != null) c = c & o.statut.equals(statut);
        return c;
      })
      ..orderBy([
        (o) => OrderingTerm.desc(o.creeLe),
        (_) => OrderingTerm.desc(const CustomExpression<int>('rowid')),
      ])
      ..limit(limite);
    final tables = {
      for (final t in await db.select(db.salleTables).get()) t.id: t.label,
    };
    final noms = {
      for (final s in await db.select(db.servers).get()) s.id: s.nom,
    };
    final cherche = recherche?.trim().toLowerCase() ?? '';
    return [
      for (final o in await q.get())
        if (cherche.isEmpty ||
            numeroAffiche(o).toLowerCase() == cherche ||
            '${o.numero}' == cherche ||
            (tables[o.tableId] ?? '').toLowerCase().contains(cherche))
          TicketResume(
            commande: o,
            tableLabel: tables[o.tableId] ?? '?',
            serveur: noms[o.serveurId] ?? '',
          ),
    ];
  }

  // ── Export comptable (voie B) ─────────────────────────────────────────────

  static String _csv(Object? v) {
    final s = '${v ?? ''}';
    return s.contains(';') || s.contains('"') || s.contains('\n')
        ? '"${s.replaceAll('"', '""')}"'
        : s;
  }

  static String _hms(DateTime t, Duration d) {
    final l = t.toUtc().add(d);
    String d2(int n) => n.toString().padLeft(2, '0');
    return '${l.year}-${d2(l.month)}-${d2(l.day)} ${d2(l.hour)}:${d2(l.minute)}:${d2(l.second)}';
  }

  /// UNE ligne par ticket payé, pour la caisse HOMOLOGUÉE ou le comptable : le
  /// ticket fiscal sort de la caisse homologuée (voie B) ; ce fichier sert à
  /// rapprocher les deux. Séparateur `;`, décimale `.`, montants en dinars à 3
  /// décimales. TVA ventilée aux taux de 7 %, 13 % et 19 % (les autres taux dans
  /// `autres_ttc`).
  Future<String> csvVentes(DateTime du, DateTime au, {Acteur? acteur}) async {
    exiger(acteur, ActionCaisse.consulterRapports);
    final noms = {
      for (final s in await db.select(db.servers).get()) s.id: s.nom,
    };
    final tables = {
      for (final t in await db.select(db.salleTables).get()) t.id: t.label,
    };
    final b = StringBuffer()
      ..writeln(
        'date_heure;ticket;table;serveur;canal;total_ttc;remise_note;frais_livraison;'
        'ht_7;tva_7;ht_13;tva_13;ht_19;tva_19;autres_ttc;especes;carte;autres_moyens;pourboire;rembourse',
      );
    for (final n in await _payees(du, au)) {
      final v = await commandes.ventilation(n.id);
      String ht(int taux) => formaterMillimes(
        v
            .where((x) => x.tauxCentiemes == taux)
            .fold<int>(0, (s, x) => s + x.baseHt),
      );
      String tva(int taux) => formaterMillimes(
        v
            .where((x) => x.tauxCentiemes == taux)
            .fold<int>(0, (s, x) => s + x.montantTva),
      );
      final autres = v
          .where(
            (x) =>
                x.tauxCentiemes != 700 &&
                x.tauxCentiemes != 1300 &&
                x.tauxCentiemes != 1900,
          )
          .fold<int>(0, (s, x) => s + x.ttc);
      final paiements =
          await (db.select(db.payments)..where(
                (p) => p.commandeId.equals(n.id) & p.etat.equals('succeeded'),
              ))
              .get();
      int moyen(bool Function(String) f) => paiements
          .where((p) => f(p.moyen))
          .fold<int>(0, (s, p) => s + p.montant);
      final rembs = await (db.select(
        db.remboursements,
      )..where((r) => r.commandeId.equals(n.id))).get();
      b.writeln(
        [
          _hms(n.payeLe!, _decalage),
          numeroAffiche(n),
          tables[n.tableId] ?? '',
          noms[n.serveurId] ?? '',
          n.canal,
          formaterMillimes(n.total),
          formaterMillimes(n.remiseMontant),
          formaterMillimes(n.fraisLivraison),
          ht(700),
          tva(700),
          ht(1300),
          tva(1300),
          ht(1900),
          tva(1900),
          formaterMillimes(autres),
          formaterMillimes(moyen((m) => m == 'cash')),
          formaterMillimes(moyen((m) => m == 'card')),
          formaterMillimes(moyen((m) => m != 'cash' && m != 'card')),
          formaterMillimes(paiements.fold<int>(0, (s, p) => s + p.pourboire)),
          formaterMillimes(rembs.fold<int>(0, (s, r) => s + r.montant)),
        ].map(_csv).join(';'),
      );
    }
    return b.toString();
  }

  /// UNE ligne par article vendu (détail des tickets).
  Future<String> csvLignes(DateTime du, DateTime au, {Acteur? acteur}) async {
    exiger(acteur, ActionCaisse.consulterRapports);
    final notes = await _payees(du, au);
    final b = StringBuffer()
      ..writeln(
        'date_heure;ticket;produit;note;quantite;prix_unitaire;remise;offert;tva_taux;total_ligne',
      );
    for (final n in notes) {
      for (final l in await commandes.lignes(n.id)) {
        if (l.rejetee) continue;
        final net = LigneCommande(
          prixUnitaire: l.prixUnitaire,
          quantite: l.quantite,
          remise: l.remise,
          offerte: l.offert,
        ).net;
        b.writeln(
          [
            _hms(n.payeLe!, _decalage),
            numeroAffiche(n),
            l.nom,
            l.note ?? '',
            l.quantite,
            formaterMillimes(l.prixUnitaire),
            formaterMillimes(l.remise),
            l.offert ? 'oui' : 'non',
            '${l.tauxTva ~/ 100}.${(l.tauxTva % 100).toString().padLeft(2, '0')}',
            formaterMillimes(net),
          ].map(_csv).join(';'),
        );
      }
    }
    return b.toString();
  }

  /// Écrit les deux fichiers dans [dossier] (`ventes-AAAA-MM-JJ.csv`, `lignes-…`).
  Future<List<File>> exporter(
    Directory dossier,
    DateTime du,
    DateTime au, {
    Acteur? acteur,
  }) async {
    final ventes = await csvVentes(du, au, acteur: acteur);
    final lignes = await csvLignes(du, au, acteur: acteur);
    await dossier.create(recursive: true);
    final jour = _jour(du);
    final f1 = File('${dossier.path}${Platform.pathSeparator}ventes-$jour.csv');
    final f2 = File('${dossier.path}${Platform.pathSeparator}lignes-$jour.csv');
    // BOM UTF-8 : Excel ouvre ainsi les accents correctement.
    await f1.writeAsString('﻿$ventes');
    await f2.writeAsString('﻿$lignes');
    return [f1, f2];
  }
}
