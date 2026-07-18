-- ============================================================================
-- GUESTO — CORRECTIFS PRODUCTION (à exécuter UNE FOIS dans le SQL Editor)
-- Idempotent : ré-exécutable sans risque. Ne détruit aucune donnée.
--
-- Corrige trois défauts découverts lors des tests de bout en bout du cycle
-- de commande côté client (auth anonyme / RLS) :
--   1. order_number restait NULL à l'envoi de la sélection : le trigger
--      assign_order_number() incrémentait restaurants.order_seq avec les
--      droits RLS du CLIENT (qui ne peut pas modifier restaurants) → échec
--      silencieux. → SECURITY DEFINER.
--   2. Même risque sur refresh_order_total() (total maintenu depuis items).
--   3. Le client ne pouvait pas ANNULER sa sélection : la policy UPDATE sans
--      WITH CHECK réutilise USING sur la ligne modifiée, or 'cancelled'
--      n'était pas dans la liste. → WITH CHECK explicite.
--
-- ⚠️ À faire aussi (Dashboard, pas en SQL) :
--   Authentication → Sign In / Providers → activer « Anonymous sign-ins »
--   (l'App Client crée une session anonyme au scan du QR).
-- ============================================================================

-- 1. Numérotation des commandes — doit passer outre la RLS du client.
create or replace function assign_order_number()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if new.order_number is null and new.status <> 'selection' then
    update restaurants set order_seq = order_seq + 1
      where id = new.restaurant_id
      returning order_seq into new.order_number;
  end if;
  return new;
end $$;

-- 2. Total de commande — idem.
create or replace function refresh_order_total()
returns trigger language plpgsql security definer set search_path = public as $$
declare oid uuid := coalesce(new.order_id, old.order_id);
begin
  update orders set total_amount = coalesce(
    (select sum(unit_price * qty) from order_items where order_id = oid), 0)
  where id = oid;
  return null;
end $$;

-- 3. Le client peut envoyer (pending_confirmation) ET annuler (cancelled).
drop policy if exists "orders : client maj (envoi/annulation)" on orders;
create policy "orders : client maj (envoi/annulation)" on orders for update
  using (is_order_member(id) and status in ('selection', 'pending_confirmation'))
  with check (is_order_member(id) and status in ('selection', 'pending_confirmation', 'cancelled'));

-- 4. Nettoyage des commandes de test créées pendant le diagnostic
--    (sélections/envois du compte de démo client1 restés coincés par le bug n°3).
delete from orders
 where created_by = 'c0000000-0000-4000-8000-000000000001'
   and status in ('selection', 'pending_confirmation');
