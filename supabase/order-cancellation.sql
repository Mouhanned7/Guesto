-- ============================================================
-- Guesto — Annulation d'une commande (serveur & client)
-- ------------------------------------------------------------
-- Ce qui existait déjà : le trigger `enforce_order_transition` autorisait
-- `cancelled` depuis selection / pending_confirmation / confirmed / preparing.
-- Ce qui manquait :
--
--   1. `served → cancelled` — un plat servi puis renvoyé (erreur de commande,
--      client parti) ne pouvait plus être annulé : la table restait bloquée en
--      « en attente de paiement » indéfiniment.
--   2. La TRAÇABILITÉ : impossible de savoir qui a annulé, ni pourquoi. Sur une
--      annulation après passage en cuisine, c'est une perte sèche pour le
--      restaurant — elle doit être imputable.
--   3. L'ALERTE au personnel : quand le client annulait depuis son téléphone,
--      aucun serveur n'était prévenu ; la cuisine continuait de préparer.
--
-- `paid` reste terminal : une commande encaissée ne s'annule pas, elle se
-- rembourse (flux distinct, non couvert ici).
--
-- À exécuter dans Supabase : SQL Editor → coller → Run. Idempotent.
-- ============================================================

-- ---------------------------------------------------------------------------
-- 1. Traçabilité de l'annulation
-- ---------------------------------------------------------------------------
alter table orders
  add column if not exists cancelled_by  uuid references profiles (id),
  add column if not exists cancel_reason text;

comment on column orders.cancelled_by is
  'Auteur de l''annulation (client, serveur ou owner) — imputabilité des pertes.';
comment on column orders.cancel_reason is
  'Motif choisi à l''annulation. Alimente les statistiques du back-office.';

-- ---------------------------------------------------------------------------
-- 2. `served → cancelled` autorisé
-- ---------------------------------------------------------------------------
-- Reprise intégrale de la fonction (schema.sql §7) : seule la ligne 'served'
-- change. La garder complète évite qu'un futur `\i schema.sql` ne l'écrase
-- silencieusement sans qu'on le remarque.
create or replace function enforce_order_transition()
returns trigger language plpgsql as $$
declare ok boolean;
begin
  if new.status = old.status then return new; end if;
  ok := case old.status
    when 'selection'            then new.status in ('pending_confirmation', 'cancelled')
    when 'pending_confirmation' then new.status in ('confirmed', 'cancelled')
    when 'confirmed'            then new.status in ('preparing', 'cancelled')
    when 'preparing'            then new.status in ('served', 'cancelled')
    -- Servie : annulation possible (plat renvoyé, client parti sans régler).
    when 'served'               then new.status in ('paid', 'cancelled')
    else false -- paid / cancelled sont terminaux
  end;
  if not ok then
    raise exception 'Transition de statut invalide : % -> %', old.status, new.status;
  end if;
  -- Horodatage automatique
  case new.status
    when 'pending_confirmation' then new.submitted_at := now();
    when 'confirmed'            then new.confirmed_at := now();
    when 'preparing'            then new.preparing_at := now();
    when 'served'               then new.served_at    := now();
    when 'paid'                 then new.paid_at      := now();
                                     new.payment_status := 'paid';
    when 'cancelled'            then new.cancelled_at := now();
    else null;
  end case;
  return new;
end $$;

-- ---------------------------------------------------------------------------
-- 3. Le CLIENT peut annuler à toutes les étapes non encaissées
-- ---------------------------------------------------------------------------
-- L'ancienne policy bloquait le client dès la confirmation du serveur
-- (`status in ('selection','pending_confirmation')`). Elle est élargie, mais
-- le WITH CHECK n'autorise la nouvelle valeur `cancelled` QUE pour les étapes
-- déjà parties en cuisine : au-delà de pending_confirmation, le client ne peut
-- rien faire d'autre qu'annuler — il ne peut pas faire avancer sa propre
-- commande vers 'confirmed' ou 'served'.
drop policy if exists "orders : client maj (envoi/annulation)" on orders;
create policy "orders : client maj (envoi/annulation)" on orders for update
  using (
    is_order_member(id)
    and status in ('selection', 'pending_confirmation', 'confirmed', 'preparing', 'served')
  )
  with check (
    is_order_member(id)
    and status in ('selection', 'pending_confirmation', 'cancelled')
  );

-- ---------------------------------------------------------------------------
-- 4. Alerte du personnel sur annulation
-- ---------------------------------------------------------------------------
-- Destinataires : le serveur responsable (sinon TOUS les serveurs actifs, car
-- une commande non confirmée n'a pas encore de `server_id`) + le propriétaire.
-- L'auteur de l'annulation ne se notifie pas lui-même.
create or replace function notify_order_cancelled()
returns trigger language plpgsql security definer set search_path = public as $$
declare
  v_table  text := coalesce((select label from tables where id = new.table_id), '?');
  v_num    text := coalesce(new.order_number::text, '—');
  v_by     uuid := new.cancelled_by;
  v_reason text := coalesce(nullif(new.cancel_reason, ''), 'aucun motif précisé');
  v_late   boolean := old.status in ('confirmed', 'preparing', 'served');
begin
  if new.status <> 'cancelled' or old.status = 'cancelled' then
    return new;
  end if;

  insert into notifications (profile_id, kind, title, body, meta)
  select t.profile_id,
         'order',
         case when v_late then 'Annulation ⚠ commande en cours'
              else 'Commande annulée' end,
         'Table ' || v_table || ' · commande #' || v_num ||
           ' annulée (' || v_reason || ')' ||
           case when v_late then ' — prévenez la cuisine.' else '.' end,
         jsonb_build_object(
           'order_id', new.id::text,
           'table_id', new.table_id::text,
           'status',   'cancelled',
           'kind',     'cancel'
         )
    from (
      -- Serveur responsable, sinon toute l'équipe active.
      select l.server_id as profile_id
        from server_restaurant_links l
       where l.restaurant_id = new.restaurant_id
         and l.status = 'active'
         and (new.server_id is null or l.server_id = new.server_id)
      union
      select r.owner_id from restaurants r where r.id = new.restaurant_id
    ) t
   where t.profile_id is not null
     and t.profile_id is distinct from v_by;

  return new;
end $$;

drop trigger if exists orders_notify_cancelled on orders;
create trigger orders_notify_cancelled
  after update of status on orders
  for each row execute function notify_order_cancelled();

-- ---------------------------------------------------------------------------
-- 5. Le client n'est pas notifié de sa propre annulation
-- ---------------------------------------------------------------------------
-- `notify_client_order_status` (client-order-notifications.sql) envoie « Commande
-- annulée » à `created_by`. Quand c'est le client lui-même qui vient d'appuyer
-- sur le bouton, ce push est du bruit — on le supprime dans ce seul cas.
create or replace function notify_client_order_status()
returns trigger language plpgsql security definer set search_path = public as $$
declare
  v_title text;
  v_body  text;
  v_num   text := coalesce(new.order_number::text, '');
begin
  if new.status is not distinct from old.status or new.created_by is null then
    return new;
  end if;

  case new.status
    when 'confirmed' then
      v_title := 'Commande confirmée ✔';
      v_body  := 'Votre serveur a validé la commande' ||
                 case when v_num = '' then '' else ' #' || v_num end ||
                 ' — elle part en cuisine.';
    when 'preparing' then
      v_title := 'En préparation 👨‍🍳';
      v_body  := 'La cuisine prépare votre commande.';
    when 'served' then
      v_title := 'Bon appétit !';
      v_body  := 'Votre commande est servie. Vous pourrez régler quand vous le souhaitez.';
    when 'paid' then
      v_title := 'Paiement confirmé';
      v_body  := 'Merci de votre visite ! Vos points de fidélité ont été crédités.';
    when 'cancelled' then
      -- Annulation faite par le client lui-même : il vient de la déclencher.
      if new.cancelled_by is not distinct from new.created_by then
        return new;
      end if;
      v_title := 'Commande annulée';
      v_body  := 'Votre commande a été annulée par le restaurant' ||
                 case when coalesce(new.cancel_reason, '') = '' then '.'
                      else ' (' || new.cancel_reason || ').' end;
    else
      return new; -- 'selection' / 'pending_confirmation' : pas d'alerte client
  end case;

  insert into notifications (profile_id, kind, title, body, meta)
  values (
    new.created_by,
    'order',
    v_title,
    v_body,
    jsonb_build_object(
      'order_id', new.id::text,
      'table_id', new.table_id::text,
      'status',   new.status::text,
      'audience', 'client'
    )
  );

  return new;
end $$;

-- Vérification :
--   select id, status, cancelled_at, cancelled_by, cancel_reason
--     from orders where status = 'cancelled' order by cancelled_at desc limit 20;
