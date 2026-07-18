-- ============================================================================
-- GUESTO — Données de test (seed)
-- À exécuter APRÈS schema.sql (SQL Editor Supabase, ou `supabase db reset`
-- avec ce fichier déclaré dans supabase/config.toml → [db.seed]).
--
-- Comptes de test (mot de passe commun : guesto123) :
--   owner1@guesto.tn   Karim Ben Salah   → owner de "Le Petit Tunis"
--   owner2@guesto.tn   Sonia Trabelsi    → owner de "Dar El Bahr"
--   server1@guesto.tn  Yassine Khelifi   → SRV-1001 (actif Petit Tunis, ex-Dar El Bahr)
--   server2@guesto.tn  Amira Bouazizi    → SRV-1002 (active dans les 2 restos)
--   server3@guesto.tn  Mehdi Gharbi      → SRV-1003 (invitation en attente)
--   client1@guesto.tn  Nour Mansouri
--   client2@guesto.tn  Ahmed Zaidi
--   client3@guesto.tn  Leïla Haddad
--
-- UUIDs fixes : a…=owners, b…=serveurs, c…=clients, d…=restaurants,
-- e…=tables, f…=catégories, 1…=produits, 2…=liens, 3…=commandes,
-- 4…=convives, 6…=chat.
-- ============================================================================

-- ---------------------------------------------------------------------------
-- 1. UTILISATEURS AUTH (le trigger handle_new_user crée les profils)
-- ---------------------------------------------------------------------------
insert into auth.users
  (instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
   raw_app_meta_data, raw_user_meta_data, created_at, updated_at,
   confirmation_token, recovery_token, email_change, email_change_token_new)
values
  ('00000000-0000-0000-0000-000000000000', 'a0000000-0000-4000-8000-000000000001', 'authenticated', 'authenticated',
   'owner1@guesto.tn', crypt('guesto123', gen_salt('bf')), now(),
   '{"provider":"email","providers":["email"]}',
   '{"role":"owner","full_name":"Karim Ben Salah","avatar_url":"https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=200"}',
   now(), now(), '', '', '', ''),
  ('00000000-0000-0000-0000-000000000000', 'a0000000-0000-4000-8000-000000000002', 'authenticated', 'authenticated',
   'owner2@guesto.tn', crypt('guesto123', gen_salt('bf')), now(),
   '{"provider":"email","providers":["email"]}',
   '{"role":"owner","full_name":"Sonia Trabelsi","avatar_url":"https://images.unsplash.com/photo-1494790108377-be9c29b29330?w=200"}',
   now(), now(), '', '', '', ''),
  ('00000000-0000-0000-0000-000000000000', 'b0000000-0000-4000-8000-000000000001', 'authenticated', 'authenticated',
   'server1@guesto.tn', crypt('guesto123', gen_salt('bf')), now(),
   '{"provider":"email","providers":["email"]}',
   '{"role":"server","full_name":"Yassine Khelifi","avatar_url":"https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=200"}',
   now(), now(), '', '', '', ''),
  ('00000000-0000-0000-0000-000000000000', 'b0000000-0000-4000-8000-000000000002', 'authenticated', 'authenticated',
   'server2@guesto.tn', crypt('guesto123', gen_salt('bf')), now(),
   '{"provider":"email","providers":["email"]}',
   '{"role":"server","full_name":"Amira Bouazizi","avatar_url":"https://images.unsplash.com/photo-1494790108377-be9c29b29330?w=200"}',
   now(), now(), '', '', '', ''),
  ('00000000-0000-0000-0000-000000000000', 'b0000000-0000-4000-8000-000000000003', 'authenticated', 'authenticated',
   'server3@guesto.tn', crypt('guesto123', gen_salt('bf')), now(),
   '{"provider":"email","providers":["email"]}',
   '{"role":"server","full_name":"Mehdi Gharbi"}',
   now(), now(), '', '', '', ''),
  ('00000000-0000-0000-0000-000000000000', 'c0000000-0000-4000-8000-000000000001', 'authenticated', 'authenticated',
   'client1@guesto.tn', crypt('guesto123', gen_salt('bf')), now(),
   '{"provider":"email","providers":["email"]}',
   '{"role":"client","full_name":"Nour Mansouri","avatar_url":"https://images.unsplash.com/photo-1494790108377-be9c29b29330?w=200"}',
   now(), now(), '', '', '', ''),
  ('00000000-0000-0000-0000-000000000000', 'c0000000-0000-4000-8000-000000000002', 'authenticated', 'authenticated',
   'client2@guesto.tn', crypt('guesto123', gen_salt('bf')), now(),
   '{"provider":"email","providers":["email"]}',
   '{"role":"client","full_name":"Ahmed Zaidi","avatar_url":"https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=200"}',
   now(), now(), '', '', '', ''),
  ('00000000-0000-0000-0000-000000000000', 'c0000000-0000-4000-8000-000000000003', 'authenticated', 'authenticated',
   'client3@guesto.tn', crypt('guesto123', gen_salt('bf')), now(),
   '{"provider":"email","providers":["email"]}',
   '{"role":"client","full_name":"Leïla Haddad"}',
   now(), now(), '', '', '', '');

-- Identités email (requises par GoTrue pour la connexion par mot de passe).
insert into auth.identities (id, user_id, provider_id, identity_data, provider, last_sign_in_at, created_at, updated_at)
select gen_random_uuid(), u.id, u.id::text,
       jsonb_build_object('sub', u.id::text, 'email', u.email, 'email_verified', true),
       'email', now(), now(), now()
from auth.users u
where u.email like '%@guesto.tn';

-- Téléphones sur les profils (créés par le trigger).
update profiles set phone = '+216 22 111 001' where id = 'a0000000-0000-4000-8000-000000000001';
update profiles set phone = '+216 22 111 002' where id = 'a0000000-0000-4000-8000-000000000002';
update profiles set phone = '+216 55 200 001' where id = 'b0000000-0000-4000-8000-000000000001';
update profiles set phone = '+216 55 200 002' where id = 'b0000000-0000-4000-8000-000000000002';

-- ---------------------------------------------------------------------------
-- 2. RESTAURANTS
-- ---------------------------------------------------------------------------
insert into restaurants (id, owner_id, slug, name, cuisine, city, address, phone, cover_url, logo_url, accent_color, theme) values
  ('d0000000-0000-4000-8000-000000000001', 'a0000000-0000-4000-8000-000000000001',
   'le-petit-tunis', 'Le Petit Tunis', 'Tunisienne', 'Tunis', '14 rue de Marseille, Tunis',
   '+216 71 300 100', 'https://images.unsplash.com/photo-1517248135467-4c7edcad34c4?w=1200',
   null, '#E86A33', '{"primary":"#E86A33","mode":"light","font":"Poppins"}'),
  ('d0000000-0000-4000-8000-000000000002', 'a0000000-0000-4000-8000-000000000002',
   'dar-el-bahr', 'Dar El Bahr', 'Poissons & fruits de mer', 'La Marsa', 'Corniche, La Marsa',
   '+216 71 400 200', 'https://images.unsplash.com/photo-1512621776951-a57141f2eefd?w=1200',
   null, '#1B6B93', '{"primary":"#1B6B93","mode":"light","font":"Poppins"}');

-- ---------------------------------------------------------------------------
-- 3. TABLES (le qr_token est encodé dans le QR posé sur chaque table)
-- ---------------------------------------------------------------------------
insert into tables (id, restaurant_id, label, seats) values
  ('e0000000-0000-4000-8000-000000000101', 'd0000000-0000-4000-8000-000000000001', 'T1', 2),
  ('e0000000-0000-4000-8000-000000000102', 'd0000000-0000-4000-8000-000000000001', 'T2', 4),
  ('e0000000-0000-4000-8000-000000000103', 'd0000000-0000-4000-8000-000000000001', 'T3', 4),
  ('e0000000-0000-4000-8000-000000000104', 'd0000000-0000-4000-8000-000000000001', 'T4', 6),
  ('e0000000-0000-4000-8000-000000000105', 'd0000000-0000-4000-8000-000000000001', 'T5', 2),
  ('e0000000-0000-4000-8000-000000000106', 'd0000000-0000-4000-8000-000000000001', 'T6', 8),
  ('e0000000-0000-4000-8000-000000000201', 'd0000000-0000-4000-8000-000000000002', 'T1', 4),
  ('e0000000-0000-4000-8000-000000000202', 'd0000000-0000-4000-8000-000000000002', 'T2', 4),
  ('e0000000-0000-4000-8000-000000000203', 'd0000000-0000-4000-8000-000000000002', 'T3', 6),
  ('e0000000-0000-4000-8000-000000000204', 'd0000000-0000-4000-8000-000000000002', 'T4', 2);

-- ---------------------------------------------------------------------------
-- 4. CATÉGORIES & PRODUITS
-- ---------------------------------------------------------------------------
insert into categories (id, restaurant_id, slug, name, emoji, image_url, sort_order) values
  ('f0000000-0000-4000-8000-000000000101', 'd0000000-0000-4000-8000-000000000001', 'entrees',   'Entrées',   '🥗', 'https://images.unsplash.com/photo-1512621776951-a57141f2eefd?w=600', 1),
  ('f0000000-0000-4000-8000-000000000102', 'd0000000-0000-4000-8000-000000000001', 'plats',     'Plats',     '🍲', 'https://images.unsplash.com/photo-1585032226651-759b368d7246?w=600', 2),
  ('f0000000-0000-4000-8000-000000000103', 'd0000000-0000-4000-8000-000000000001', 'grillades', 'Grillades', '🔥', 'https://images.unsplash.com/photo-1568901346375-23c9450c58cd?w=600', 3),
  ('f0000000-0000-4000-8000-000000000104', 'd0000000-0000-4000-8000-000000000001', 'desserts',  'Desserts',  '🍩', 'https://images.unsplash.com/photo-1551024601-bec78aea704b?w=600', 4),
  ('f0000000-0000-4000-8000-000000000105', 'd0000000-0000-4000-8000-000000000001', 'boissons',  'Boissons',  '🍹', 'https://images.unsplash.com/photo-1509042239860-f550ce710b93?w=600', 5),
  ('f0000000-0000-4000-8000-000000000201', 'd0000000-0000-4000-8000-000000000002', 'entrees-mer', 'Entrées de la mer',        '🐙', 'https://images.unsplash.com/photo-1512621776951-a57141f2eefd?w=600', 1),
  ('f0000000-0000-4000-8000-000000000202', 'd0000000-0000-4000-8000-000000000002', 'poissons',    'Poissons & fruits de mer', '🐟', 'https://images.unsplash.com/photo-1563379091339-03b21ab4a4f8?w=600', 2),
  ('f0000000-0000-4000-8000-000000000203', 'd0000000-0000-4000-8000-000000000002', 'desserts',    'Desserts',                 '🍰', 'https://images.unsplash.com/photo-1551024601-bec78aea704b?w=600', 3);

insert into products (id, restaurant_id, category_id, slug, name, tagline, description, price, image_url, ingredients, allergens, kcal, time_min, badge, popular) values
  -- Le Petit Tunis — Entrées
  ('10000000-0000-4000-8000-000000000101', 'd0000000-0000-4000-8000-000000000001', 'f0000000-0000-4000-8000-000000000101',
   'brik-a-l-oeuf', 'Brik à l''œuf', 'Croustillant, œuf coulant', 'Feuille de malsouka croustillante, œuf, thon, câpres et persil.',
   4.500, 'https://images.unsplash.com/photo-1599043513900-ed6fe01d3833?w=800', '{malsouka,œuf,thon,câpres,persil}', '{gluten,œuf,poisson}', 320, 10, 'Classique', true),
  ('10000000-0000-4000-8000-000000000102', 'd0000000-0000-4000-8000-000000000001', 'f0000000-0000-4000-8000-000000000101',
   'salade-mechouia', 'Salade méchouia', 'Grillée au feu de bois', 'Poivrons et tomates grillés, ail, huile d''olive, thon et œuf.',
   6.500, 'https://images.unsplash.com/photo-1512621776951-a57141f2eefd?w=800', '{poivron,tomate,ail,thon,œuf}', '{poisson,œuf}', 210, 15, null, true),
  ('10000000-0000-4000-8000-000000000103', 'd0000000-0000-4000-8000-000000000001', 'f0000000-0000-4000-8000-000000000101',
   'slata-tounsia', 'Slata tounsia', null, 'Salade fraîche de tomates, concombres, oignons et olives.',
   7.000, 'https://images.unsplash.com/photo-1512621776951-a57141f2eefd?w=800', '{tomate,concombre,oignon,olive}', '{}', 150, 10, null, false),
  -- Le Petit Tunis — Plats
  ('10000000-0000-4000-8000-000000000104', 'd0000000-0000-4000-8000-000000000001', 'f0000000-0000-4000-8000-000000000102',
   'couscous-agneau', 'Couscous à l''agneau', 'Le plat signature', 'Couscous vapeur, agneau fondant, légumes de saison et bouillon parfumé.',
   18.500, 'https://images.unsplash.com/photo-1585032226651-759b368d7246?w=800', '{semoule,agneau,carotte,courgette,pois chiches}', '{gluten}', 780, 35, 'Signature', true),
  ('10000000-0000-4000-8000-000000000105', 'd0000000-0000-4000-8000-000000000001', 'f0000000-0000-4000-8000-000000000102',
   'ojja-merguez', 'Ojja merguez', 'Relevée comme il faut', 'Œufs pochés dans une sauce tomate épicée, merguez artisanales.',
   12.000, 'https://images.unsplash.com/photo-1563379091339-03b21ab4a4f8?w=800', '{œuf,tomate,merguez,harissa}', '{œuf}', 560, 20, null, true),
  ('10000000-0000-4000-8000-000000000106', 'd0000000-0000-4000-8000-000000000001', 'f0000000-0000-4000-8000-000000000102',
   'makloub-thon', 'Makloub au thon', null, 'Galette garnie thon, fromage, harissa douce et frites.',
   9.500, 'https://images.unsplash.com/photo-1565299624946-b28f40a0ae38?w=800', '{galette,thon,fromage,harissa,frites}', '{gluten,poisson,lait}', 650, 15, null, false),
  ('10000000-0000-4000-8000-000000000107', 'd0000000-0000-4000-8000-000000000001', 'f0000000-0000-4000-8000-000000000102',
   'lablabi', 'Lablabi', 'Réconfort garanti', 'Pois chiches, bouillon à l''ail et au cumin, pain rassis, harissa.',
   6.000, 'https://images.unsplash.com/photo-1596797038530-2c107229654b?w=800', '{pois chiches,ail,cumin,pain,harissa}', '{gluten}', 480, 12, null, false),
  -- Le Petit Tunis — Grillades
  ('10000000-0000-4000-8000-000000000108', 'd0000000-0000-4000-8000-000000000001', 'f0000000-0000-4000-8000-000000000103',
   'grillade-mixte', 'Grillade mixte', 'Pour les gros appétits', 'Assortiment brochettes, escalope, merguez, servi avec riz et salade.',
   25.000, 'https://images.unsplash.com/photo-1568901346375-23c9450c58cd?w=800', '{poulet,agneau,merguez,riz}', '{}', 920, 30, null, true),
  ('10000000-0000-4000-8000-000000000109', 'd0000000-0000-4000-8000-000000000001', 'f0000000-0000-4000-8000-000000000103',
   'escalope-grillee', 'Escalope grillée', null, 'Escalope de poulet marinée, frites maison et sauce à l''ail.',
   14.500, 'https://images.unsplash.com/photo-1432139555190-58524dae6a55?w=800', '{poulet,frites,ail}', '{}', 700, 20, null, false),
  -- Le Petit Tunis — Desserts & boissons
  ('10000000-0000-4000-8000-000000000110', 'd0000000-0000-4000-8000-000000000001', 'f0000000-0000-4000-8000-000000000104',
   'bambalouni', 'Bambalouni', 'Chaud et sucré', 'Beignet tunisien saupoudré de sucre, servi chaud.',
   3.500, 'https://images.unsplash.com/photo-1551024601-bec78aea704b?w=800', '{farine,sucre}', '{gluten}', 380, 8, null, true),
  ('10000000-0000-4000-8000-000000000111', 'd0000000-0000-4000-8000-000000000001', 'f0000000-0000-4000-8000-000000000105',
   'the-menthe-pignons', 'Thé à la menthe aux pignons', null, 'Thé vert à la menthe fraîche, pignons grillés.',
   3.500, 'https://images.unsplash.com/photo-1509042239860-f550ce710b93?w=800', '{thé vert,menthe,pignons}', '{fruits à coque}', 90, 5, null, false),
  ('10000000-0000-4000-8000-000000000112', 'd0000000-0000-4000-8000-000000000001', 'f0000000-0000-4000-8000-000000000105',
   'citronnade', 'Citronnade fraîche', 'Pressée minute', 'Citrons pressés, menthe, fleur d''oranger.',
   4.000, 'https://images.unsplash.com/photo-1438761681033-6461ffad8d80?w=800', '{citron,menthe,fleur d''oranger}', '{}', 120, 5, null, true),
  -- Dar El Bahr
  ('10000000-0000-4000-8000-000000000201', 'd0000000-0000-4000-8000-000000000002', 'f0000000-0000-4000-8000-000000000201',
   'salade-poulpe', 'Salade de poulpe', 'Fraîcheur iodée', 'Poulpe tendre, pommes de terre, persil, citron et huile d''olive.',
   12.000, 'https://images.unsplash.com/photo-1512621776951-a57141f2eefd?w=800', '{poulpe,pomme de terre,persil,citron}', '{mollusques}', 260, 15, null, true),
  ('10000000-0000-4000-8000-000000000202', 'd0000000-0000-4000-8000-000000000002', 'f0000000-0000-4000-8000-000000000202',
   'spaghetti-fruits-de-mer', 'Spaghetti aux fruits de mer', null, 'Spaghetti, crevettes, moules, calamars, sauce tomate au vin blanc.',
   22.000, 'https://images.unsplash.com/photo-1563379091339-03b21ab4a4f8?w=800', '{spaghetti,crevette,moule,calamar,tomate}', '{gluten,crustacés,mollusques}', 720, 25, 'Populaire', true),
  ('10000000-0000-4000-8000-000000000203', 'd0000000-0000-4000-8000-000000000002', 'f0000000-0000-4000-8000-000000000202',
   'loup-grille', 'Loup grillé', 'Pêche du jour', 'Loup entier grillé, servi avec légumes et sauce vierge.',
   28.000, 'https://images.unsplash.com/photo-1519708227418-c8fd9a32b7a2?w=800', '{loup,légumes,citron}', '{poisson}', 540, 30, 'Pêche du jour', true),
  ('10000000-0000-4000-8000-000000000204', 'd0000000-0000-4000-8000-000000000002', 'f0000000-0000-4000-8000-000000000202',
   'crevettes-ail', 'Crevettes sautées à l''ail', null, 'Crevettes royales sautées à l''ail et au piment doux.',
   24.000, 'https://images.unsplash.com/photo-1631452180519-c014fe946bc7?w=800', '{crevette,ail,piment}', '{crustacés}', 430, 18, null, false),
  ('10000000-0000-4000-8000-000000000205', 'd0000000-0000-4000-8000-000000000002', 'f0000000-0000-4000-8000-000000000202',
   'complet-poisson', 'Complet poisson', 'Le classique du bord de mer', 'Poisson frit, tastira, frites, salade méchouia.',
   19.500, 'https://images.unsplash.com/photo-1579584425555-c3ce17fd4351?w=800', '{poisson,tastira,frites,méchouia}', '{poisson,gluten}', 810, 25, null, true),
  ('10000000-0000-4000-8000-000000000206', 'd0000000-0000-4000-8000-000000000002', 'f0000000-0000-4000-8000-000000000203',
   'tiramisu', 'Tiramisu maison', null, 'Mascarpone, café, cacao — la touche sucrée de la corniche.',
   8.000, 'https://images.unsplash.com/photo-1551024601-bec78aea704b?w=800', '{mascarpone,café,cacao,biscuit}', '{lait,œuf,gluten}', 450, 10, null, false);

-- Galeries multi-photos + vidéo de démo (visionneuse plein écran de l'app client).
update products set
  gallery = array[
    'https://images.unsplash.com/photo-1596797038530-2c107229654b?w=800',
    'https://images.unsplash.com/photo-1631452180519-c014fe946bc7?w=800',
    'https://images.unsplash.com/photo-1599043513900-ed6fe01d3833?w=800'
  ],
  video_url = 'https://storage.googleapis.com/gtv-videos-bucket/sample/ForBiggerBlazes.mp4'
where id = '10000000-0000-4000-8000-000000000104'; -- Couscous à l'agneau

update products set gallery = array[
    'https://images.unsplash.com/photo-1432139555190-58524dae6a55?w=800',
    'https://images.unsplash.com/photo-1633945274405-b6c8069047b0?w=800'
  ]
where id = '10000000-0000-4000-8000-000000000108'; -- Grillade mixte

update products set gallery = array[
    'https://images.unsplash.com/photo-1579584425555-c3ce17fd4351?w=800',
    'https://images.unsplash.com/photo-1563379091339-03b21ab4a4f8?w=800'
  ]
where id = '10000000-0000-4000-8000-000000000203'; -- Loup grillé

-- ---------------------------------------------------------------------------
-- 5. SERVEURS & LIENS D'ÉQUIPE
-- ---------------------------------------------------------------------------
insert into servers (id, unique_server_id, id_number_hash, verification_status, bio, years_experience) values
  ('b0000000-0000-4000-8000-000000000001', 'SRV-1001', encode(digest('CIN-01234567', 'sha256'), 'hex'), 'verified',
   'Serveur passionné, 6 ans d''expérience en salle. Rapide, souriant, bilingue FR/AR.', 6),
  ('b0000000-0000-4000-8000-000000000002', 'SRV-1002', encode(digest('CIN-07654321', 'sha256'), 'hex'), 'verified',
   'Spécialiste service en terrasse et gestion des grandes tablées.', 4),
  ('b0000000-0000-4000-8000-000000000003', 'SRV-1003', encode(digest('CIN-11223344', 'sha256'), 'hex'), 'pending',
   'Débutant motivé, disponible soirs et week-ends.', 1);

insert into server_restaurant_links (id, server_id, restaurant_id, status, invited_by, assigned_tables, created_at, responded_at, started_at, ended_at) values
  -- Yassine : actif au Petit Tunis (T1-T3), ex-Dar El Bahr (historique CV)
  ('20000000-0000-4000-8000-000000000001', 'b0000000-0000-4000-8000-000000000001', 'd0000000-0000-4000-8000-000000000001',
   'active', 'a0000000-0000-4000-8000-000000000001',
   '{e0000000-0000-4000-8000-000000000101,e0000000-0000-4000-8000-000000000102,e0000000-0000-4000-8000-000000000103}',
   now() - interval '16 months', now() - interval '16 months', '2025-03-01', null),
  ('20000000-0000-4000-8000-000000000004', 'b0000000-0000-4000-8000-000000000001', 'd0000000-0000-4000-8000-000000000002',
   'removed', 'a0000000-0000-4000-8000-000000000002', '{}',
   now() - interval '3 years', now() - interval '3 years', '2023-05-01', '2024-12-31'),
  -- Amira : active dans les deux restaurants
  ('20000000-0000-4000-8000-000000000002', 'b0000000-0000-4000-8000-000000000002', 'd0000000-0000-4000-8000-000000000001',
   'active', 'a0000000-0000-4000-8000-000000000001',
   '{e0000000-0000-4000-8000-000000000104,e0000000-0000-4000-8000-000000000105,e0000000-0000-4000-8000-000000000106}',
   now() - interval '6 months', now() - interval '6 months', '2026-01-15', null),
  ('20000000-0000-4000-8000-000000000005', 'b0000000-0000-4000-8000-000000000002', 'd0000000-0000-4000-8000-000000000002',
   'active', 'a0000000-0000-4000-8000-000000000002',
   '{e0000000-0000-4000-8000-000000000201,e0000000-0000-4000-8000-000000000202}',
   now() - interval '13 months', now() - interval '13 months', '2025-06-01', null),
  -- Mehdi : invitation en attente au Petit Tunis (visible dans l'App Serveur)
  ('20000000-0000-4000-8000-000000000003', 'b0000000-0000-4000-8000-000000000003', 'd0000000-0000-4000-8000-000000000001',
   'pending', 'a0000000-0000-4000-8000-000000000001', '{}',
   now() - interval '2 hours', null, null, null);

-- ---------------------------------------------------------------------------
-- 6. COMMANDES (une par statut clé du cycle de vie)
--    NB : total_amount est recalculé automatiquement par trigger,
--    et order_number attribué par trigger à l'insertion (statut ≠ selection).
-- ---------------------------------------------------------------------------

-- ① PAYÉE — Le Petit Tunis, T2, servie par Yassine, il y a 3 h.
insert into orders (id, restaurant_id, table_id, server_id, created_by, status, payment_status, guest_count,
                    created_at, submitted_at, confirmed_at, preparing_at, served_at, paid_at) values
  ('30000000-0000-4000-8000-000000000001', 'd0000000-0000-4000-8000-000000000001', 'e0000000-0000-4000-8000-000000000102',
   'b0000000-0000-4000-8000-000000000001', 'c0000000-0000-4000-8000-000000000001', 'paid', 'paid', 2,
   now() - interval '3 hours 40 minutes', now() - interval '3 hours 30 minutes', now() - interval '3 hours 25 minutes',
   now() - interval '3 hours 20 minutes', now() - interval '2 hours 50 minutes', now() - interval '2 hours 10 minutes');

-- ② SERVIE (à encaisser) — T5, Amira.
insert into orders (id, restaurant_id, table_id, server_id, created_by, status, guest_count,
                    created_at, submitted_at, confirmed_at, preparing_at, served_at) values
  ('30000000-0000-4000-8000-000000000002', 'd0000000-0000-4000-8000-000000000001', 'e0000000-0000-4000-8000-000000000105',
   'b0000000-0000-4000-8000-000000000002', 'c0000000-0000-4000-8000-000000000002', 'served', 1,
   now() - interval '75 minutes', now() - interval '70 minutes', now() - interval '65 minutes',
   now() - interval '60 minutes', now() - interval '25 minutes');

-- ③ EN PRÉPARATION — T4, Amira (visible écran cuisine).
insert into orders (id, restaurant_id, table_id, server_id, created_by, status, guest_count,
                    created_at, submitted_at, confirmed_at, preparing_at) values
  ('30000000-0000-4000-8000-000000000003', 'd0000000-0000-4000-8000-000000000001', 'e0000000-0000-4000-8000-000000000104',
   'b0000000-0000-4000-8000-000000000002', 'c0000000-0000-4000-8000-000000000003', 'preparing', 3,
   now() - interval '30 minutes', now() - interval '25 minutes', now() - interval '20 minutes', now() - interval '18 minutes');

-- ④ EN ATTENTE DE CONFIRMATION — T1, arrivée il y a 2 min ("hot" dans l'app serveur).
insert into orders (id, restaurant_id, table_id, created_by, status, guest_count, created_at, submitted_at) values
  ('30000000-0000-4000-8000-000000000004', 'd0000000-0000-4000-8000-000000000001', 'e0000000-0000-4000-8000-000000000101',
   'c0000000-0000-4000-8000-000000000003', 'pending_confirmation', 2,
   now() - interval '10 minutes', now() - interval '2 minutes');

-- ⑤ SÉLECTION EN COURS — T3, panier d'Ahmed (pas encore envoyé).
insert into orders (id, restaurant_id, table_id, created_by, status, guest_count, created_at) values
  ('30000000-0000-4000-8000-000000000005', 'd0000000-0000-4000-8000-000000000001', 'e0000000-0000-4000-8000-000000000103',
   'c0000000-0000-4000-8000-000000000002', 'selection', 1, now() - interval '5 minutes');

-- ⑥ CONFIRMÉE — Dar El Bahr, T2, Amira.
insert into orders (id, restaurant_id, table_id, server_id, created_by, status, guest_count,
                    created_at, submitted_at, confirmed_at) values
  ('30000000-0000-4000-8000-000000000006', 'd0000000-0000-4000-8000-000000000002', 'e0000000-0000-4000-8000-000000000202',
   'b0000000-0000-4000-8000-000000000002', 'c0000000-0000-4000-8000-000000000001', 'confirmed', 2,
   now() - interval '15 minutes', now() - interval '12 minutes', now() - interval '8 minutes');

-- Convives ------------------------------------------------------------------
insert into order_participants (id, order_id, client_id, display_name, is_guest) values
  -- ① Nour + un invité sans compte
  ('40000000-0000-4000-8000-000000000011', '30000000-0000-4000-8000-000000000001', 'c0000000-0000-4000-8000-000000000001', 'Nour', false),
  ('40000000-0000-4000-8000-000000000012', '30000000-0000-4000-8000-000000000001', null, 'Invité 1', true),
  -- ②
  ('40000000-0000-4000-8000-000000000021', '30000000-0000-4000-8000-000000000002', 'c0000000-0000-4000-8000-000000000002', 'Ahmed', false),
  -- ③ Leïla + 2 invités
  ('40000000-0000-4000-8000-000000000031', '30000000-0000-4000-8000-000000000003', 'c0000000-0000-4000-8000-000000000003', 'Leïla', false),
  ('40000000-0000-4000-8000-000000000032', '30000000-0000-4000-8000-000000000003', null, 'Invité 1', true),
  ('40000000-0000-4000-8000-000000000033', '30000000-0000-4000-8000-000000000003', null, 'Invité 2', true),
  -- ④
  ('40000000-0000-4000-8000-000000000041', '30000000-0000-4000-8000-000000000004', 'c0000000-0000-4000-8000-000000000003', 'Leïla', false),
  ('40000000-0000-4000-8000-000000000042', '30000000-0000-4000-8000-000000000004', null, 'Invité 1', true),
  -- ⑤
  ('40000000-0000-4000-8000-000000000051', '30000000-0000-4000-8000-000000000005', 'c0000000-0000-4000-8000-000000000002', 'Ahmed', false),
  -- ⑥ Nour + invité
  ('40000000-0000-4000-8000-000000000061', '30000000-0000-4000-8000-000000000006', 'c0000000-0000-4000-8000-000000000001', 'Nour', false),
  ('40000000-0000-4000-8000-000000000062', '30000000-0000-4000-8000-000000000006', null, 'Invité 1', true);

-- Articles (snapshots nom/prix ; total recalculé par trigger) ----------------
insert into order_items (order_id, product_id, participant_id, product_name, unit_price, image_url, qty, note) values
  -- ① total 38.000 : Nour 22.500 / Invité 15.500
  ('30000000-0000-4000-8000-000000000001', '10000000-0000-4000-8000-000000000104', '40000000-0000-4000-8000-000000000011', 'Couscous à l''agneau', 18.500, 'https://images.unsplash.com/photo-1585032226651-759b368d7246?w=800', 1, 'Peu épicé svp'),
  ('30000000-0000-4000-8000-000000000001', '10000000-0000-4000-8000-000000000112', '40000000-0000-4000-8000-000000000011', 'Citronnade fraîche', 4.000, 'https://images.unsplash.com/photo-1438761681033-6461ffad8d80?w=800', 1, null),
  ('30000000-0000-4000-8000-000000000001', '10000000-0000-4000-8000-000000000105', '40000000-0000-4000-8000-000000000012', 'Ojja merguez', 12.000, 'https://images.unsplash.com/photo-1563379091339-03b21ab4a4f8?w=800', 1, null),
  ('30000000-0000-4000-8000-000000000001', '10000000-0000-4000-8000-000000000111', '40000000-0000-4000-8000-000000000012', 'Thé à la menthe aux pignons', 3.500, 'https://images.unsplash.com/photo-1509042239860-f550ce710b93?w=800', 1, null),
  -- ② total 27.000
  ('30000000-0000-4000-8000-000000000002', '10000000-0000-4000-8000-000000000108', '40000000-0000-4000-8000-000000000021', 'Grillade mixte', 25.000, 'https://images.unsplash.com/photo-1568901346375-23c9450c58cd?w=800', 1, 'Bien cuit'),
  ('30000000-0000-4000-8000-000000000002', '10000000-0000-4000-8000-000000000112', '40000000-0000-4000-8000-000000000021', 'Citronnade fraîche', 4.000, null, 1, null),
  -- ③ total 32.500
  ('30000000-0000-4000-8000-000000000003', '10000000-0000-4000-8000-000000000106', '40000000-0000-4000-8000-000000000031', 'Makloub au thon', 9.500, null, 1, 'Sans harissa'),
  ('30000000-0000-4000-8000-000000000003', '10000000-0000-4000-8000-000000000106', '40000000-0000-4000-8000-000000000032', 'Makloub au thon', 9.500, null, 1, null),
  ('30000000-0000-4000-8000-000000000003', '10000000-0000-4000-8000-000000000109', '40000000-0000-4000-8000-000000000033', 'Escalope grillée', 14.500, null, 1, null),
  -- ④ total 11.000
  ('30000000-0000-4000-8000-000000000004', '10000000-0000-4000-8000-000000000101', '40000000-0000-4000-8000-000000000041', 'Brik à l''œuf', 4.500, null, 1, null),
  ('30000000-0000-4000-8000-000000000004', '10000000-0000-4000-8000-000000000102', '40000000-0000-4000-8000-000000000042', 'Salade méchouia', 6.500, null, 1, null),
  -- ⑤ panier : 2 briks
  ('30000000-0000-4000-8000-000000000005', '10000000-0000-4000-8000-000000000101', '40000000-0000-4000-8000-000000000051', 'Brik à l''œuf', 4.500, null, 2, null),
  -- ⑥ total 40.000
  ('30000000-0000-4000-8000-000000000006', '10000000-0000-4000-8000-000000000203', '40000000-0000-4000-8000-000000000061', 'Loup grillé', 28.000, null, 1, null),
  ('30000000-0000-4000-8000-000000000006', '10000000-0000-4000-8000-000000000201', '40000000-0000-4000-8000-000000000062', 'Salade de poulpe', 12.000, null, 1, null);

-- ---------------------------------------------------------------------------
-- 7. PAIEMENT, POINTS & REVENUS de la commande ① (38.000 TND)
--    (le trigger distribute_loyalty_points ne se déclenche que sur UPDATE de
--     statut ; la commande étant insérée déjà payée, on seed le ledger à la main)
-- ---------------------------------------------------------------------------
insert into payments (order_id, restaurant_id, client_id, provider, state, amount, provider_ref, created_at, settled_at) values
  ('30000000-0000-4000-8000-000000000001', 'd0000000-0000-4000-8000-000000000001', 'c0000000-0000-4000-8000-000000000001',
   'flouci', 'succeeded', 38.000, 'FL-2026-000381', now() - interval '2 hours 12 minutes', now() - interval '2 hours 10 minutes');

insert into points_transactions (profile_id, restaurant_id, order_id, type, points, label, created_at) values
  -- Nour : 4 % de ses 22.500 TND = 90 pts
  ('c0000000-0000-4000-8000-000000000001', 'd0000000-0000-4000-8000-000000000001', '30000000-0000-4000-8000-000000000001',
   'earned', 90, 'Points fidélité — Le Petit Tunis', now() - interval '2 hours 10 minutes'),
  -- Yassine : 2 % du total = 76 pts + un pourboire
  ('b0000000-0000-4000-8000-000000000001', 'd0000000-0000-4000-8000-000000000001', '30000000-0000-4000-8000-000000000001',
   'earned', 76, 'Commission service — table T2', now() - interval '2 hours 10 minutes'),
  ('b0000000-0000-4000-8000-000000000001', 'd0000000-0000-4000-8000-000000000001', '30000000-0000-4000-8000-000000000001',
   'tip', 500, 'Pourboire — Nour M.', now() - interval '2 hours 8 minutes'),
  -- Historique plus ancien pour peupler les écrans (solde Nour : 450+90-300 = 240)
  ('c0000000-0000-4000-8000-000000000001', 'd0000000-0000-4000-8000-000000000002', null,
   'earned', 450, 'Points fidélité — Dar El Bahr', now() - interval '9 days'),
  ('c0000000-0000-4000-8000-000000000001', null, null,
   'redeem', -300, 'Récompense — Café offert', now() - interval '4 days'),
  ('b0000000-0000-4000-8000-000000000001', 'd0000000-0000-4000-8000-000000000001', null,
   'earned', 1800, 'Commissions service — cumul juin', now() - interval '12 days'),
  ('b0000000-0000-4000-8000-000000000001', null, null,
   'conversion', -2000, 'Conversion 20 TND (commission 10 %)', now() - interval '6 days');

insert into platform_revenues (restaurant_id, order_id, kind, amount, created_at) values
  ('d0000000-0000-4000-8000-000000000001', '30000000-0000-4000-8000-000000000001', 'commission', 0.760, now() - interval '2 hours 10 minutes'),
  (null, null, 'tip_conversion', 2.000, now() - interval '6 days'); -- 10 % de la conversion de 20 TND de Yassine

-- ---------------------------------------------------------------------------
-- 8. NOTATIONS
-- ---------------------------------------------------------------------------
insert into ratings (restaurant_id, order_id, client_id, server_id, target, rating, comment, created_at) values
  ('d0000000-0000-4000-8000-000000000001', '30000000-0000-4000-8000-000000000001', 'c0000000-0000-4000-8000-000000000001',
   null, 'restaurant', 4.5, 'Couscous excellent, ambiance chaleureuse. Le QR code rend la commande super fluide !', now() - interval '2 hours'),
  ('d0000000-0000-4000-8000-000000000001', '30000000-0000-4000-8000-000000000001', 'c0000000-0000-4000-8000-000000000001',
   'b0000000-0000-4000-8000-000000000001', 'server', 5.0, 'Yassine a été rapide et très souriant. Service impeccable.', now() - interval '2 hours'),
  ('d0000000-0000-4000-8000-000000000002', null, 'c0000000-0000-4000-8000-000000000002',
   'b0000000-0000-4000-8000-000000000001', 'server', 4.0, 'Bon service, un peu d''attente en terrasse.', now() - interval '8 months'),
  ('d0000000-0000-4000-8000-000000000002', null, 'c0000000-0000-4000-8000-000000000003',
   null, 'restaurant', 4.5, 'Poisson très frais, vue magnifique sur la corniche.', now() - interval '20 days');

-- ---------------------------------------------------------------------------
-- 9. ABONNEMENTS & RÉCOMPENSES
-- ---------------------------------------------------------------------------
insert into subscriptions (restaurant_id, plan, status, price_tnd, current_period_start, current_period_end) values
  ('d0000000-0000-4000-8000-000000000001', 'pro',     'active',   149.000, current_date - 12, current_date + 18),
  ('d0000000-0000-4000-8000-000000000002', 'starter', 'trialing',  79.000, current_date - 5,  current_date + 25);

insert into rewards (restaurant_id, name, cost, image_url) values
  ('d0000000-0000-4000-8000-000000000001', 'Café offert',            300, 'https://images.unsplash.com/photo-1509042239860-f550ce710b93?w=600'),
  ('d0000000-0000-4000-8000-000000000001', 'Dessert au choix',       800, 'https://images.unsplash.com/photo-1551024601-bec78aea704b?w=600'),
  ('d0000000-0000-4000-8000-000000000001', 'Réduction 5 TND',        500, null),
  ('d0000000-0000-4000-8000-000000000002', 'Salade de poulpe offerte', 1200, 'https://images.unsplash.com/photo-1512621776951-a57141f2eefd?w=600'),
  (null,                                    'Pack Guesto -10 %',     1500, null);

-- ---------------------------------------------------------------------------
-- 9 bis. AVIS PAR PLAT (page produit App Client)
-- ---------------------------------------------------------------------------
insert into product_reviews (product_id, client_id, author_name, avatar_url, rating, comment, created_at) values
  ('10000000-0000-4000-8000-000000000104', 'c0000000-0000-4000-8000-000000000001', 'Nour M.',
   'https://images.unsplash.com/photo-1494790108377-be9c29b29330?w=200', 5.0,
   '« Le meilleur couscous de Tunis, l''agneau fond en bouche. »', now() - interval '2 days'),
  ('10000000-0000-4000-8000-000000000104', 'c0000000-0000-4000-8000-000000000002', 'Ahmed Z.',
   'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=200', 4.5,
   '« Portion généreuse, bouillon parfumé. Je recommande. »', now() - interval '5 days'),
  ('10000000-0000-4000-8000-000000000101', 'c0000000-0000-4000-8000-000000000003', 'Leïla H.',
   null, 5.0, '« Brik croustillant à souhait, œuf parfaitement coulant. »', now() - interval '3 days'),
  ('10000000-0000-4000-8000-000000000105', 'c0000000-0000-4000-8000-000000000002', 'Ahmed Z.',
   'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=200', 4.0,
   '« Bien relevée, comme à la maison. »', now() - interval '1 week'),
  ('10000000-0000-4000-8000-000000000202', 'c0000000-0000-4000-8000-000000000001', 'Nour M.',
   'https://images.unsplash.com/photo-1494790108377-be9c29b29330?w=200', 4.5,
   '« Fruits de mer ultra frais, sauce délicieuse. »', now() - interval '10 days');

-- ---------------------------------------------------------------------------
-- 10. CHAT & NOTIFICATIONS
-- ---------------------------------------------------------------------------
insert into chat_threads (id, restaurant_id, table_id, client_id, server_id, created_at) values
  ('60000000-0000-4000-8000-000000000001', 'd0000000-0000-4000-8000-000000000001', 'e0000000-0000-4000-8000-000000000102',
   'c0000000-0000-4000-8000-000000000001', 'b0000000-0000-4000-8000-000000000001', now() - interval '1 day');

insert into chat_messages (thread_id, sender_id, body, created_at, read_at) values
  ('60000000-0000-4000-8000-000000000001', 'c0000000-0000-4000-8000-000000000001',
   'Bonjour ! Est-il possible de réserver une table pour 4 ce soir vers 20h ?', now() - interval '1 day', now() - interval '23 hours'),
  ('60000000-0000-4000-8000-000000000001', 'b0000000-0000-4000-8000-000000000001',
   'Bonjour Nour, bien sûr ! Je vous ai réservé la table T2 en salle. À ce soir ✅', now() - interval '23 hours', now() - interval '22 hours'),
  ('60000000-0000-4000-8000-000000000001', 'c0000000-0000-4000-8000-000000000001',
   'Parfait, merci beaucoup !', now() - interval '22 hours', null);

insert into notifications (profile_id, kind, title, body, meta, is_read, created_at) values
  ('b0000000-0000-4000-8000-000000000001', 'order', 'Nouvelle commande — Table T1',
   '2 articles en attente de confirmation (11.000 TND).',
   '{"order_id":"30000000-0000-4000-8000-000000000004"}', false, now() - interval '2 minutes'),
  ('b0000000-0000-4000-8000-000000000001', 'tip', 'Pourboire reçu 🎉',
   'Nour M. vous a laissé 500 points (5.000 TND).',
   '{"order_id":"30000000-0000-4000-8000-000000000001"}', false, now() - interval '2 hours'),
  ('b0000000-0000-4000-8000-000000000003', 'invitation', 'Invitation d''équipe',
   'Le Petit Tunis vous invite à rejoindre son équipe (6 tables).',
   '{"link_id":"20000000-0000-4000-8000-000000000003"}', false, now() - interval '2 hours'),
  ('c0000000-0000-4000-8000-000000000001', 'system', '90 points crédités ✨',
   'Merci pour votre visite au Petit Tunis. Solde : 90 points.',
   '{"order_id":"30000000-0000-4000-8000-000000000001"}', true, now() - interval '2 hours'),
  ('a0000000-0000-4000-8000-000000000001', 'rating', 'Nouvelle note 4,5 ★',
   'Nour M. a noté Le Petit Tunis après sa commande.',
   '{"order_id":"30000000-0000-4000-8000-000000000001"}', false, now() - interval '2 hours');

-- ---------------------------------------------------------------------------
-- Vérification rapide
-- ---------------------------------------------------------------------------
-- select o.order_number, t.label, o.status, o.payment_status, o.total_amount
--   from orders o join tables t on t.id = o.table_id order by o.created_at;
-- select points_balance('c0000000-0000-4000-8000-000000000001'); -- Nour → 240
-- select points_balance('b0000000-0000-4000-8000-000000000001'); -- Yassine → 376
