-- ============================================================
-- Conversion de points en solde (« Redeem »).
-- Le client choisit un montant de points ; on débite son ledger.
-- 1 point = 0,01 TND. Le débit ne peut jamais dépasser le solde réel.
-- À exécuter dans Supabase : SQL Editor → coller → Run.
-- ============================================================

-- ------------------------------------------------------------
-- RPC : convertir des points en valeur (débit du solde).
-- Le contrôle du solde se fait ICI (serveur) — le client ne peut
-- pas dépenser plus qu'il ne possède. Renvoie { redeemed, value, balance }.
-- ------------------------------------------------------------
create or replace function redeem_points(
  p_points int,
  p_restaurant uuid default null
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_balance int;
begin
  if v_uid is null then
    return jsonb_build_object('error', 'not_authenticated');
  end if;

  if p_points is null or p_points <= 0 then
    return jsonb_build_object('error', 'invalid_amount');
  end if;

  v_balance := points_balance(v_uid);
  if p_points > v_balance then
    return jsonb_build_object('error', 'insufficient', 'balance', v_balance);
  end if;

  -- Débit : points signés négativement, type 'redeem'.
  insert into points_transactions (profile_id, restaurant_id, type, points, label)
  values (v_uid, p_restaurant, 'redeem', -p_points, 'Conversion en solde');

  return jsonb_build_object(
    'redeemed', p_points,
    'value', round(p_points * 0.01, 3),
    'balance', points_balance(v_uid)
  );
end $$;

-- Réservé aux comptes connectés : un invité (session anonyme) n'a pas de solde à convertir.
grant execute on function redeem_points(int, uuid) to authenticated;
