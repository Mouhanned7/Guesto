-- ============================================================================
-- Guesto — Le serveur peut ajouter des produits à la commande d'une table
-- ----------------------------------------------------------------------------
-- Par défaut, seul le client (membre de la commande) peut insérer des
-- order_items, et uniquement tant que la commande est en 'selection' /
-- 'pending_confirmation'. Le scénario métier veut que le SERVEUR en salle
-- puisse aussi ajouter des produits (bouton « Ouvrir le menu · ajouter des
-- produits »). On ajoute donc une policy INSERT pour le serveur actif du
-- restaurant, tant que la commande n'est pas terminale.
--
-- À exécuter dans Supabase → SQL Editor.
-- ============================================================================

create policy "items : serveur du resto ajoute"
  on order_items for insert
  with check (
    exists (
      select 1 from orders o
      where o.id = order_id
        and is_active_server_of(o.restaurant_id)
        and o.status in ('pending_confirmation', 'confirmed', 'preparing')
    )
  );

-- Le trigger existant order_items_refresh_total (SECURITY DEFINER) met à jour
-- automatiquement orders.total_amount après l'insertion — rien à ajouter.
