# Inventaire des règles de caisse écrites en SQL

> Étape 0 du [plan de la caisse hors ligne](../PLAN-CAISSE-HORS-LIGNE.md).
> Établi le 15/11/2026 sur la branche `10/9Brache` (commit `c205583`), par **lecture** des patchs SQL de caisse (15 lus en détail ; `consigne-article-en-attente.sql` concerne l'app client et n'est pas repris).
> **Rien n'a été exécuté** : aucun Postgres n'est disponible ici. Les cas de test sont dans [cas-de-test.json](cas-de-test.json) ; les 43 cas de calcul sont recoupés par [verifier_cas.py](verifier_cas.py) (`python3 -I verifier_cas.py`), les 78 scénarios restent à traduire en tests Dart puis à rejouer sur un Supabase de test.

## 1. Ce qu'il faut retenir

1. **~4 000 lignes de SQL** portent les règles de caisse. La caisse hors ligne doit les réécrire en Dart : SQLite n'exécute pas du PL/pgSQL.
2. **On ne sait pas quelle version d'une fonction tourne en production.** Six fonctions sont définies à plusieurs endroits, et l'ordre d'application n'est écrit nulle part (§3). Deux d'entre elles donnent des **résultats faux** si l'ordre est mauvais.
3. **J'ai trouvé 19 points à trancher** (§5) avant de porter. Quatre touchent l'argent ou la TVA (n° 1 à 4 : TVA sans les frais de livraison, parts de note qui ne somment pas au total, points de fidélité calculés sur le prix plein, remboursement après paiement). Un bloque la synchronisation (n° 17 : horodatages écrasés). Un touche la sécurité (n° 13 : PIN sans limite d'essais).
4. **Les règles de rôle sont minces** : tout serveur actif peut remiser, offrir ou annuler. Le PIN n'attribue que l'acte (§5, n° 13). Les « permissions fines » du plan sont donc du travail neuf, pas un portage.

## 2. Inventaire par domaine

`Cloud` = fonction SQL à reproduire. `Appel` : qui l'invoque aujourd'hui. Toutes sont `security definer`, et la plupart commencent par `_peut_geste_caisse(restaurant)` = *owner OU serveur actif OU admin*.

### 2.1 Montants (le cœur : à porter en premier, ce sont des fonctions pures)

| Fonction | Fichier | Règle | Cas |
|---|---|---|---|
| `recalculer_total_commande` | `canaux-de-vente.sql:82` | total = max(Σ lignes − remise de note, 0) + frais de livraison. Ligne = max(pu × qté − remise_ligne, 0), 0 si offerte, ignorée si `item_status = rejected` | TOT-01…10 |
| `order_tva` | `remises-et-annulations.sql:455` | TVA par taux, remise de note répartie **au prorata**, résidu d'arrondi retiré à la ligne de rang 1 (TTC le plus fort, taux le plus bas) | TVA-01…07 |
| `note_repartition` | `paiements-multiples.sql:90` | part de chaque convive = ses lignes − sa part de la remise de note ; restant = max(part − réglé, 0) | REP-01…05 |
| `montant_restant` | `paiements-multiples.sql:61` | max(total − Σ règlements `succeeded`, 0) | SCN-PAY-12 |
| `prix_effectif`, `prix_carte`, `remise_happy_hour` | `happy-hour.sql:96-166` | prix = le plus bas entre carte, offre (si 0 < promo < prix) et prix × (1 − happy hour). Jamais cumulés | PRIX-01…08, HH-01…10 |
| TVA par ligne | `tva.sql:80` trigger `set_order_item_tva` | taux figé à l'insertion : taux du produit, sinon taux par défaut du restaurant, sinon 19 | — |

### 2.2 Gestes sur une commande

| Fonction | Fichier | Effet et gardes | Cas |
|---|---|---|---|
| `caisse_ouvrir_vente` | `caisse-vente.sql:29` | crée la commande directement `confirmed` (le caissier *est* le membre du personnel qui confirme) | SCN-VTE-01…03 |
| `caisse_ajouter_article` | `happy-hour.sql:218` | fusionne avec la ligne de même (produit, note, prix) sinon en crée une ; prix = `prix_effectif` | SCN-ART-01…06 |
| `caisse_changer_quantite` | `edition-lignes-caisse.sql:133` | qté ≥ 1 sinon erreur ; sans effet si inchangée | SCN-ART-07…09, TOT-09/10 |
| `remise_ligne`, `remise_commande` | `remises-et-annulations.sql:193,370` | % (prioritaire) ou valeur, plafonnée au brut ; `%` hors 0-100 refusé | SCN-REM-01…06, 10…11 |
| `offrir_ligne` | idem `:264` | bascule `offert`, distinct d'une remise à 100 % | SCN-REM-07 |
| `annuler_ligne` | idem `:314` | **motif obligatoire** ; la ligne passe `rejected`, reste en base | SCN-REM-08…09 |
| `definir_canal` | `canaux-de-vente.sql:123` | sur place / à emporter / livraison ; livraison exige une adresse ; frais = paramètre, sinon défaut du restaurant | SCN-CAN-01…06 |
| `transferer_commande` | `transfert-tables.sql:32` | change de table, même restaurant | SCN-TRF-01…02 |
| `regrouper_commandes` | idem `:92` | déplace lignes et convives, **supprime** la source, refuse si la source a un règlement | SCN-TRF-03…06 |
| `marquer_rupture`, `lever_toutes_ruptures`, `produits_en_rupture` | `rupture-de-stock.sql` | bascule `is_available` + horodatage et auteur | SCN-RUP-01…03 |

### 2.3 Encaissement

| Fonction | Fichier | Effet et gardes | Cas |
|---|---|---|---|
| `encaisser` (8 paramètres) | `pourboires.sql:48` | montant par défaut = le restant ; ne peut pas le dépasser ; pourboire à part (jamais négatif, hors TVA et hors total) ; `served` + restant 0 → `paid`, sinon `payment_status` = paid/partial | SCN-PAY-01…08 |
| `annuler_encaissement` | `paiements-multiples.sql:234` | **motif obligatoire** ; le règlement passe `refunded` ; recalcule `payment_status` | SCN-PAY-09…11 |
| `pourboires_par_serveur` | `pourboires.sql:151` | cumul par serveur, espèces / autres, sur la fenêtre de la session | — |

Moyens de paiement : `cash`, `card`, `cheque_resto`, `virement` (+ `flouci`, `konnect`, `click_to_pay` du cloud). Les **points Guesto** (`points-payment.sql`) ne sont pas dans les patchs de caisse : à examiner à part.

### 2.4 Session de caisse, X et Z

| Fonction / table | Fichier | Règle | Cas |
|---|---|---|---|
| `caisse_sessions` | `caisse-sessions.sql:29` | **une seule session ouverte par restaurant** (index unique partiel) ; fond initial ≥ 0 | SCN-SES-03 |
| `caisse_mouvements` | idem `:75` | entrée / sortie d'espèces, montant > 0, motif obligatoire | SCN-SES-07 |
| `caisse_rapport` (version `pourboires.sql:189`) | idem | espèces attendues = fond + espèces + pourboires espèces + entrées − sorties ; écart = compté − attendu, nul si rien compté | RAP-01…03, SCN-SES-05…06 |
| `caisse_cloturer` | `caisse-sessions.sql:238` | réservé à l'owner ; numéro Z = max + 1 par restaurant ; **les totaux sont écrits dans la session** (Z figé) | SCN-SES-01…04 |

### 2.5 Personnel et journal

| Fonction / table | Fichier | Règle | Cas |
|---|---|---|---|
| `definir_pin_serveur` | `caisse-pin.sql:38` | 4 chiffres exactement ; haché bcrypt (`crypt`, `gen_salt('bf')`) ; unique parmi les serveurs actifs du restaurant | SCN-PIN-01…03 |
| `identifier_par_pin` | idem `:93` | appelant owner/admin ; renvoie le serveur ou rien, jamais d'erreur | SCN-PIN-04…05 |
| `_journaliser` / `caisse_operations` | `remises-et-annulations.sql:156`, `caisse-pin.sql:135` | une ligne par geste (remise, offert, annulation, encaissement, vente, canal, transfert, regroupement, rupture, ajout, quantité…), rattachée à la session ouverte | SCN-PIN-06 |

### 2.6 Cuisine et stations

| Fonction | Fichier | Règle | Cas |
|---|---|---|---|
| `station_orders` (version `cuisine-ajouts-apres-service.sql:34`) | | une ligne d'affichage **par assiette** (qté 3 → 3) ; filtre par catégories du poste (vide = tout) ; `confirmed`/`preparing`, ou `served` pour les articles ajoutés après `served_at` | SCN-STA-01…05 |
| `station_article_fait` | `stations-articles-faits.sql:224` | raye une assiette (idempotent), puis tente le passage « Prête » | SCN-STA-06…07 |
| `station_production_terminee`, `station_commande_prete` | idem `:309,355` | tout rayé → `confirmed` → `preparing` → `served` | SCN-STA-08…10 |
| `station_article_annuler` | idem `:402` | dé-raye une assiette | — |
| `stations` (+ `generate_pairing_code`) | `stations.sql` | poste = catégories + sortie (imprimante ou écran), code d'appairage à 6 caractères | — |

### 2.7 Côté cloud, utile à la synchronisation (hors patchs de caisse)

| Élément | Fichier | Conséquence pour la caisse |
|---|---|---|
| `enforce_order_transition` | `schema.sql:287`, **redéfini** par `order-cancellation.sql:41` | cycle imposé ; **pose les horodatages avec `now()`** (SCN-CLOUD-01/02). Version de `order-cancellation.sql` : `served` mène à `paid` **ou** `cancelled` (celle de `schema.sql` : `paid` seulement). `guesto_core` suit la version la plus récente, à confirmer en production |
| `distribute_loyalty_points` | `schema.sql:392` | à chaque passage à `paid` : points client 4 %, serveur 2 %, revenu Guesto 2 % (SCN-CLOUD-03) |
| `order_participants`, `payments`, `points_transactions`, `platform_revenues` | `schema.sql` | tables à répliquer ; les points et la commission se **recalculent à la synchronisation** quand la commande passe `paid` côté cloud |

## 3. Versions multiples : quelle définition tourne en production ?

Le dossier compte 50+ patchs appliqués à la main. Pour les fonctions de caisse, **la dernière jouée gagne**, et ce n'est écrit nulle part.

| Fonction | Définie dans (ordre supposé) | Version à retenir | Risque si l'ordre est inversé |
|---|---|---|---|
| `refresh_order_total` | `schema.sql:321` → `prod-fixes.sql:34` → `ajouts-a-valider.sql:31` → `remises-et-annulations.sql:116` | celle de `remises-et-annulations` (appelle `recalculer_total_commande`) | `ajouts-a-valider.sql` rejoué **après** : le total redevient `Σ unit_price × qty` — **remises, offerts et frais disparaissent en silence** |
| `recalculer_total_commande` | `remises-et-annulations.sql:87` → `canaux-de-vente.sql:82` | `canaux-de-vente` (ajoute les frais) | `remises-et-annulations` rejoué **après** : les frais de livraison sortent du total |
| `order_tva` | `tva.sql:147` → `remises-et-annulations.sql:455` | `remises-et-annulations` (prorata de la remise) | `tva.sql` rejoué **après** : la TVA ignore remises et offerts |
| `encaisser` | `paiements-multiples.sql:142` (7 paramètres) → `pourboires.sql:48` (8 paramètres, supprime l'ancienne) | `pourboires` | `paiements-multiples` rejoué **après** : la version à 7 paramètres revient à côté de celle à 8, l'appel devient ambigu et le pourboire se perd |
| `caisse_rapport` | `caisse-sessions.sql:124` → `pourboires.sql:189` | `pourboires` | `caisse-sessions` rejoué **après** : les pourboires espèces sortent des espèces attendues, l'écart de caisse est faux |
| `caisse_ajouter_article` | `edition-lignes-caisse.sql:39` → `happy-hour.sql:218` | `happy-hour` (prix effectif) | `edition-lignes-caisse` rejoué **après** : l'happy hour n'est plus appliquée en caisse |
| `station_orders` | `stations.sql:207` → `stations-articles-faits.sql:113` → `canaux-de-vente.sql:204` → `cuisine-ajouts-apres-service.sql:34` | `cuisine-ajouts-apres-service` | les ajouts après service n'apparaissent plus en cuisine |

**À faire avant de porter** (une seule fois, sur la base de production, à lire sans rien modifier) :

```sql
select 'refresh_order_total' as f, prosrc ilike '%recalculer_total_commande%' as bonne_version
  from pg_proc where proname = 'refresh_order_total'
union all select 'recalculer_total_commande (frais)', prosrc ilike '%frais_livraison%'
  from pg_proc where proname = 'recalculer_total_commande'
union all select 'order_tva (prorata)', prosrc ilike '%proratees%'
  from pg_proc where proname = 'order_tva'
union all select 'encaisser : surcharges', count(*) = 1 from pg_proc where proname = 'encaisser'
union all select 'caisse_rapport (pourboires)', prosrc ilike '%v_pb_especes%'
  from pg_proc where proname = 'caisse_rapport'
union all select 'caisse_ajouter_article (happy hour)', prosrc ilike '%prix_effectif%'
  from pg_proc where proname = 'caisse_ajouter_article'
union all select 'station_orders (après service)', prosrc ilike '%created_at > o.served_at%'
  from pg_proc where proname = 'station_orders';
```

Chaque ligne doit afficher `true`. Une ligne à `false` signifie qu'une ancienne version a pris le dessus : **le cloud ne se comporte pas comme le code lu ici**, et le portage doit viser le comportement voulu, pas celui de la production.

## 4. Règles de portage vers Dart

- **Argent en millimes entiers** (`int`). Le SQL est en `numeric(10,3)` : la conversion est exacte. Interdit : `double`.
- **Arrondi = celui de Postgres** : `round()` sur `numeric` arrondit **demi vers l'extérieur** (999,5 → 1000, −999,5 → −1000). Dart `round()` fait de même sur les `double`, mais comme on reste en entiers il faut une fonction dédiée : `divRound(a, b)` en arithmétique entière, jamais `(a / b).round()`.
- **Division par taux** : le taux est un `numeric(5,2)` (19,00 %), donc stocké en centièmes de pour cent (1900) ; `base_ht = divRound(ttc × 10000, 10000 + taux)`. Pas de `double`.
- **Une fonction SQL = une transaction locale** : le gardes, les écritures, la mise à jour du total et la ligne de journal réussissent ou échouent ensemble (c'est le cas en SQL, `regrouper_commandes` doit rester tout-ou-rien).
- **Les erreurs gardent leur texte français exact** (les messages sont affichés tels quels à l'utilisateur) : ils sont dans `cas-de-test.json`.
- **Même nom de colonne, même nom de table** que le cloud (`caisse_sessions`, `caisse_mouvements`, `caisse_operations`, `stations`, `payments`…). Cela évite une couche de traduction à la synchronisation.
- **Journal** : une ligne `caisse_operations` par geste, avec le nom affiché `Compte du restaurant` quand aucun PIN n'est saisi.
- **Ne pas avaler les erreurs** : les trois `exception when others then null/[]` du SQL (§5, n° 6 et 14) masquent des pannes ; le Dart doit les remonter.

## 5. Trouvailles : à trancher avant ou pendant le portage

Gravité : 🔴 argent, TVA ou intégrité · 🟠 comportement surprenant · 🟡 limite.

| N° | | Constat | Où | Décision à prendre |
|---|---|---|---|---|
| 1 | 🔴 | **`order_tva` ignore les frais de livraison** alors qu'ils entrent dans `total_amount`. Ventilation TVA et Z sous-déclarent toute livraison facturée (TVA-07 : 10 000 ventilés pour 13 000 dus). Le commentaire de `canaux-de-vente.sql` dit pourtant que les frais « entrent dans la TVA ». | `remises-et-annulations.sql:455` | À quel taux taxer les frais ? À valider avec l'expert-comptable. |
| 2 | 🔴 | **Les parts d'une note partagée ne somment pas au total** : chaque part est arrondie sans rattrapage du résidu (REP-04 : 3000 contre 2999), et les frais de livraison n'y figurent pas. On peut donc réclamer 1 à N/2 millimes de trop aux convives, ou ne jamais solder la note. | `paiements-multiples.sql:90` | Appliquer le même rattrapage du résidu qu'`order_tva` ; répartir ou non les frais. |
| 3 | 🔴 | **Les points de fidélité se calculent sur le prix plein** pour les clients (4 % du brut) mais **sur le prix payé** pour le serveur (2 % du total). Remises et offerts sont ignorés côté client (SCN-CLOUD-03). Taux écrits en dur. | `schema.sql:392` | Quelle base ? Et les rendre configurables, comme le dit `CLAUDE.md`. |
| 4 | 🔴 | **Rembourser après `paid` laisse une commande `paid` avec `payment_status = partial/unpaid`**, et les points et la commission déjà distribués ne sont jamais repris (SCN-PAY-09). | `paiements-multiples.sql:234` | Interdire le remboursement d'une commande `paid`, ou créer un avoir et reprendre les points. |
| 5 | 🟠 | `caisse_changer_quantite` **conserve la remise de ligne en valeur** : réduire la quantité peut la faire dépasser le brut (TOT-10, la ligne tombe à 0 sans que personne le voie). | `edition-lignes-caisse.sql:133` | Réinitialiser la remise, la recalculer au prorata, ou refuser. |
| 6 | 🟠 | `caisse_ouvrir_vente` **avale un canal invalide** et crée la vente en `sur_place` sans erreur. | `caisse-vente.sql:29` | Lever l'erreur (recommandé). |
| 7 | 🟠 | `regrouper_commandes` **perd la remise de note et les frais de la commande source**, qui est supprimée. | `transfert-tables.sql:92` | Les reporter ou les refuser. |
| 8 | 🟠 | **Variantes et suppléments ne sont pas gérés par la caisse** : `caisse_ajouter_article` facture `prix_effectif` seul. Sur l'app client, la variante va dans `order_items.note` et le supplément s'ajoute à `unit_price` côté Next.js (`order-actions.ts:370`), pas en SQL. | `happy-hour.sql:218` | Définir la règle de prix en variante / supplément, la porter (le plan 1.0 doit les vendre). |
| 9 | 🟠 | **Happy hour de fin de semaine** : le jour est testé sur l'**instant courant**. Une plage « dimanche 22:00-02:00 » s'arrête à minuit (HH-08). | `happy-hour.sql:96` | Tester le jour de **début** de la plage, ou documenter. |
| 10 | 🟠 | **Plusieurs postes couvrant la même catégorie** : un seul poste qui raye suffit pour que l'assiette compte (SCN-STA-09). | `stations-articles-faits.sql:309` | Voulu (« une assiette = un poste ») ou à corriger. |
| 11 | 🟠 | **Une commande payée d'avance** (statut `confirmed`) passe `payment_status = paid` mais garde son statut ; `encaisser` ne la passe à `paid` que si elle est `served`. Dans les patchs lus, rien ne fait ensuite `served → paid` pour une note déjà réglée (je n'ai pas cherché hors de ces patchs). Conséquence : pas de `paid_at`, donc absente de `total_ventes` du Z, et pas de points. | `pourboires.sql:48` | Qui déclenche `served → paid` pour une note déjà réglée ? À vérifier en production. |
| 12 | 🟠 | **Deux critères de date dans le rapport** : `total_ventes` utilise `orders.paid_at`, les espèces utilisent `payments.created_at`. Une commande partiellement réglée compte ses espèces mais pas sa vente (SCN-SES-05). Un rapport recalculé change si un règlement est annulé plus tard ; le Z figé, lui, ne bouge pas. | `pourboires.sql:189` | Choisir un critère unique (le règlement) ; afficher toujours les totaux **figés** d'une session clôturée. |
| 13 | 🔴 | **PIN devinable, droits inexistants** : 10 000 combinaisons, **aucune limite d'essais**, et le PIN ne contrôle aucun droit — tout serveur actif remise, offre, annule (SCN-REM-12). | `caisse-pin.sql:93`, `remises-et-annulations.sql:141` | Verrouillage après N échecs ; grille de droits par rôle (plan §4.6) ; PIN manager pour les remises. |
| 14 | 🟠 | **La ventilation TVA du Z et les pourboires sont dans un `exception when others`** : si `order_tva` échoue, le Z est clôturé avec une TVA vide, sans alerte. | `pourboires.sql:189` | Remonter l'erreur. |
| 15 | 🟡 | **« Aujourd'hui » de l'historique cuisine** commence à 00:00 UTC = 01:00 à Tunis (SCN-STA-05). | `stations-articles-faits.sql:113` | Utiliser `restaurants.fuseau`. |
| 16 | 🟡 | **Clôture Z sans contrôle** : aucune vérification qu'il ne reste pas de note ouverte ou partiellement payée. | `caisse-sessions.sql:238` | Avertir, ou refuser. |
| 17 | 🔴 | **Horodatages écrasés à la synchronisation** : `enforce_order_transition` pose `confirmed_at`, `served_at`, `paid_at`… avec `now()`. Une commande rejouée depuis la caisse perdrait ses heures réelles, donc les temps moyens du dashboard et la fenêtre du rapport Z. | `schema.sql:300` | Adapter le trigger pour accepter les horodatages d'un rejeu autorisé (le plan §5.2 le supposait déjà). |
| 18 | 🟡 | **Journal `caisse_operations`** : `on delete set null` sur `order_id`, `server_id` et `session_id` : supprimer un serveur ou regrouper une commande **efface l'attribution** de ses actes passés. Un journal d'audit ne devrait pas perdre ses liens. | `caisse-pin.sql:135` | Garder l'identifiant et le nom figés. |
| 19 | 🟡 | **`caisse_derniere_vente`** n'est autorisée qu'au personnel du restaurant mais ne filtre pas sur la session : « dernière vente » peut venir de la veille. | `caisse-vente.sql:91` | Confirmer l'intention. |

Les n° 1, 2, 3, 4, 13 et 17 sont à trancher **avec le restaurateur et l'expert-comptable** : ils décident de ce que la caisse hors ligne a le droit d'imprimer et de déclarer.

## 6. Comment s'en servir

1. Lire la base de production avec la requête du §3 : savoir quelles versions tournent vraiment.
2. Trancher les points 🔴 du §5 : chaque décision se traduit en une ligne de plus dans `cas-de-test.json` (le `attendu` voulu, à côté de l'`attendu` actuel du SQL).
3. À l'étape 1 du plan, créer `packages/guesto_core` et traduire `calculs` en tests Dart (même JSON chargé par `dart test`, mêmes valeurs) avant d'écrire les fonctions.
4. Rejouer `calculs` et `scenarios` sur un projet Supabase de test avec le SQL réel pour confirmer que ce modèle lu à la main dit vrai.
