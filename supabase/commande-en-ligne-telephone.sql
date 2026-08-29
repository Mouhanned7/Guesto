-- ============================================================
-- Guesto — NUMÉRO DE RAPPEL POUR LES COMMANDES « EN LIGNE »
-- ------------------------------------------------------------
-- Une commande passée depuis la table « En ligne » (lien partagé, QR d'une
-- vitrine, étiquette d'un plat) peut venir de quelqu'un qui n'est PAS dans la
-- salle. Le restaurant n'a alors aucun moyen de le joindre : ni table où se
-- rendre, ni compte, ni téléphone — la commande arrive en cuisine sans que
-- personne puisse dire quand elle sera retirée, ni la confirmer.
--
-- Le convive laisse donc un numéro au moment de l'envoi. Il s'affiche avec la
-- commande dans le back-office et dans l'App Serveur.
--
-- FACULTATIF par nature : quelqu'un déjà attablé n'a rien à donner, et
-- l'application le lui propose sans l'exiger. C'est pour cela que la colonne
-- est nullable — et qu'aucune contrainte de format n'est posée ici : un numéro
-- tunisien, un indicatif étranger et un numéro noté avec des espaces sont
-- tous des numéros valables pour rappeler quelqu'un.
--
-- IDEMPOTENT : relançable sans risque.
-- ============================================================

alter table orders
  add column if not exists contact_phone text;

comment on column orders.contact_phone is
  'Numéro laissé par le convive pour être rappelé — commandes passées depuis la table « En ligne ». NULL = personne sur place, rien à rappeler.';

-- Aucune policy à ajouter.
--
-- La colonne vit dans `orders`, déjà couverte : le convive écrit sa propre
-- commande via la policy « orders : client maj (envoi/annulation) » — qui
-- contraint le STATUT, pas la liste des colonnes — et le personnel la lit par
-- `is_owner_of` / `is_active_server_of`.
--
-- ⚠️ VÉRIFIEZ-LE quand même (point 2 ci-dessous) : cette policy existe en
-- plusieurs versions dans ce dossier (cf. CLAUDE.md, « dette SQL »), et l'une
-- d'elles pourrait restreindre davantage.

-- ============================================================
-- Vérification
-- ============================================================
--   -- 1. La colonne est-elle là ?
--   select column_name, data_type, is_nullable
--     from information_schema.columns
--    where table_name = 'orders' and column_name = 'contact_phone';
--
--   -- 2. Le convive peut-il l'écrire ? (à jouer depuis l'App Client, sur une
--   --    commande en `selection` : l'envoi doit enregistrer le numéro)
--   select id, status, contact_phone
--     from orders
--    where contact_phone is not null
--    order by created_at desc limit 10;
--
--   -- 3. Les commandes « En ligne » du jour, avec leur numéro de rappel :
--   select o.order_number, o.status, o.contact_phone, r.name
--     from orders o
--     join tables t on t.id = o.table_id
--     join restaurants r on r.id = o.restaurant_id
--    where lower(btrim(t.label)) = 'en ligne'
--      and o.created_at > now() - interval '1 day'
--    order by o.created_at desc;
-- ============================================================
