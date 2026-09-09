-- ===========================================================================
-- Éditer les lignes d'une commande : depuis la CAISSE, et jusqu'au SERVICE
-- ===========================================================================
-- À jouer APRÈS remises-et-annulations.sql (il fournit `_peut_geste_caisse`,
-- `_journaliser` et `recalculer_total_commande`). Idempotent.
--
-- ── Les deux trous que ça bouche ───────────────────────────────────────────
--
-- 1. LA CAISSE NE POUVAIT RIEN ÉDITER. Aucune policy n'autorise l'owner à
--    écrire dans `order_items` : il ne peut que lire. Ajouter le café oublié
--    ou corriger une quantité obligeait à prendre le téléphone d'un serveur —
--    au comptoir, avec le client qui attend son addition.
--
-- 2. PLUS PERSONNE NE POUVAIT AJOUTER APRÈS LE SERVICE. Les policies du
--    serveur s'arrêtent à `preparing`. Or le convive, lui, PEUT ajouter sur
--    une commande `served` (client-adds-to-open-order.sql) : le dessert et le
--    café se commandent précisément là. Le serveur était le seul à ne pas
--    pouvoir le faire pour lui.
--
-- ── Pourquoi des fonctions et pas une policy pour l'owner ─────────────────
-- Une policy laisserait le navigateur choisir le PRIX de la ligne qu'il
-- insère. C'est l'invariant le plus ancien de ce projet : un prix ne vient
-- jamais du client, il est relu en base. Ces fonctions lisent `products`
-- elles-mêmes, avec la même règle d'offre que partout ailleurs.
--
-- Et elles journalisent. Ajouter un plat sur une note ouverte est aussi
-- sensible qu'une remise — dans l'autre sens, mais tout aussi utile à tracer.
--
-- ── Ce qu'on refuse volontairement ────────────────────────────────────────
-- Passer une quantité à ZÉRO. Supprimer une ligne sans motif est exactement
-- le geste que `annuler_ligne` existe pour encadrer : le plat a peut-être été
-- préparé, et une ligne qui disparaît en silence est indistinguable d'un vol.
-- La fonction renvoie donc une erreur qui NOMME le bon geste.
-- ===========================================================================

-- ---------------------------------------------------------------------------
-- 1. AJOUTER un article à une commande ouverte
-- ---------------------------------------------------------------------------
create or replace function caisse_ajouter_article(
  p_order   uuid,
  p_product uuid,
  p_qty     int  default 1,
  p_note    text default null,
  p_server  uuid default null,
  p_nom     text default null
)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_resto   uuid;
  v_statut  text;
  v_p       record;
  v_prix    numeric(10,3);
  v_note    text := nullif(btrim(coalesce(p_note, '')), '');
  v_id      uuid;
  v_qty     int  := greatest(coalesce(p_qty, 1), 1);
begin
  select restaurant_id, status::text into v_resto, v_statut
    from orders where id = p_order;

  if v_resto is null then
    raise exception 'Commande introuvable.';
  end if;
  if not _peut_geste_caisse(v_resto) then
    raise exception 'Vous n''avez pas le droit d''ajouter un article ici.';
  end if;
  if v_statut in ('paid', 'cancelled') then
    raise exception 'Cette note est close : on n''y ajoute plus rien.';
  end if;

  -- LE PRODUIT DOIT ÊTRE DU RESTAURANT. Sans ce contrôle, un identifiant
  -- copié d'un autre établissement entrerait sur la note, au prix du voisin.
  select id, name, price, promo_price, image_url
    into v_p
    from products
   where id = p_product
     and restaurant_id = v_resto;

  if v_p.id is null then
    raise exception 'Produit introuvable dans votre carte.';
  end if;

  -- LE PRIX EST RELU ICI. Prix d'offre s'il existe ET s'il est inférieur : le
  -- back-office refuse déjà une « offre » plus chère, mais une écriture SQL
  -- directe ne le sait pas — et on ne facture jamais plus que le prix affiché.
  v_prix := case
              when v_p.promo_price is not null
               and v_p.promo_price > 0
               and v_p.promo_price < v_p.price
              then v_p.promo_price
              else v_p.price
            end;

  -- CONSOLIDATION : une ligne du même produit avec la MÊME note existe déjà ?
  -- On l'augmente. Deux lignes identiques sur une note se lisent comme une
  -- erreur de saisie, et compliquent l'encaissement par article.
  select id into v_id
    from order_items
   where order_id = p_order
     and product_id = p_product
     and coalesce(nullif(btrim(note), ''), '') is not distinct from coalesce(v_note, '')
     and coalesce(to_jsonb(order_items) ->> 'item_status', 'accepted') <> 'rejected'
   limit 1;

  if v_id is not null then
    update order_items set qty = qty + v_qty where id = v_id;
  else
    insert into order_items
      (order_id, product_id, product_name, unit_price, image_url, qty, note)
    values
      (p_order, v_p.id, v_p.name, v_prix, v_p.image_url, v_qty, v_note)
    returning id into v_id;
  end if;

  -- `recalculer_total_commande` est déjà appelé par le trigger sur
  -- `order_items` — inutile de le refaire.
  perform _journaliser(
    v_resto, 'ajout', p_order, v_prix * v_qty,
    format('%s × %s ajouté depuis la caisse', v_qty, v_p.name),
    p_server, p_nom);

  return v_id;
end $$;

-- ---------------------------------------------------------------------------
-- 2. CORRIGER la quantité d'une ligne
-- ---------------------------------------------------------------------------
-- Quantité ABSOLUE, jamais un incrément : deux appuis rapides ne peuvent pas
-- se dédoubler. C'est la même règle que dans l'App Serveur.
create or replace function caisse_changer_quantite(
  p_item   uuid,
  p_qty    int,
  p_server uuid default null,
  p_nom    text default null
)
returns int
language plpgsql
security definer
set search_path = public
as $$
declare
  v_resto   uuid;
  v_order   uuid;
  v_statut  text;
  v_nom     text;
  v_avant   int;
begin
  if p_qty is null or p_qty < 1 then
    -- On NOMME le bon geste plutôt que de supprimer en silence. Une ligne qui
    -- disparaît sans motif est indistinguable d'un vol.
    raise exception 'Pour retirer un plat, utilisez « Annuler la ligne » — un motif est obligatoire.';
  end if;

  select o.restaurant_id, o.id, o.status::text, i.product_name, i.qty
    into v_resto, v_order, v_statut, v_nom, v_avant
    from order_items i
    join orders o on o.id = i.order_id
   where i.id = p_item;

  if v_resto is null then
    raise exception 'Ligne introuvable.';
  end if;
  if not _peut_geste_caisse(v_resto) then
    raise exception 'Vous n''avez pas le droit de modifier cette ligne.';
  end if;
  if v_statut in ('paid', 'cancelled') then
    raise exception 'Cette note est close : ses lignes ne changent plus.';
  end if;

  if v_avant = p_qty then
    return p_qty; -- rien à écrire, rien à journaliser
  end if;

  update order_items set qty = p_qty where id = p_item;

  perform _journaliser(
    v_resto, 'quantite', v_order, null,
    format('%s : %s → %s', v_nom, v_avant, p_qty),
    p_server, p_nom);

  return p_qty;
end $$;

revoke all on function caisse_ajouter_article(uuid, uuid, int, text, uuid, text) from public;
grant execute on function caisse_ajouter_article(uuid, uuid, int, text, uuid, text) to authenticated;

revoke all on function caisse_changer_quantite(uuid, int, uuid, text) from public;
grant execute on function caisse_changer_quantite(uuid, int, uuid, text) to authenticated;

-- ---------------------------------------------------------------------------
-- 3. Le SERVEUR peut ajouter sur une commande déjà servie
-- ---------------------------------------------------------------------------
-- Le dessert, le café, la deuxième tournée. Le convive peut déjà le faire
-- depuis son téléphone (client-adds-to-open-order.sql) : le serveur ne pouvait
-- pas le faire pour lui, ce qui n'a aucun sens en salle.
--
-- ⚠️ INSERT SEULEMENT. Modifier ou supprimer une ligne DÉJÀ SERVIE reste
-- interdit par cette voie : le plat est sorti de cuisine, et le retirer passe
-- par `annuler_ligne`, avec motif et trace. C'est la même frontière que pour
-- le convive.
drop policy if exists "items : serveur ajoute apres service" on order_items;
create policy "items : serveur ajoute apres service"
  on order_items for insert
  with check (
    exists (
      select 1 from orders o
      where o.id = order_id
        and is_active_server_of(o.restaurant_id)
        and o.status = 'served'
    )
  );

notify pgrst, 'reload schema';

-- ===========================================================================
-- Vérification
-- ===========================================================================
select 'caisse_ajouter_article' as objet,
       case when exists (select 1 from pg_proc where proname='caisse_ajouter_article')
            then 'présente' else 'ABSENTE' end as etat
union all
select 'caisse_changer_quantite',
       case when exists (select 1 from pg_proc where proname='caisse_changer_quantite')
            then 'présente' else 'ABSENTE' end
union all
select 'policy serveur ajoute apres service',
       case when exists (select 1 from pg_policies
                          where tablename='order_items'
                            and policyname='items : serveur ajoute apres service')
            then 'présente' else 'ABSENTE' end;

-- LE TEST QUI COMPTE — le prix ne vient pas de l'appelant :
--   1. relevez le prix d'un produit en promotion ;
--   2. ajoutez-le depuis la caisse ;
--   3. vérifiez que `order_items.unit_price` porte le PRIX D'OFFRE, et non le
--      prix catalogue.
-- select i.product_name, i.unit_price, p.price, p.promo_price
--   from order_items i join products p on p.id = i.product_id
--  where i.order_id = '<uuid>' order by i.created_at desc limit 3;
