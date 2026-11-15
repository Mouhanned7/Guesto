# guesto_core

Règles métier de la caisse Guesto en **Dart pur** (aucune dépendance Flutter, aucune base). Port des fonctions SQL de la branche `10/9Brache`, décrites dans [`caisse_reference/INVENTAIRE-REGLES-SQL.md`](../../caisse_reference/INVENTAIRE-REGLES-SQL.md).

| Fichier | Reprend |
|---|---|
| `money.dart` | arrondi Postgres (demi vers l'extérieur), millimes, formatage `7.000` |
| `lignes.dart` | `recalculer_total_commande` |
| `tva.dart` | `order_tva` (prorata de la remise de note) |
| `repartition.dart` | `note_repartition` |
| `prix.dart`, `happy_hour.dart` | `prix_effectif`, `remise_happy_hour` |
| `rapport_caisse.dart` | arithmétique de `caisse_rapport`, numéro Z |
| `statut_commande.dart` | `enforce_order_transition`, parcours réglable (`nextManualStep` du web) |
| `gestes.dart` | gardes et décisions : remises, annulations, `encaisser`, canal, PIN, session |

```bash
cd packages/guesto_core
dart pub get
dart analyze      # doit finir sur « No issues found! »
dart test         # rejoue aussi caisse_reference/cas-de-test.json
```

Conventions : montants en **millimes entiers** (jamais de `double`) ; pourcentages et taux en **centièmes de pour cent** (19,00 % = `1900`) ; messages d'erreur identiques au SQL.

## Ce que ce paquet ne fait pas (volontairement)

- **Aucun accès aux données** : lire l'état, appeler ces fonctions, écrire le résultat dans une seule transaction, c'est la couche de stockage (étape 2).
- **Pas de droits** : `_peut_geste_caisse` dépend de l'identité (PIN, rôle), pas des montants.
- **Les comportements suspects du SQL sont reproduits tels quels** et signalés en commentaire (TVA sans frais de livraison, parts de note sans rattrapage du résidu, remboursement d'une commande payée…). Ils se corrigent ici une fois tranchés ; chaque décision ajoute un cas à `cas-de-test.json`.
