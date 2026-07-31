-- ============================================================
-- Guesto — Le SERVEUR ouvre une conversation
-- ------------------------------------------------------------
-- Jusqu'ici, seul le client pouvait démarrer un fil (policy « threads : client
-- ouvre », `with check (client_id = auth.uid())`). Le serveur ne pouvait que
-- répondre. Il ne pouvait donc pas prévenir une table d'un retard en cuisine,
-- d'une rupture, ou signaler qu'il arrive — alors que c'est précisément le sens
-- du service.
--
-- Plutôt que d'ouvrir une policy INSERT au serveur (il faudrait alors qu'il
-- puisse LIRE `orders.created_by` pour savoir à qui s'adresser, et deviner s'il
-- existe déjà un fil qu'il n'a pas le droit de voir), on passe par une fonction
-- SECURITY DEFINER qui fait tout d'un bloc et ne renvoie qu'un identifiant.
--
-- À exécuter dans Supabase : SQL Editor → coller → Run. Idempotent.
-- ============================================================

create or replace function server_open_thread(p_table uuid)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_me         uuid := auth.uid();
  v_restaurant uuid;
  v_client     uuid;
  v_thread     uuid;
begin
  select restaurant_id into v_restaurant from tables where id = p_table;
  if v_restaurant is null then
    raise exception 'Table introuvable.';
  end if;

  -- SECURITY DEFINER contourne la RLS : ce contrôle est donc le SEUL rempart.
  -- Sans lui, n'importe quel compte pourrait ouvrir un fil vers n'importe quel
  -- client de n'importe quel restaurant.
  if not exists (
    select 1
      from server_restaurant_links
     where server_id = v_me
       and restaurant_id = v_restaurant
       and status = 'active'
  ) then
    raise exception 'Vous n''êtes pas affecté à ce restaurant.';
  end if;

  -- Le « client de la table » = l'auteur de sa dernière commande non close.
  -- C'est la seule identité disponible : une table n'appartient à personne.
  select o.created_by
    into v_client
    from orders o
   where o.table_id = p_table
     and o.status not in ('paid', 'cancelled')
     and o.created_by is not null
   order by o.created_at desc
   limit 1;

  if v_client is null then
    raise exception 'Aucun client identifié sur cette table.';
  end if;

  -- Un fil est unique par (client, restaurant) — c'est ainsi que l'App Client
  -- le retrouve. On réutilise donc l'existant au lieu d'en créer un second,
  -- que le client ne verrait jamais.
  select id
    into v_thread
    from chat_threads
   where client_id = v_client
     and restaurant_id = v_restaurant
   order by created_at desc
   limit 1;

  if v_thread is null then
    insert into chat_threads (restaurant_id, table_id, client_id, server_id)
    values (v_restaurant, p_table, v_client, v_me)
    returning id into v_thread;
  else
    -- Le fil est rattaché au serveur qui s'occupe de la table MAINTENANT.
    -- Deux serveurs peuvent partager une table ; celui qui écrit reprend la
    -- conversation, sinon elle resterait invisible dans sa boîte de réception
    -- (`chatThreads()` filtre sur server_id).
    update chat_threads
       set server_id = v_me,
           table_id  = coalesce(table_id, p_table)
     where id = v_thread;
  end if;

  return v_thread;
end $$;

grant execute on function server_open_thread(uuid) to authenticated;

-- Vérification (connecté en tant que serveur) :
--   select server_open_thread('<id-de-table>');
