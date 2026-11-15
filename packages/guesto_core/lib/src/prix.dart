import 'money.dart';

/// `prix_effectif` (`happy-hour.sql:130`) : LE prix facturé d'un produit à cet
/// instant. Le plus bas entre :
///
///  * le prix de carte, ou l'offre [promo] si 0 < promo < prix ;
///  * le prix après happy hour ([happyHourCentiemes], en centièmes de pour
///    cent, 30,00 % = 3000).
///
/// Jamais cumulés. Arrondi au millime, demi vers l'extérieur.
int prixEffectif({
  required int prix,
  int? promo,
  int happyHourCentiemes = 0,
}) {
  final apresOffre =
      (promo != null && promo > 0 && promo < prix) ? promo : prix;
  // prix × (1 − hh/100), gardé en fraction pour ne pas arrondir avant de comparer.
  final apresHappyHourNumerateur = prix * (10000 - happyHourCentiemes);
  if (apresOffre * 10000 <= apresHappyHourNumerateur) return apresOffre;
  return divRound(apresHappyHourNumerateur, 10000);
}
