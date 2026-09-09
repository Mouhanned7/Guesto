-- ===========================================================================
-- Consigne du convive sur un ajout « en attente de validation »
-- ===========================================================================
-- À jouer dans le SQL Editor de Supabase. Idempotent.
--
-- ── Le trou que ça bouche ──────────────────────────────────────────────────
-- Deux policies encadrent les articles d'une commande :
--   · « items : membres gèrent tant que sélection » autorise le convive à
--     TOUT modifier, mais seulement en `selection` / `pending_confirmation` ;
--   · « items : client complète sa commande en cours »
--     (client-adds-to-open-order.sql) le laisse AJOUTER sur une commande déjà
--     confirmée — en INSERT seulement.
--
-- Entre les deux, rien : un plat ajouté après confirmation part avec
-- `item_status = 'pending'`, le serveur ne l'a pas encore accepté, il n'est
-- donc pas en cuisine — et pourtant le convive ne peut plus lui attacher la
-- moindre consigne. C'est justement le moment où il se souvient de son
-- allergie.
--
-- ── Pourquoi une fonction et pas une policy ────────────────────────────────
-- Une policy UPDATE ne sait pas restreindre les COLONNES : ouvrir l'écriture
-- sur ces lignes laisserait aussi passer `qty`, `unit_price` et `product_id`.
-- `WITH CHECK` ne voit que la nouvelle ligne, jamais l'ancienne : impossible
-- d'exiger « rien d'autre n'a changé ».
--
-- Cette fonction, elle, n'écrit qu'une colonne. C'est le même raisonnement que
-- pour les prix des suppléments : ce que le client demande est relu et borné
-- côté serveur, jamais accepté tel quel.
--
-- `security definer` ne dilue rien : `auth.uid()` lit la requête, pas le rôle
-- d'exécution, donc `is_order_member` répond toujours pour l'APPELANT.
-- ===========================================================================

create or replace function client_consigne_article(p_item uuid, p_note text)
returns boolean
language plpgsql
security definer
set search_path = public
as $$
declare
  v_ok boolean;
begin
  select
      is_order_member(o.id)
      and o.status not in ('paid', 'cancelled')
      and (
        -- Commande encore entre les mains du convive.
        o.status in ('selection', 'pending_confirmation')
        -- Ou ajout que le serveur n'a pas encore validé : rien n'est parti.
        or coalesce(to_jsonb(i) ->> 'item_status', 'accepted') = 'pending'
      )
    into v_ok
    from order_items i
    join orders o on o.id = i.order_id
   where i.id = p_item;

  -- `null` = article inexistant. Faux dans les deux cas, et sans détail : on
  -- ne dit pas à un inconnu si un identifiant existe.
  if not coalesce(v_ok, false) then
    return false;
  end if;

  -- LA SEULE COLONNE ÉCRITE. Bornée à 200 caractères comme dans l'interface —
  -- une consigne se lit d'un coup d'œil au passe, et la limite ne doit pas
  -- dépendre du client qui appelle.
  update order_items
     set client_note = nullif(btrim(left(coalesce(p_note, ''), 200)), '')
   where id = p_item;

  return true;
end $$;

revoke all on function client_consigne_article(uuid, text) from public;
grant execute on function client_consigne_article(uuid, text) to anon, authenticated;

comment on function client_consigne_article(uuid, text) is
  'Consigne du convive sur un article : commande modifiable, ou ajout encore en attente de validation.';

-- Le cache de schéma de PostgREST : sans ce réveil, la fonction reste
-- introuvable (PGRST202) plusieurs minutes. L'App Client retombe alors sur
-- l'écriture directe — donc rien ne casse, mais l'ajout en attente ne marche
-- pas encore, et on croit le patch raté.
notify pgrst, 'reload schema';

-- ===========================================================================
-- Vérification
-- ===========================================================================
-- 1) La fonction existe.
select case when exists (
         select 1 from pg_proc
          where proname = 'client_consigne_article'
            and pg_get_function_identity_arguments(oid) = 'uuid, text')
       then 'client_consigne_article : présente'
       else 'client_consigne_article : ABSENTE' end as etat;

-- 2) Le colonne visée existe bien (order-item-client-note.sql).
select case when exists (
         select 1 from information_schema.columns
          where table_name = 'order_items' and column_name = 'client_note')
       then 'order_items.client_note : présente'
       else 'order_items.client_note : ABSENTE — jouez order-item-client-note.sql' end as etat;

-- 3) En conditions réelles : depuis l'App Client, ajouter un plat à une
--    commande DÉJÀ confirmée (il s'affiche « En attente de validation »), puis
--    lui poser une consigne. Elle doit rester après un rafraîchissement —
--    c'est le point : avant ce patch, elle disparaissait sans message.
-- select id, product_name, client_note,
--        coalesce(to_jsonb(order_items) ->> 'item_status', 'accepted') as etat
--   from order_items where order_id = '<uuid de la commande>';
