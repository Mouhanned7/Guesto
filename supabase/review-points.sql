-- ============================================================
-- Bonus de fidélité pour un avis laissé après une visite.
-- Un client AVEC compte (non anonyme) gagne 40 points une fois par commande.
-- Un invité (session anonyme) ou non connecté ne gagne rien → on l'invite à
-- créer un compte pour récupérer ses points.
-- À exécuter dans Supabase : SQL Editor → coller → Run. Idempotent.
-- ============================================================

create or replace function award_review_points(p_order uuid)
returns int
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid  uuid    := auth.uid();
  v_anon boolean := coalesce((auth.jwt() ->> 'is_anonymous')::boolean, false);
  v_rid  uuid;
  v_seen int;
begin
  -- Pas de compte réel → aucun point (le client sera invité à se connecter).
  if v_uid is null or v_anon then
    return 0;
  end if;

  select restaurant_id into v_rid from orders where id = p_order;

  -- Anti double-crédit : un seul bonus d'avis par commande.
  select count(*) into v_seen
    from points_transactions
   where profile_id = v_uid and order_id = p_order and label = 'Bonus avis';
  if v_seen > 0 then
    return 0;
  end if;

  insert into points_transactions (profile_id, restaurant_id, order_id, type, points, label)
  values (v_uid, v_rid, p_order, 'earned', 40, 'Bonus avis');

  return 40;
end $$;

grant execute on function award_review_points(uuid) to authenticated;
