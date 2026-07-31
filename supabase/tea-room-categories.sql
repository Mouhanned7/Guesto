-- ============================================================
-- Catégories « salon de thé » (+ produits) pour le restaurant démo.
-- Guesto n'est pas réservé aux restaurants : thés, cafés, pâtisseries,
-- jus… fonctionnent avec le même modèle (categories + products).
-- À exécuter dans Supabase : SQL Editor → coller → Run.
-- Restaurant ciblé : Le Petit Tunis (d0000000-…-000000000001).
-- Idempotent : on peut le relancer (on conflict do nothing).
-- ============================================================

-- 1) Nouvelles catégories (sort_order après les existantes).
insert into categories (restaurant_id, slug, name, emoji, image_url, sort_order) values
  ('d0000000-0000-4000-8000-000000000001', 'thes-infusions', 'Thés & infusions', '🫖', 'https://images.unsplash.com/photo-1571934811356-5cc061b6821f?w=600', 6),
  ('d0000000-0000-4000-8000-000000000001', 'cafes',          'Cafés',            '☕', 'https://images.unsplash.com/photo-1512568400610-62da28bc8a13?w=600', 7),
  ('d0000000-0000-4000-8000-000000000001', 'patisseries',    'Pâtisseries orientales', '🍮', 'https://images.unsplash.com/photo-1558326567-98ae2405596b?w=600', 8),
  ('d0000000-0000-4000-8000-000000000001', 'jus-smoothies',  'Jus & smoothies',  '🥤', 'https://images.unsplash.com/photo-1600271886742-f049cd451bba?w=600', 9),
  ('d0000000-0000-4000-8000-000000000001', 'glaces',         'Glaces & sorbets', '🍨', 'https://images.unsplash.com/photo-1497034825429-c343d7c6a68f?w=600', 10),
  ('d0000000-0000-4000-8000-000000000001', 'petit-dejeuner', 'Petit-déjeuner',   '🥐', 'https://images.unsplash.com/photo-1525351484163-7529414344d8?w=600', 11)
on conflict (restaurant_id, slug) do nothing;

-- 2) Quelques produits pour les catégories principales (photo obligatoire).
insert into products
  (restaurant_id, category_id, slug, name, tagline, description, price, image_url, ingredients, allergens, kcal, time_min, badge, popular)
values
  -- Thés & infusions
  ('d0000000-0000-4000-8000-000000000001',
   (select id from categories where restaurant_id='d0000000-0000-4000-8000-000000000001' and slug='thes-infusions'),
   'the-menthe', 'Thé à la menthe', 'Servi bien sucré', 'Thé vert infusé, menthe fraîche et pignons de pin.',
   3.500, 'https://images.unsplash.com/photo-1571934811356-5cc061b6821f?w=800',    -- Badge COURT : il sert à la fois de gros titre du bandeau « À la une » et
   -- de pastille posée sur la photo du plat (96 px de large). « Incontournable »
   -- débordait des deux.
   '{thé vert,menthe,pignons,sucre}', '{fruits à coque}', 90, 5, 'Top', true),
  ('d0000000-0000-4000-8000-000000000001',
   (select id from categories where restaurant_id='d0000000-0000-4000-8000-000000000001' and slug='thes-infusions'),
   'the-pignons', 'Thé aux pignons', 'Riche et parfumé', 'Thé noir corsé servi avec une généreuse dose de pignons grillés.',
   4.500, 'https://images.unsplash.com/photo-1571934811356-5cc061b6821f?w=800', '{thé noir,pignons}', '{fruits à coque}', 120, 6, null, false),
  ('d0000000-0000-4000-8000-000000000001',
   (select id from categories where restaurant_id='d0000000-0000-4000-8000-000000000001' and slug='thes-infusions'),
   'infusion-verveine', 'Infusion verveine', 'Douce et apaisante', 'Verveine séchée infusée, parfaite en fin de repas.',
   3.000, 'https://images.unsplash.com/photo-1571934811356-5cc061b6821f?w=800', '{verveine}', '{}', 5, 5, null, false),

  -- Cafés
  ('d0000000-0000-4000-8000-000000000001',
   (select id from categories where restaurant_id='d0000000-0000-4000-8000-000000000001' and slug='cafes'),
   'cafe-turc', 'Café turc', 'À la cardamome', 'Café moulu très fin, mijoté et servi avec sa mousse.',
   3.000, 'https://images.unsplash.com/photo-1512568400610-62da28bc8a13?w=800', '{café,cardamome}', '{}', 15, 6, null, true),
  ('d0000000-0000-4000-8000-000000000001',
   (select id from categories where restaurant_id='d0000000-0000-4000-8000-000000000001' and slug='cafes'),
   'cappuccino', 'Cappuccino', 'Mousse onctueuse', 'Espresso, lait vapeur et mousse de lait, cacao en surface.',
   4.000, 'https://images.unsplash.com/photo-1495474472287-4d71bcdd2085?w=800', '{café,lait}', '{lait}', 120, 5, null, false),

  -- Pâtisseries orientales
  ('d0000000-0000-4000-8000-000000000001',
   (select id from categories where restaurant_id='d0000000-0000-4000-8000-000000000001' and slug='patisseries'),
   'baklava', 'Baklava', 'Miel & fruits secs', 'Feuilles de filo, amandes, noix et sirop de miel parfumé.',
   5.500, 'https://images.unsplash.com/photo-1558326567-98ae2405596b?w=800', '{filo,amandes,noix,miel}', '{gluten,fruits à coque}', 320, 4, 'Fait maison', true),
  ('d0000000-0000-4000-8000-000000000001',
   (select id from categories where restaurant_id='d0000000-0000-4000-8000-000000000001' and slug='patisseries'),
   'makroudh', 'Makroudh', 'Semoule & dattes', 'Losange de semoule fourré aux dattes, frit et trempé dans le miel.',
   4.000, 'https://images.unsplash.com/photo-1519676867240-f03562e64548?w=800', '{semoule,dattes,miel}', '{gluten}', 280, 4, null, false),

  -- Jus & smoothies
  ('d0000000-0000-4000-8000-000000000001',
   (select id from categories where restaurant_id='d0000000-0000-4000-8000-000000000001' and slug='jus-smoothies'),
   'jus-orange', 'Jus d''orange pressé', '100% frais', 'Oranges pressées minute, sans sucre ajouté.',
   4.500, 'https://images.unsplash.com/photo-1600271886742-f049cd451bba?w=800', '{orange}', '{}', 110, 3, null, true),
  ('d0000000-0000-4000-8000-000000000001',
   (select id from categories where restaurant_id='d0000000-0000-4000-8000-000000000001' and slug='jus-smoothies'),
   'smoothie-fraise-banane', 'Smoothie fraise-banane', 'Crémeux', 'Fraises, banane et yaourt, mixés bien frais.',
   6.000, 'https://images.unsplash.com/photo-1600271886742-f049cd451bba?w=800', '{fraise,banane,yaourt}', '{lait}', 210, 4, null, false)
on conflict (restaurant_id, slug) do nothing;
