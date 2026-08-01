-- ============================================================
-- Guesto — Le SERVEUR suit la commande à CHAQUE étape (comme le client)
-- ------------------------------------------------------------
-- Remplace `notify_order_lifecycle` (order-notifications.sql, puis
-- assigned-tables.sql §2). Jusqu'ici le serveur ne recevait qu'une seule
-- alerte (« Nouvelle commande ») ; il est désormais notifié à CHAQUE
-- changement de statut, et UNIQUEMENT si la commande le concerne :
--
--   • commande rattachée à un serveur (`orders.server_id`) → lui seul ;
--   • sinon → les serveurs EN CHARGE DE LA TABLE (`assigned_tables`),
--     un tableau vide ou null signifiant « toute la salle ».
--
-- L'owner conserve sa notification à la confirmation. Le client garde les
-- siennes (client-order-notifications.sql) — trigger séparé, non touché.
-- Chaque ligne insérée devient un push OneSignal via l'Edge Function
-- `push-notification` (webhook sur `notifications`).
--
-- À exécuter dans Supabase : SQL Editor → coller → Run. Idempotent.
-- À exécuter APRÈS assigned-tables.sql (il redéfinit la même fonction).
-- ============================================================

create or replace function notify_order_lifecycle()
returns trigger language plpgsql security definer set search_path = public as $$
declare
  v_label text;
  v_num   text;
  v_title text;
  v_body  text;
begin
  if new.status is not distinct from old.status then
    return new;
  end if;

  v_label := coalesce((select label from tables where id = new.table_id), '?');
  v_num   := coalesce(new.order_number::text, '—');

  -- ------------------------------------------------------------
  -- 1. Serveur(s) concerné(s) — une alerte à chaque étape du cycle.
  -- ------------------------------------------------------------
  case new.status::text
    when 'pending_confirmation' then
      v_title := 'Nouvelle commande';
      v_body  := 'Table ' || v_label || ' · en attente de confirmation';
    when 'confirmed' then
      v_title := 'Commande confirmée';
      v_body  := 'Table ' || v_label || ' · #' || v_num || ' part en cuisine';
    when 'preparing' then
      v_title := 'En préparation 👨‍🍳';
      v_body  := 'Table ' || v_label || ' · #' || v_num || ' en cuisine';
    when 'served' then
      v_title := 'Commande servie';
      v_body  := 'Table ' || v_label || ' · #' || v_num || ' — encaissement à prévoir';
    when 'paid' then
      v_title := 'Commande payée';
      v_body  := 'Table ' || v_label || ' · #' || v_num || ' réglée — table à libérer';
    when 'cancelled' then
      v_title := 'Commande annulée';
      v_body  := 'Table ' || v_label || ' · #' || v_num || ' annulée';
    else
      v_title := null; -- 'selection' : panier en cours, rien à annoncer
  end case;

  if v_title is not null then
    insert into notifications (profile_id, kind, title, body, meta)
    select s.sid, 'order', v_title, v_body,
           jsonb_build_object('order_id', new.id::text,
                              'table_id', new.table_id::text,
                              'status',   new.status::text)
      from (
        -- Serveur responsable de la commande, sinon les serveurs en charge
        -- de la table (plusieurs serveurs peuvent la partager).
        select new.server_id as sid where new.server_id is not null
        union
        select l.server_id
          from server_restaurant_links l
         where new.server_id is null
           and l.restaurant_id = new.restaurant_id
           and l.status = 'active'
           and (
             l.assigned_tables is null
             or cardinality(l.assigned_tables) = 0   -- aucune restriction
             or new.table_id = any (l.assigned_tables)
           )
      ) s;
  end if;

  -- ------------------------------------------------------------
  -- 2. Owner : commande confirmée → visible dans le back-office.
  -- ------------------------------------------------------------
  if new.status = 'confirmed' then
    insert into notifications (profile_id, kind, title, body, meta)
    select r.owner_id, 'order',
           'Commande confirmée',
           'Commande #' || v_num || ' envoyée en cuisine',
           jsonb_build_object('order_id', new.id::text, 'table_id', new.table_id::text)
      from restaurants r where r.id = new.restaurant_id;
  end if;

  return new;
end $$;

drop trigger if exists orders_notify_lifecycle on orders;
create trigger orders_notify_lifecycle
  after update of status on orders
  for each row execute function notify_order_lifecycle();
