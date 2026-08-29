-- ============================================================
-- Guesto — UN SERVEUR NE TRAVAILLE QUE DANS UN RESTAURANT À LA FOIS
-- ------------------------------------------------------------
-- Règle métier : quand un serveur accepte une invitation (lien qui passe à
-- « active »), ses AUTRES liens actifs sont clôturés automatiquement
-- (status → 'removed', ended_at = aujourd'hui pour le CV), et l'owner de
-- chaque restaurant quitté reçoit une notification (bannière + push, via la
-- chaîne notifications → webhook → OneSignal).
--
-- Posé en TRIGGER et non dans l'app : l'acceptation peut venir de l'app
-- serveur comme d'un geste owner côté back-office — la règle doit tenir
-- partout, et la RLS n'autorise de toute façon pas le serveur à modifier les
-- liens d'un autre restaurant (d'où le SECURITY DEFINER).
--
-- À exécuter dans Supabase : SQL Editor → coller → Run. Idempotent.
-- ============================================================

create or replace function enforce_single_active_restaurant()
returns trigger language plpgsql security definer set search_path = public as $$
declare
  r record;
  v_server_name text;
begin
  -- Seule la BASCULE vers 'active' déclenche la règle.
  if new.status <> 'active'
     or (tg_op = 'UPDATE' and old.status = 'active') then
    return new;
  end if;

  select full_name into v_server_name from profiles where id = new.server_id;

  for r in
    select l.id, l.restaurant_id, rest.name, rest.owner_id
      from server_restaurant_links l
      join restaurants rest on rest.id = l.restaurant_id
     where l.server_id = new.server_id
       and l.id <> new.id
       and l.status = 'active'
  loop
    -- Clôture du lien précédent. `ended_at` alimente le CV du serveur.
    -- Ce update refait passer le trigger, mais status='removed' ne matche
    -- pas la condition ci-dessus : pas de récursion.
    update server_restaurant_links
       set status = 'removed', ended_at = current_date
     where id = r.id;

    -- L'owner du restaurant quitté est prévenu (kind 'invitation' : le
    -- webhook push route déjà cette famille vers /admin/serveurs).
    if r.owner_id is not null then
      insert into notifications (profile_id, kind, title, body, meta)
      values (
        r.owner_id, 'invitation',
        'Un serveur a quitté votre équipe',
        coalesce(nullif(trim(v_server_name), ''), 'Un serveur')
          || ' a rejoint un autre restaurant : il est retiré automatiquement de votre équipe.',
        jsonb_build_object(
          'server_id', new.server_id::text,
          'restaurant_id', r.restaurant_id::text
        )
      );
    end if;
  end loop;

  return new;
end $$;

drop trigger if exists links_single_active_restaurant on server_restaurant_links;
create trigger links_single_active_restaurant
  after insert or update of status on server_restaurant_links
  for each row execute function enforce_single_active_restaurant();

-- ============================================================
-- Vérification
-- ============================================================
--   -- un serveur avec un lien actif accepte une seconde invitation :
--   update server_restaurant_links set status = 'active'
--    where id = '<lien pending>';
--
--   select restaurant_id, status, ended_at
--     from server_restaurant_links where server_id = '<serveur>';
--   -- attendu : UNE seule ligne 'active' ; l'ancienne est 'removed'
--   --           avec ended_at = aujourd'hui.
--
--   select title, body from notifications
--    where profile_id = '<owner du restaurant quitté>'
--    order by created_at desc limit 1;
--   -- attendu : « Un serveur a quitté votre équipe »
-- ============================================================
