-- ============================================================
-- Guesto — SUPPRESSION DE TOUTES LES COMMANDES
-- ------------------------------------------------------------
-- ⚠️ DESTRUCTIF ET IRRÉVERSIBLE. Efface l'intégralité des commandes de la
-- base et tout ce qui en dépend :
--
--   order_items          articles des commandes
--   order_participants   convives
--   payments             paiements liés à une commande
--   platform_revenues    commissions générées par ces commandes
--   points_transactions  points crédités/débités sur ces commandes
--   ratings              notes laissées sur ces commandes
--   notifications        alertes de commande (kind = 'order')
--
-- Les fils de discussion (chat_threads) sont rattachés à une TABLE, pas à une
-- commande : ils sont conservés.
--
-- À réserver aux bases de TEST / avant une mise en service.
-- Les restaurants, tables, menus, serveurs et comptes ne sont PAS touchés.
--
-- Usage : Supabase → SQL Editor → coller → Run.
-- ============================================================

begin;

-- Certaines de ces tables n'existent que si les patchs correspondants ont été
-- appliqués : `to_regclass` évite l'erreur si l'une d'elles est absente.
do $$
declare
  v_orders bigint;
begin
  select count(*) into v_orders from orders;
  raise notice 'Commandes à supprimer : %', v_orders;

  -- 1. Dépendances qui ne se suppriment pas en cascade -----------------------
  if to_regclass('public.platform_revenues') is not null then
    delete from platform_revenues where order_id is not null;
  end if;

  if to_regclass('public.points_transactions') is not null then
    delete from points_transactions where order_id is not null;
  end if;

  if to_regclass('public.ratings') is not null then
    delete from ratings where order_id is not null;
  end if;

  if to_regclass('public.payments') is not null then
    delete from payments;
  end if;

  -- Alertes de commande (les invitations/system sont conservées).
  if to_regclass('public.notifications') is not null then
    delete from notifications where kind = 'order';
  end if;

  -- 2. Lignes de commande puis commandes -------------------------------------
  -- (order_items / order_participants sont en ON DELETE CASCADE, on les vide
  --  explicitement pour rester lisible et couvrir un schéma sans cascade.)
  delete from order_items;
  delete from order_participants;
  delete from orders;

  raise notice 'Purge terminée — % commandes supprimées.', v_orders;
end $$;

-- 3. Remise à zéro des numéros de commande par restaurant --------------------
-- Sans cela, la prochaine commande reprendrait au dernier numéro atteint.
update restaurants set order_seq = 0;

commit;

-- Vérification (doit renvoyer 0 partout) :
--   select (select count(*) from orders)      as commandes,
--          (select count(*) from order_items) as articles,
--          (select count(*) from payments)    as paiements;
