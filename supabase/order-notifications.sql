-- ============================================================================
-- Guesto — Notifications automatiques du cycle de vie d'une commande
-- ----------------------------------------------------------------------------
-- Écrit de vraies lignes dans `notifications` (lues par les 3 apps) :
--   * commande envoyée (→ pending_confirmation) : notifie les SERVEURS actifs
--     du restaurant (« Nouvelle commande »).
--   * commande confirmée (→ confirmed) : notifie le PROPRIÉTAIRE du restaurant
--     (« Commande confirmée », visible dans le back-office).
--
-- SECURITY DEFINER : l'écriture doit passer outre la RLS de `notifications`
-- (chacun ne lit/écrit que les siennes) et de `server_restaurant_links`.
--
-- À exécuter dans Supabase → SQL Editor.
-- ============================================================================

create or replace function notify_order_lifecycle()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  -- Nouvelle commande envoyée → serveurs actifs du restaurant.
  if new.status = 'pending_confirmation'
     and old.status is distinct from 'pending_confirmation' then
    insert into notifications (profile_id, kind, title, body, meta)
    select l.server_id, 'order',
           'Nouvelle commande',
           'Table ' || coalesce((select label from tables where id = new.table_id), '?')
             || ' · en attente de confirmation',
           jsonb_build_object('order_id', new.id::text, 'table_id', new.table_id::text)
      from server_restaurant_links l
     where l.restaurant_id = new.restaurant_id and l.status = 'active';
  end if;

  -- Commande confirmée → propriétaire du restaurant (back-office).
  if new.status = 'confirmed'
     and old.status is distinct from 'confirmed' then
    insert into notifications (profile_id, kind, title, body, meta)
    select r.owner_id, 'order',
           'Commande confirmée',
           'Commande #' || coalesce(new.order_number::text, '—')
             || ' envoyée en cuisine',
           jsonb_build_object('order_id', new.id::text, 'table_id', new.table_id::text)
      from restaurants r where r.id = new.restaurant_id;
  end if;

  return new;
end $$;

drop trigger if exists orders_notify_lifecycle on orders;
create trigger orders_notify_lifecycle
  after update of status on orders
  for each row execute function notify_order_lifecycle();

-- Realtime : `notifications` est déjà dans la publication supabase_realtime
-- (cf. schema.sql §14) → les cloches des apps se mettent à jour en direct.
