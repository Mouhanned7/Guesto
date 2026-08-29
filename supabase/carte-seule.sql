-- ============================================================
-- Guesto — MODE « CARTE SEULE » (fast-food, comptoir, food-truck)
-- ------------------------------------------------------------
-- Tous les établissements ne prennent pas la commande à table. Un fast-food
-- veut que le client scanne, regarde la carte, et commande AU COMPTOIR — pas
-- depuis son téléphone. Pour lui, il n'y a ni panier, ni serveur en salle, ni
-- suivi de commande : juste le menu.
--
--   menu_only = false  → commande à table (le produit complet, par défaut)
--   menu_only = true   → carte seule : panier, paiement, chat et historique
--                        disparaissent de l'app du convive
--
-- ⚠️ CE QUE CE RÉGLAGE NE FAIT PAS : il ne supprime RIEN en base. Les tables,
-- les commandes et les statuts restent exactement ce qu'ils sont — un
-- établissement qui décide plus tard de prendre les commandes à table repasse
-- le drapeau à `false` et retrouve tout, sans migration ni perte.
--
-- Il ne verrouille pas non plus le back-office : l'owner en a besoin pour
-- tenir sa carte. Ce qui disparaît, ce sont les écrans de COMMANDE du convive.
--
-- Le drapeau se règle depuis le superadmin (équipe Guesto) : c'est une
-- caractéristique de l'abonnement, pas un réglage d'ambiance.
--
-- IDEMPOTENT : relançable sans risque.
-- ============================================================

alter table restaurants
  add column if not exists menu_only boolean not null default false;

comment on column restaurants.menu_only is
  'true = carte seule (fast-food) : l''app client affiche le menu, sans panier ni commande.';

-- Aucune policy à ajouter : la colonne vit dans `restaurants`, déjà ouverte en
-- lecture publique (l'app client doit connaître le mode dès le scan) et en
-- écriture par les policies owner et is_admin().

-- ============================================================
-- Vérification
-- ============================================================
--   -- La colonne est-elle là ?
--   select column_name, column_default from information_schema.columns
--    where table_name = 'restaurants' and column_name = 'menu_only';
--
--   -- Le mode de chaque établissement :
--   select name,
--          case when menu_only then 'carte seule (fast-food)'
--               else 'commande à table' end as mode
--     from restaurants order by name;
--
--   -- Repasser un restaurant en commande à table :
--   --   update restaurants set menu_only = false where slug = '...';
-- ============================================================
