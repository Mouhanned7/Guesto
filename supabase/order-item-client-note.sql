-- ============================================================
-- Guesto — COMMENTAIRE PAR PLAT (et non plus seulement par commande)
-- ------------------------------------------------------------
-- Le convive peut attacher une consigne à UNE ligne précise de son panier
-- (« sans oignons », « bien cuit », « allergie arachide ») : appui long sur
-- le plat dans /panier. Deux plats identiques peuvent donc porter deux
-- consignes différentes.
--
-- Pourquoi une COLONNE À PART et non `order_items.note` :
--   · `note` est GÉNÉRÉE par le système — elle porte le type choisi et les
--     suppléments (« Fraise, + Nutella ») et sert d'IDENTITÉ DE LIGNE dans
--     `addToCart` (deux notes différentes = deux lignes). Y mêler du texte
--     libre ferait dépendre l'identité d'une ligne d'un commentaire ;
--   · une consigne peut être une ALLERGIE : elle mérite son champ, pour que
--     la cuisine puisse la mettre en évidence sans la deviner dans une chaîne.
--
-- Aucune policy à ajouter : « items : membres gèrent tant que sélection »
-- (schema.sql) couvre déjà l'UPDATE de n'importe quelle colonne par le
-- convive tant que la commande est en `selection` / `pending_confirmation`.
--
-- À exécuter dans Supabase : SQL Editor → coller → Run. Idempotent.
-- ============================================================

alter table order_items
  add column if not exists client_note text;

comment on column order_items.client_note is
  'Consigne libre du convive pour CE plat (appui long dans le panier). Distincte de `note`, qui porte le type et les suppléments choisis.';

-- ============================================================
-- Vérification
-- ============================================================
--   select column_name, data_type from information_schema.columns
--    where table_name = 'order_items' and column_name = 'client_note';
--   -- attendu : 1 ligne, text
--
--   -- après un appui long + enregistrement dans le panier :
--   select product_name, note, client_note from order_items
--    order by created_at desc limit 3;
--   -- attendu : `note` inchangée (type/suppléments), `client_note` renseignée
-- ============================================================
