-- ============================================================
-- Guesto — ÉCLATER LES « TYPES AU CHOIX » EN PRODUITS À PART ENTIÈRE
-- ------------------------------------------------------------
-- Aujourd'hui, un jus « Fraise / Pistache / Banane » est UN produit portant
-- `products.variants` : le client choisit son parfum avant d'ajouter au
-- panier. C'est compact, mais chaque parfum partage la même photo, la même
-- description, et n'existe pas dans le menu.
--
-- Ce script transforme chaque produit à variantes en AUTANT DE PRODUITS
-- distincts — chacun avec son nom, sa photo et sa description. Le client voit
-- « Jus de fraise » et « Jus de pistache » côte à côte dans la carte.
--
-- L'ORIGINAL N'EST PAS SUPPRIMÉ, il est DÉSACTIVÉ (`is_available = false`) :
-- des commandes passées le référencent par `order_items.product_id`, et les
-- supprimer casserait l'historique et les statistiques. Il disparaît du menu
-- client sans rien emporter avec lui.
--
-- IDEMPOTENT : relancé, il met à jour les produits déjà créés au lieu d'en
-- ajouter. Les photos sont choisies par mot-clé du parfum, parmi des visuels
-- DÉJÀ VÉRIFIÉS ; un parfum inconnu garde la photo du produit d'origine.
--
-- PRÉREQUIS : product-variants.sql (colonne `products.variants`).
--
-- ⚠️ PORTÉE — par défaut TOUS les restaurants. Pour n'en traiter qu'un,
--    décommentez le filtre `and r.slug = '...'` dans la boucle.
-- ============================================================

-- ---------------------------------------------------------------------------
-- Petit utilitaire : retire les accents SANS dépendre de l'extension unaccent
-- (elle n'est pas toujours installée sur un projet Supabase).
-- ---------------------------------------------------------------------------
create or replace function unaccent_fallback(t text)
returns text language sql immutable as $$
  select translate(
    coalesce(t, ''),
    'àáâãäåçèéêëìíîïñòóôõöùúûüýÿÀÁÂÃÄÅÇÈÉÊËÌÍÎÏÑÒÓÔÕÖÙÚÛÜÝ',
    'aaaaaaceeeeiiiinooooouuuuyyAAAAAACEEEEIIIINOOOOOUUUUY'
  );
$$;

do $$
declare
  p          record;
  v_variant  text;
  v_i        int;
  v_slug     text;
  v_photo    text;
  v_key      text;
  v_created  int := 0;
  v_split    int := 0;
begin
  for p in
    select pr.id, pr.restaurant_id, pr.category_id, pr.slug, pr.name, pr.description,
           pr.price, pr.image_url, pr.ingredients, pr.sort_order, pr.variants
      from products pr
      join restaurants r on r.id = pr.restaurant_id
     where pr.variants is not null
       and cardinality(pr.variants) > 0
       and pr.is_available
       -- and r.slug = 'le-canari'
     order by pr.sort_order
  loop
    v_i := 0;
    foreach v_variant in array p.variants loop
      v_i := v_i + 1;
      v_key := lower(unaccent_fallback(v_variant));

      -- Photo par PARFUM, parmi des visuels déjà vérifiés. Sans
      -- correspondance, on garde celle du produit d'origine : mieux vaut une
      -- photo juste mais partagée qu'une photo fausse.
      v_photo := case
        when v_key like '%fraise%'       then 'https://images.unsplash.com/photo-1502741224143-90386d7f8c82?w=1080&h=1440&fit=crop&q=80&auto=format'  -- smoothie fraise, fraises fraîches
        when v_key like '%pistach%'      then 'https://images.unsplash.com/photo-1610137512859-aa919f651a05?w=1080&h=1440&fit=crop&q=80&auto=format'  -- pistaches en coque gros plan
        when v_key like '%banane%'       then 'https://images.unsplash.com/photo-1685967836529-b0e8d6938227?w=1080&h=1440&fit=crop&q=80&auto=format'  -- smoothie banane crémeux, grand verre
        when v_key like '%kiwi%'         then 'https://images.unsplash.com/photo-1610970881699-44a5587cabec?w=1080&h=1440&fit=crop&q=80&auto=format'  -- smoothie vert, kiwis coupés
        when v_key like '%orange%'       then 'https://images.unsplash.com/photo-1600271886742-f049cd451bba?w=1080&h=1440&fit=crop&q=80&auto=format'  -- grand verre jus d'orange
        when v_key like '%citron%'       then 'https://images.unsplash.com/photo-1623084921164-4a8c5c37a912?w=1080&h=1440&fit=crop&q=80&auto=format'  -- verre citronnade, tranches citron
        when v_key like '%ananas%'       then 'https://images.unsplash.com/photo-1607446045710-d5a8fd9bc1db?w=1080&h=1440&fit=crop&q=80&auto=format'  -- piña colada verre ananas, coco
        when v_key like '%mangue%'       then 'https://images.unsplash.com/photo-1662130187270-a4d52c700eb6?w=1080&h=1440&fit=crop&q=80&auto=format'  -- smoothie tropical jaune crémeux
        when v_key like '%chocolat%'     then 'https://images.unsplash.com/photo-1553787499-6f9133860278?w=1080&h=1440&fit=crop&q=80&auto=format'  -- milkshake chocolat avec chantilly
        when v_key like '%oreo%'         then 'https://images.unsplash.com/photo-1572490122747-3968b75cc699?w=1080&h=1440&fit=crop&q=80&auto=format'  -- frappé Oreo biscuit dessus
        when v_key like '%caramel%'      then 'https://images.unsplash.com/photo-1637178035222-a08f2d4dd1a3?w=1080&h=1440&fit=crop&q=80&auto=format'  -- frappuccino caramel chantilly
        when v_key like '%vanille%'      then 'https://images.unsplash.com/photo-1568901839119-631418a3910d?w=1080&h=1440&fit=crop&q=80&auto=format'  -- milkshake blanc crémeux, grand verre
        when v_key like '%speculoos%'    then 'https://images.unsplash.com/photo-1633966094251-8e656bc6300d?w=1080&h=1440&fit=crop&q=80&auto=format'  -- milkshake spéculoos biscuit Lotus
        when v_key like '%noisette%' or v_key like '%nutella%'
             then 'https://images.unsplash.com/photo-1584053386451-f078fff801ae?w=1080&h=1440&fit=crop&q=80&auto=format'  -- pots de Nutella pâte à tartiner
        when v_key like '%myrtille%' or v_key like '%fruit%rouge%' or v_key like '%bois%'
             then 'https://images.unsplash.com/photo-1615478503562-ec2d8aa0e24e?w=1080&h=1440&fit=crop&q=80&auto=format'  -- smoothie violet fruits rouges banane
        else p.image_url
      end;

      v_slug := left(p.slug, 48) || '-' || left(regexp_replace(v_key, '[^a-z0-9]+', '-', 'g'), 12);
      v_slug := trim(both '-' from v_slug);

      insert into products
        (restaurant_id, category_id, slug, name, description, price, image_url,
         ingredients, sort_order, is_available)
      values (
        p.restaurant_id, p.category_id, v_slug,
        p.name || ' ' || v_variant,
        -- La description d'origine reste vraie ; on la précise du parfum.
        coalesce(nullif(p.description, ''), p.name) || ' — ' || v_variant || '.',
        p.price, v_photo, p.ingredients, p.sort_order * 10 + v_i, true
      )
      on conflict (restaurant_id, slug) do update
         set category_id  = excluded.category_id,
             name         = excluded.name,
             description  = excluded.description,
             price        = excluded.price,
             image_url    = excluded.image_url,
             ingredients  = excluded.ingredients,
             sort_order   = excluded.sort_order,
             is_available = true;

      v_created := v_created + 1;
    end loop;

    -- L'original quitte le menu, mais reste en base pour l'historique.
    update products
       set is_available = false,
           variants     = null
     where id = p.id;

    v_split := v_split + 1;
  end loop;

  raise notice 'Éclatement terminé : % produit(s) à variantes → % produit(s) créés.',
    v_split, v_created;
end $$;

-- ============================================================
-- Vérification
-- ============================================================
--   -- Ce qui va être éclaté (à lancer AVANT) :
--   select r.name as restaurant, p.name, p.variants
--     from products p join restaurants r on r.id = p.restaurant_id
--    where p.variants is not null and cardinality(p.variants) > 0 and p.is_available;
--
--   -- Après : les nouveaux produits, et l'original retiré du menu
--   select name, price, is_available, image_url
--     from products
--    where restaurant_id = (select id from restaurants where slug = 'le-canari')
--    order by sort_order;
--
--   -- Revenir en arrière (avant d'avoir touché aux photos) :
--   --   update products set is_available = true where id = '<id original>';
--   --   delete from products where slug like '<slug original>-%';
-- ============================================================
