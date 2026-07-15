-- ============================================================
-- Chat client ↔ serveur : résoudre le serveur assigné à une table.
-- Le client n'a pas le droit de lire server_restaurant_links (RLS), donc on
-- passe par une fonction SECURITY DEFINER qui ne renvoie que l'identité
-- publique du serveur actif de la table.
-- À exécuter dans Supabase : SQL Editor → coller → Run.
-- ============================================================

create or replace function assigned_server(p_table uuid)
returns jsonb
language sql
security definer
set search_path = public
stable
as $$
  select jsonb_build_object('id', p.id, 'name', p.full_name, 'avatar', p.avatar_url)
  from server_restaurant_links l
  join tables t   on t.id = p_table
  join profiles p on p.id = l.server_id
  where l.restaurant_id = t.restaurant_id
    and l.status = 'active'
    and p_table = any (l.assigned_tables)
  order by l.started_at desc nulls last
  limit 1;
$$;

grant execute on function assigned_server(uuid) to anon, authenticated;
