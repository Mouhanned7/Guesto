/// Plage de remise automatique (`happy_hours`, `happy-hour.sql:36`).
class PlageHappyHour {
  const PlageHappyHour({
    required this.debut,
    required this.fin,
    required this.pourcentCentiemes,
    this.jours = const {},
    this.categories = const {},
    this.actif = true,
  });

  /// Lit « HH:MM » (ou « HH:MM:SS »).
  factory PlageHappyHour.depuisTexte({
    required String debut,
    required String fin,
    required int pourcentCentiemes,
    Set<int> jours = const {},
    Set<String> categories = const {},
    bool actif = true,
  }) =>
      PlageHappyHour(
        debut: _heure(debut),
        fin: _heure(fin),
        pourcentCentiemes: pourcentCentiemes,
        jours: jours,
        categories: categories,
        actif: actif,
      );

  /// Heure de début / fin, comme durée depuis minuit (`time` SQL).
  final Duration debut;
  final Duration fin;

  /// 20,00 % = 2000. Le schéma borne à ]0 ; 90].
  final int pourcentCentiemes;

  /// 0 = dimanche … 6 = samedi. VIDE = tous les jours.
  final Set<int> jours;

  /// VIDE = toutes les catégories.
  final Set<String> categories;
  final bool actif;
}

Duration _heure(String texte) {
  final p = texte.split(':').map(int.parse).toList();
  return Duration(hours: p[0], minutes: p[1], seconds: p.length > 2 ? p[2] : 0);
}

/// `remise_happy_hour` (`happy-hour.sql:96`) : la remise la plus forte parmi
/// les plages actives à cet instant, 0 si aucune. Jamais cumulées.
///
/// [heureLocale] est l'heure MURALE du restaurant (le SQL utilise
/// `now() at time zone restaurants.fuseau`). L'appelant la convertit : ce
/// paquet n'embarque pas de base de fuseaux. `Africa/Tunis` vaut UTC+1 toute
/// l'année depuis 2008, sans heure d'été.
///
/// Règles reproduites telles quelles :
///  * bornes INCLUSIVES (20:00:00 est encore dans « 18:00-20:00 ») ;
///  * une plage qui franchit minuit (22:00-02:00) est permise ;
///  * DÉCISION (trouvaille n° 9) : le jour est celui du DÉBUT de la plage.
///    « dimanche 22:00-02:00 » continue donc après minuit, le lundi à 01:30 ;
///    le SQL d'origine testait le jour de l'instant courant et s'arrêtait à
///    minuit.
int remiseHappyHour(
  Iterable<PlageHappyHour> plages, {
  required String categorie,
  required DateTime heureLocale,
}) {
  final maintenant = Duration(
    hours: heureLocale.hour,
    minutes: heureLocale.minute,
    seconds: heureLocale.second,
    milliseconds: heureLocale.millisecond,
    microseconds: heureLocale.microsecond,
  );
  final jourCourant =
      heureLocale.weekday % 7; // Dart : lundi = 1 … dimanche = 7
  final jourVeille = (jourCourant + 6) % 7;

  var meilleure = 0;
  for (final p in plages) {
    if (!p.actif) continue;
    if (p.categories.isNotEmpty && !p.categories.contains(categorie)) continue;
    final franchitMinuit = p.debut > p.fin;
    // Après minuit, une plage qui franchit minuit appartient à la veille.
    final jour =
        franchitMinuit && maintenant <= p.fin ? jourVeille : jourCourant;
    if (p.jours.isNotEmpty && !p.jours.contains(jour)) continue;
    final dedans = !franchitMinuit
        ? (maintenant >= p.debut && maintenant <= p.fin)
        : (maintenant >= p.debut || maintenant <= p.fin);
    if (dedans && p.pourcentCentiemes > meilleure) {
      meilleure = p.pourcentCentiemes;
    }
  }
  return meilleure;
}
