-- ============================================================
-- Correctif des images « salon de thé » — photos distinctes et cohérentes.
-- À lancer si vous avez déjà exécuté tea-room-categories.sql (le on conflict
-- do nothing ne réécrit pas les images). Restaurant : Le Petit Tunis.
-- À exécuter dans Supabase : SQL Editor → coller → Run.
-- ============================================================

do $$
declare r uuid := 'd0000000-0000-4000-8000-000000000001';
begin
  -- Catégories : une photo pertinente par catégorie.
  update categories set image_url = 'https://images.unsplash.com/photo-1571934811356-5cc061b6821f?w=600' where restaurant_id = r and slug = 'thes-infusions';  -- infusion
  update categories set image_url = 'https://images.unsplash.com/photo-1512568400610-62da28bc8a13?w=600' where restaurant_id = r and slug = 'cafes';           -- café latte
  update categories set image_url = 'https://images.unsplash.com/photo-1558326567-98ae2405596b?w=600'   where restaurant_id = r and slug = 'patisseries';     -- macarons
  update categories set image_url = 'https://images.unsplash.com/photo-1600271886742-f049cd451bba?w=600' where restaurant_id = r and slug = 'jus-smoothies';    -- jus d'orange
  update categories set image_url = 'https://images.unsplash.com/photo-1497034825429-c343d7c6a68f?w=600' where restaurant_id = r and slug = 'glaces';           -- glace
  update categories set image_url = 'https://images.unsplash.com/photo-1525351484163-7529414344d8?w=600' where restaurant_id = r and slug = 'petit-dejeuner';   -- œuf sur toast

  -- Produits : images cohérentes avec chaque plat.
  update products set image_url = 'https://images.unsplash.com/photo-1571934811356-5cc061b6821f?w=800' where restaurant_id = r and slug in ('the-menthe','the-pignons','infusion-verveine');
  update products set image_url = 'https://images.unsplash.com/photo-1512568400610-62da28bc8a13?w=800' where restaurant_id = r and slug = 'cafe-turc';
  update products set image_url = 'https://images.unsplash.com/photo-1495474472287-4d71bcdd2085?w=800' where restaurant_id = r and slug = 'cappuccino';
  update products set image_url = 'https://images.unsplash.com/photo-1558326567-98ae2405596b?w=800'   where restaurant_id = r and slug = 'baklava';
  update products set image_url = 'https://images.unsplash.com/photo-1519676867240-f03562e64548?w=800' where restaurant_id = r and slug = 'makroudh';
  update products set image_url = 'https://images.unsplash.com/photo-1600271886742-f049cd451bba?w=800' where restaurant_id = r and slug in ('jus-orange','smoothie-fraise-banane');
end $$;
