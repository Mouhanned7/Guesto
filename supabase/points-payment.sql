-- ============================================================
-- Paiement en points de fidélité.
-- 1 point = 0,01 TND → une commande de 12,500 TND coûte 1 250 pts.
-- À exécuter dans Supabase : SQL Editor → coller → Run. Idempotent.
-- ============================================================

-- Nouveau moyen de paiement dans l'enum existant.
alter type payment_provider add value if not exists 'points';

-- ------------------------------------------------------------
-- RPC : payer une commande avec ses points, de façon atomique.
-- Contrôles côté serveur : session requise, membre de la commande,
-- solde suffisant. Débite le ledger, enregistre le paiement
-- (state = succeeded) et marque la commande payée.
-- Renvoie { paid, points, balance } ou { error, ... }.
-- ------------------------------------------------------------
create or replace function pay_with_points(
  p_order  uuid,
  p_amount numeric
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid        uuid := auth.uid();
  v_restaurant uuid;
  v_points     int;
  v_balance    int;
begin
  if v_uid is null then
    return jsonb_build_object('error', 'not_authenticated');
  end if;

  if p_amount is null or p_amount <= 0 then
    return jsonb_build_object('error', 'invalid_amount');
  end if;

  select restaurant_id into v_restaurant from orders where id = p_order;
  if v_restaurant is null or not is_order_member(p_order) then
    return jsonb_build_object('error', 'not_order_member');
  end if;

  v_points  := round(p_amount * 100)::int;
  v_balance := points_balance(v_uid);
  if v_points > v_balance then
    return jsonb_build_object('error', 'insufficient', 'needed', v_points, 'balance', v_balance);
  end if;

  -- Débit du ledger (points signés négativement, type 'redeem').
  insert into points_transactions (profile_id, restaurant_id, type, points, label)
  values (v_uid, v_restaurant, 'redeem', -v_points, 'Paiement de commande en points');

  -- Paiement confirmé immédiatement : pas de webhook pour les points.
  insert into payments (order_id, restaurant_id, client_id, provider, state, amount, settled_at)
  values (p_order, v_restaurant, v_uid, 'points', 'succeeded', p_amount, now());

  update orders set payment_status = 'paid' where id = p_order;

  return jsonb_build_object(
    'paid', p_amount,
    'points', v_points,
    'balance', points_balance(v_uid)
  );
end $$;

-- Les invités (session anonyme) sont aussi `authenticated`, mais leur solde est 0.
grant execute on function pay_with_points(uuid, numeric) to authenticated;
