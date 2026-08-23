-- =============================================================================
--  CANARI — VRAIES PHOTOS POUR TOUT LE MENU (100 produits sur 102)
-- =============================================================================
--  Généré par le pipeline multi-agents : chaque URL a été TÉLÉCHARGÉE puis
--  REGARDÉE avant d'être retenue (sujet noté en commentaire). Format portrait
--  téléphone 1080×1440, recadrage porté par l'URL (Unsplash/Pexels).
--
--  SEUL `image_url` change — ni nom, ni prix, ni description. Chaque UPDATE
--  cible l'id exact + le restaurant Canari : rejouable, sans effet ailleurs.
--  L'ancienne URL est en commentaire au-dessus de chaque UPDATE (retour
--  arrière : la recopier dans un UPDATE inverse).
--
--  Non trouvés (photo actuelle conservée) : Fruit Garden, Crêpe Pizza.
-- =============================================================================

-- ─── Sans catégorie ────────────────────────────────────────────────────────────

-- Café Crème Nestlé — cafés crème avec latte art
-- ancienne : https://jrbirsjowuktpvaympgr.supabase.co/storage/v1/object/public/product-media/f10a3a25-3e69-4092-ac78-cf2dfb290e2d/cafe-creme-nestle-photo-1786982310730-y51vgm.jpeg
update products set
  image_url = 'https://images.unsplash.com/photo-1529892485617-25f63cd7b1e9?w=1080&h=1440&fit=crop&q=80&auto=format'
where id = '92eb822a-ae22-4333-a033-73d5fa41c02b' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- Café Turque — café turc tasse traditionnelle
-- ancienne : https://jrbirsjowuktpvaympgr.supabase.co/storage/v1/object/public/product-media/f10a3a25-3e69-4092-ac78-cf2dfb290e2d/cafe-turque-photo-1786982481949-unlr20.jpg
update products set
  image_url = 'https://images.unsplash.com/photo-1695593217066-1e663f8524db?w=1080&h=1440&fit=crop&q=80&auto=format'
where id = '492132ca-62a3-40a8-b3a6-9452e9ebcccc' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- ─── Baguette farcie ─────────────────────────────────────────────

-- Classique (sauces au choix, escalope, jambon, champignon, mozzarella artisanale) — baguette garnie charcuterie fromage
-- ancienne : https://jrbirsjowuktpvaympgr.supabase.co/storage/v1/object/public/product-media/f10a3a25-3e69-4092-ac78-cf2dfb290e2d/classique-sauces-au-choix-escalope-jambon-champignon-mozzarella-artisanale-photo-1787039462347-0yxoia.jpg
update products set
  image_url = 'https://images.unsplash.com/photo-1550507992-eb63ffee0847?w=1080&h=1440&fit=crop&q=80&auto=format'
where id = '028f2ed6-fc59-4ad4-a60f-1aa195805f7f' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- Mexicaine (sauces au choix, légumes grillés, champignon, escalope, mozzarella artisanale) — pain gratiné légumes fromage filant
-- ancienne : https://jrbirsjowuktpvaympgr.supabase.co/storage/v1/object/public/product-media/f10a3a25-3e69-4092-ac78-cf2dfb290e2d/mexicaine-sauces-au-choix-legumes-grilles-champignon-escalope-mozzarella-artisanale-photo-1787039485517-iafw26.jpg
update products set
  image_url = 'https://images.unsplash.com/photo-1670843633381-46d78a3fb6a0?w=1080&h=1440&fit=crop&q=80&auto=format'
where id = '84d82fd2-8e23-4b43-9616-a5043914c984' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- À la crème (sauce blanche, escalope marinée, oignons caramélisés, mozzarella artisanale) — baguettes gratinées fromage blanc fondu
-- ancienne : https://jrbirsjowuktpvaympgr.supabase.co/storage/v1/object/public/product-media/f10a3a25-3e69-4092-ac78-cf2dfb290e2d/a-la-creme-sauce-blanche-escalope-marinee-oignons-caramelises-mozzarella-artisanale-photo-1787039516028-ebzvwv.jpg
update products set
  image_url = 'https://images.unsplash.com/photo-1676976197041-2824f74e42d6?w=1080&h=1440&fit=crop&q=80&auto=format'
where id = '6e074d23-a158-4086-a42d-d184f7e87721' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- ─── Crêpes ──────────────────────────────────────────────────────

-- Crêpe Chikina — crêpe poulet effiloché sauce blanche
-- ancienne : https://jrbirsjowuktpvaympgr.supabase.co/storage/v1/object/public/product-media/f10a3a25-3e69-4092-ac78-cf2dfb290e2d/crepe-chikina-fromage-escalope-marinee-oignons-caramelises-sauce-blanche-photo-1787039908175-xo9wnt.jpg
update products set
  image_url = 'https://images.pexels.com/photos/13870876/pexels-photo-13870876.jpeg?auto=compress&cs=tinysrgb&fit=crop&w=1080&h=1440'
where id = 'cc5b2031-9ea6-465e-a730-13fb39275925' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- Crêpe Jambon — crêpe jambon fromage fondu
-- ancienne : https://jrbirsjowuktpvaympgr.supabase.co/storage/v1/object/public/product-media/f10a3a25-3e69-4092-ac78-cf2dfb290e2d/crepe-jambon-sauce-bechamel-jambon-fromage-laitue-tomate-photo-1787039874080-l10obe.jpg
update products set
  image_url = 'https://images.pexels.com/photos/11094175/pexels-photo-11094175.jpeg?auto=compress&cs=tinysrgb&fit=crop&w=1080&h=1440'
where id = 'c6020759-382d-46fb-a297-55ee6f1a65ac' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- Crêpe Lasagne — crêpes roulées farcies viande
-- ancienne : https://jrbirsjowuktpvaympgr.supabase.co/storage/v1/object/public/product-media/f10a3a25-3e69-4092-ac78-cf2dfb290e2d/crepe-lasagne-fromage-viande-hachee-sauce-bechamel-sauce-rouge-photo-1787039824117-n5e99p.jpg
update products set
  image_url = 'https://images.unsplash.com/photo-1771268494481-cc301a1b7505?w=1080&h=1440&fit=crop&q=80&auto=format'
where id = '4c9ca364-0e1e-46aa-9420-9b74c65aff57' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- Crêpe Tunisienne — galette carrée œuf au plat
-- ancienne : https://jrbirsjowuktpvaympgr.supabase.co/storage/v1/object/public/product-media/f10a3a25-3e69-4092-ac78-cf2dfb290e2d/crepe-tunisienne-fromage-thon-uf-harissa-photo-1787039846523-78nr35.jpg
update products set
  image_url = 'https://images.unsplash.com/photo-1645676456446-79c5a8aa9451?w=1080&h=1440&fit=crop&q=80&auto=format'
where id = '2f442b16-c626-4b68-95af-f2d7cf82da64' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- ─── Crêpes Sucrées ──────────────────────────────────────────────

-- Crêpe Chocolat — crêpe sauce chocolat chantilly
-- ancienne : https://jrbirsjowuktpvaympgr.supabase.co/storage/v1/object/public/product-media/f10a3a25-3e69-4092-ac78-cf2dfb290e2d/crepe-chocolat-photo-1787039954929-hxbrjj.jpg
update products set
  image_url = 'https://images.unsplash.com/photo-1565087170449-fa23854a6100?w=1080&h=1440&fit=crop&q=80&auto=format'
where id = '2424f69c-d723-4a17-9e75-d76c4469d4bf' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- Crêpe Chocolat Dubai (pistache, kunafa, chocolat noisette, pâte pistache) — dessert pistache kunafa nappé chocolat
-- ancienne : https://jrbirsjowuktpvaympgr.supabase.co/storage/v1/object/public/product-media/f10a3a25-3e69-4092-ac78-cf2dfb290e2d/crepe-chocolat-dubai-pistache-kunafa-chocolat-noisette-pate-pistache-photo-1787040091468-vg3jo8.jpg
update products set
  image_url = 'https://images.pexels.com/photos/38975573/pexels-photo-38975573.jpeg?auto=compress&cs=tinysrgb&fit=crop&w=1080&h=1440'
where id = '02327491-46e0-4fb3-af90-5d38051bfb73' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- Crêpe Ferrero Rocher (chocolat Ferrero, noisette concassée, pâte noisette) — crêpe pâte choco-noisette et noisettes
-- ancienne : https://jrbirsjowuktpvaympgr.supabase.co/storage/v1/object/public/product-media/f10a3a25-3e69-4092-ac78-cf2dfb290e2d/crepe-ferrero-rocher-chocolat-ferrero-noisette-concassee-pate-noisette-photo-1787040112881-864js7.jpg
update products set
  image_url = 'https://images.pexels.com/photos/11136513/pexels-photo-11136513.jpeg?auto=compress&cs=tinysrgb&fit=crop&w=1080&h=1440'
where id = 'b3230635-47fd-4688-9d1d-5cc9e679234f' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- Crêpe Nutella — crêpe pliée cordon de Nutella
-- ancienne : https://jrbirsjowuktpvaympgr.supabase.co/storage/v1/object/public/product-media/f10a3a25-3e69-4092-ac78-cf2dfb290e2d/crepe-nutella-photo-1787040010344-lfglfy.jpg
update products set
  image_url = 'https://images.unsplash.com/photo-1515467837915-15c4777ba46a?w=1080&h=1440&fit=crop&q=80&auto=format'
where id = '0231d0d5-1f66-4db1-9816-380fdf867de9' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- Crêpe Nutella Banane — crêpes Nutella bananes fraises
-- ancienne : https://jrbirsjowuktpvaympgr.supabase.co/storage/v1/object/public/product-media/f10a3a25-3e69-4092-ac78-cf2dfb290e2d/crepe-nutella-banane-photo-1787040037126-g5mosf.jpg
update products set
  image_url = 'https://images.pexels.com/photos/3225499/pexels-photo-3225499.jpeg?auto=compress&cs=tinysrgb&fit=crop&w=1080&h=1440'
where id = '4816985f-e615-4045-b22f-83c7da9902e5' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- Crêpe Nutella Banane Amandes — crêpe banane caramélisée amandes
-- ancienne : https://jrbirsjowuktpvaympgr.supabase.co/storage/v1/object/public/product-media/f10a3a25-3e69-4092-ac78-cf2dfb290e2d/crepe-nutella-banane-amandes-photo-1787040065536-h38z1i.jpg
update products set
  image_url = 'https://images.unsplash.com/photo-1760533535532-61698e2cffd3?w=1080&h=1440&fit=crop&q=80&auto=format'
where id = '601cf62e-38fa-405a-922a-462ed910eb1d' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- Crêpe Pistache (Nutella, crème pistache, pistaches concassées, crème mousseline) — roulés pistache concassée fraise
-- ancienne : https://jrbirsjowuktpvaympgr.supabase.co/storage/v1/object/public/product-media/f10a3a25-3e69-4092-ac78-cf2dfb290e2d/crepe-pistache-nutella-creme-pistache-pistaches-concassees-creme-mousseline-photo-1787040139653-yfik5m.jpg
update products set
  image_url = 'https://images.pexels.com/photos/6262157/pexels-photo-6262157.jpeg?auto=compress&cs=tinysrgb&fit=crop&w=1080&h=1440'
where id = '14971e8e-bca9-4443-84b1-6096fc949190' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- Crêpe Whity (Crunchy) (chocolat blanc, crème crunchy, noisette) — crêpe crème blanche perles chocolat blanc
-- ancienne : https://jrbirsjowuktpvaympgr.supabase.co/storage/v1/object/public/product-media/f10a3a25-3e69-4092-ac78-cf2dfb290e2d/crepe-whity-crunchy-chocolat-blanc-creme-crunchy-noisette-photo-1787040165818-iea3sn.jpg
update products set
  image_url = 'https://images.pexels.com/photos/32275020/pexels-photo-32275020.jpeg?auto=compress&cs=tinysrgb&fit=crop&w=1080&h=1440'
where id = 'd0113c4e-7e2d-4781-b287-a8d8d9e33e03' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- ─── Desserts ────────────────────────────────────────────────────

-- Cheesecake — part de cheesecake fruits rouges
-- ancienne : https://jrbirsjowuktpvaympgr.supabase.co/storage/v1/object/public/product-media/f10a3a25-3e69-4092-ac78-cf2dfb290e2d/cheesecake-photo-1787040459535-550zf6.jpg
update products set
  image_url = 'https://images.unsplash.com/photo-1524351199678-941a58a3df50?w=1080&h=1440&fit=crop&q=80&auto=format'
where id = '2e6f0392-0d47-47fc-92fc-c820a5d5e41b' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- Chicha Normal (pomme, sheikh money, love, menthe…) — narguilé fumant sur table lounge
-- ancienne : https://jrbirsjowuktpvaympgr.supabase.co/storage/v1/object/public/product-media/f10a3a25-3e69-4092-ac78-cf2dfb290e2d/chicha-normal-pomme-sheikh-money-love-menthe-photo-1787040535229-g03eev.jpg
update products set
  image_url = 'https://images.unsplash.com/photo-1635547821500-77542481940c?w=1080&h=1440&fit=crop&q=80&auto=format'
where id = '5d89bd6a-a9df-4a1e-b76f-54dd709f3946' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- Chicha Turque — narguilé traditionnel doré fond rouge
-- ancienne : https://jrbirsjowuktpvaympgr.supabase.co/storage/v1/object/public/product-media/f10a3a25-3e69-4092-ac78-cf2dfb290e2d/chicha-turque-photo-1787040567770-hqnbml.jpg
update products set
  image_url = 'https://images.unsplash.com/photo-1574238752695-675b86d49267?w=1080&h=1440&fit=crop&q=80&auto=format'
where id = 'd67da334-066b-428a-a66b-3d9e75657032' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- Fondant au chocolat — fondant chocolat coeur coulant
-- ancienne : https://jrbirsjowuktpvaympgr.supabase.co/storage/v1/object/public/product-media/f10a3a25-3e69-4092-ac78-cf2dfb290e2d/fondant-au-chocolat-photo-1787040510518-uegp94.jpg
update products set
  image_url = 'https://images.unsplash.com/photo-1617305855058-336d24456869?w=1080&h=1440&fit=crop&q=80&auto=format'
where id = 'a22e28a5-f16e-4326-8b8f-396c7f489168' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- San Sebastian — cheesecake basque brûlé tranché
-- ancienne : https://jrbirsjowuktpvaympgr.supabase.co/storage/v1/object/public/product-media/f10a3a25-3e69-4092-ac78-cf2dfb290e2d/san-sebastian-photo-1787040484521-0uvvc8.jpg
update products set
  image_url = 'https://images.unsplash.com/photo-1638519651608-412009302a02?w=1080&h=1440&fit=crop&q=80&auto=format'
where id = '0b0062b0-fcb3-44ab-ba82-4458de6dead9' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- Tiramisu — part de tiramisu au cacao
-- ancienne : https://jrbirsjowuktpvaympgr.supabase.co/storage/v1/object/public/product-media/f10a3a25-3e69-4092-ac78-cf2dfb290e2d/tiramisu-photo-1787040429980-h9ph98.jpg
update products set
  image_url = 'https://images.unsplash.com/photo-1571877227200-a0d98ea607e9?w=1080&h=1440&fit=crop&q=80&auto=format'
where id = 'fc9f868e-4d43-4420-a407-21c2af819ed2' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- ─── Douceurs & Glaces ───────────────────────────────────────────

-- Banana Split — banana split chantilly cerise
-- ancienne : https://jrbirsjowuktpvaympgr.supabase.co/storage/v1/object/public/product-media/f10a3a25-3e69-4092-ac78-cf2dfb290e2d/banana-split-photo-1787038504874-3r21zs.jpg
update products set
  image_url = 'https://images.unsplash.com/photo-1657225953401-5f95007fc8e0?w=1080&h=1440&fit=crop&q=80&auto=format'
where id = 'f8eed046-3b09-4b08-bc86-1c385ab39e4d' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- Jwejem (fruits de saison, fruits secs, miel bio, yaourt crème chantilly) — salade de fruits au yaourt
-- ancienne : https://jrbirsjowuktpvaympgr.supabase.co/storage/v1/object/public/product-media/f10a3a25-3e69-4092-ac78-cf2dfb290e2d/jwejem-fruits-de-saison-fruits-secs-miel-bio-yaourt-creme-chantilly-photo-1787038469062-q3qey0.jpg
update products set
  image_url = 'https://images.unsplash.com/photo-1697615206035-31406935fd20?w=1080&h=1440&fit=crop&q=80&auto=format'
where id = '21e3aaa0-3150-4c20-9134-808b9a118161' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- ─── Frappucino ──────────────────────────────────────────────────

-- Chocolat noisette — milkshake chocolat avec chantilly
-- ancienne : https://jrbirsjowuktpvaympgr.supabase.co/storage/v1/object/public/product-media/f10a3a25-3e69-4092-ac78-cf2dfb290e2d/chocolat-noisette-photo-1787037591779-id1zkw.jpg
update products set
  image_url = 'https://images.unsplash.com/photo-1553787499-6f9133860278?w=1080&h=1440&fit=crop&q=80&auto=format'
where id = '7181460b-1cf4-4982-b472-75401569daab' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- Classic — frappuccino caramel chantilly
-- ancienne : https://jrbirsjowuktpvaympgr.supabase.co/storage/v1/object/public/product-media/f10a3a25-3e69-4092-ac78-cf2dfb290e2d/classic-photo-1787037559328-mco3wm.jpg
update products set
  image_url = 'https://images.unsplash.com/photo-1637178035222-a08f2d4dd1a3?w=1080&h=1440&fit=crop&q=80&auto=format'
where id = 'ded0d9e5-542b-4954-a131-002c3615d29e' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- Nutella — frappé chocolat chantilly gaufrette
-- ancienne : https://jrbirsjowuktpvaympgr.supabase.co/storage/v1/object/public/product-media/f10a3a25-3e69-4092-ac78-cf2dfb290e2d/nutella-photo-1787037621279-bm1r33.jpg
update products set
  image_url = 'https://images.unsplash.com/photo-1726039468346-2f3e0f1f5b52?w=1080&h=1440&fit=crop&q=80&auto=format'
where id = '406add81-d3b9-41f4-a3d0-ab9dee19c5f7' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- Oréo — frappé Oreo biscuit dessus
-- ancienne : https://jrbirsjowuktpvaympgr.supabase.co/storage/v1/object/public/product-media/f10a3a25-3e69-4092-ac78-cf2dfb290e2d/oreo-photo-1787037679187-azjdq3.jpg
update products set
  image_url = 'https://images.unsplash.com/photo-1572490122747-3968b75cc699?w=1080&h=1440&fit=crop&q=80&auto=format'
where id = 'e5958aff-3668-4b96-9d56-bd48eb7ce932' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- Spéculoos — milkshake spéculoos biscuit Lotus
-- ancienne : https://jrbirsjowuktpvaympgr.supabase.co/storage/v1/object/public/product-media/f10a3a25-3e69-4092-ac78-cf2dfb290e2d/speculoos-photo-1787037649019-33ks5l.jpg
update products set
  image_url = 'https://images.unsplash.com/photo-1633966094251-8e656bc6300d?w=1080&h=1440&fit=crop&q=80&auto=format'
where id = '8e07f208-ed78-4f0a-ba33-8e21690b0224' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- ─── Gaufres ─────────────────────────────────────────────────────

-- Gaufre Jambon (laitue, jambon, fromage, tomate, harissa) — gaufre garnie jambon fromage crudités
-- ancienne : https://jrbirsjowuktpvaympgr.supabase.co/storage/v1/object/public/product-media/f10a3a25-3e69-4092-ac78-cf2dfb290e2d/gaufre-jambon-laitue-jambon-fromage-tomate-harissa-photo-1787040200877-40e7y6.jpg
update products set
  image_url = 'https://images.pexels.com/photos/31823002/pexels-photo-31823002.jpeg?auto=compress&cs=tinysrgb&fit=crop&w=1080&h=1440'
where id = '56872f16-6ffa-4e40-b6e9-c2080f25c4ae' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- Gaufre Thon Fromage — gaufre salée garnie fromage fondu
-- ancienne : https://jrbirsjowuktpvaympgr.supabase.co/storage/v1/object/public/product-media/f10a3a25-3e69-4092-ac78-cf2dfb290e2d/gaufre-thon-fromage-photo-1787040227554-94s1wy.jpg
update products set
  image_url = 'https://images.pexels.com/photos/31822989/pexels-photo-31822989.jpeg?auto=compress&cs=tinysrgb&fit=crop&w=1080&h=1440'
where id = '372998ea-91ab-4964-87bb-82a01d7180a2' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- ─── Gaufres Sucrées ─────────────────────────────────────────────

-- Gaufre Glacée — gaufre boule glace vanille chocolat
-- ancienne : https://jrbirsjowuktpvaympgr.supabase.co/storage/v1/object/public/product-media/f10a3a25-3e69-4092-ac78-cf2dfb290e2d/gaufre-glacee-boule-de-glace-vanille-chocolat-noisette-caramel-noisettes-concassees-photo-1787040321747-3jm2uh.jpg
update products set
  image_url = 'https://images.unsplash.com/photo-1562513872-634b8fae6dbe?w=1080&h=1440&fit=crop&q=80&auto=format'
where id = '08495142-57aa-46a8-949b-8b7ee578f329' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- Gaufre Oreo — gaufre nappée chocolat noir crème
-- ancienne : https://jrbirsjowuktpvaympgr.supabase.co/storage/v1/object/public/product-media/f10a3a25-3e69-4092-ac78-cf2dfb290e2d/gaufre-oreo-nutella-biscuit-oreo-chocolat-blanc-photo-1787040259344-64igsk.jpg
update products set
  image_url = 'https://images.unsplash.com/photo-1721078917681-40f74d16d7b7?w=1080&h=1440&fit=crop&q=80&auto=format'
where id = 'b27d0b62-1b4d-41f6-88d2-32050a170258' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- Gaufre Snickers — gaufre caramel chocolat avec glace
-- ancienne : https://jrbirsjowuktpvaympgr.supabase.co/storage/v1/object/public/product-media/f10a3a25-3e69-4092-ac78-cf2dfb290e2d/gaufre-snickers-pate-snickers-chocolat-snickers-cacahuete-caramel-photo-1787040293476-j4l152.jpg
update products set
  image_url = 'https://images.unsplash.com/photo-1634215751955-5bdb12db6c0c?w=1080&h=1440&fit=crop&q=80&auto=format'
where id = '00191d57-c074-45af-95b6-53a630a493d9' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- ─── Glace ───────────────────────────────────────────────────────

-- 2 boules — deux boules de glace en coupe
-- ancienne : https://jrbirsjowuktpvaympgr.supabase.co/storage/v1/object/public/product-media/f10a3a25-3e69-4092-ac78-cf2dfb290e2d/2-boules-photo-1787038590419-n24jk0.jpg
update products set
  image_url = 'https://images.unsplash.com/photo-1597249536924-b226b1a1259d?w=1080&h=1440&fit=crop&q=80&auto=format'
where id = '25e9f2f7-1c34-439f-aa97-6e04f0e7f124' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- 3 boules — trois boules de glace chocolat
-- ancienne : https://jrbirsjowuktpvaympgr.supabase.co/storage/v1/object/public/product-media/f10a3a25-3e69-4092-ac78-cf2dfb290e2d/3-boules-photo-1787038613329-9hf8aa.jpg
update products set
  image_url = 'https://images.unsplash.com/photo-1636696301991-3e176a6b77dc?w=1080&h=1440&fit=crop&q=80&auto=format'
where id = '517d10e7-dae5-4b2c-890d-346702c3c517' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- ─── Glace à l'italienne ─────────────────────────────────────────

-- 1 boule — une boule de glace en bol
-- ancienne : https://jrbirsjowuktpvaympgr.supabase.co/storage/v1/object/public/product-media/f10a3a25-3e69-4092-ac78-cf2dfb290e2d/1-boule-photo-1787038643050-f8vgq0.jpg
update products set
  image_url = 'https://images.unsplash.com/photo-1588195539297-f0b4efdb5472?w=1080&h=1440&fit=crop&q=80&auto=format'
where id = '3bbd61ec-eda4-4573-8eb4-c359335e80f6' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- 2 boules — deux boules glace coupe verre
-- ancienne : https://jrbirsjowuktpvaympgr.supabase.co/storage/v1/object/public/product-media/f10a3a25-3e69-4092-ac78-cf2dfb290e2d/2-boules-photo-1787038670067-iuimjh.jpg
update products set
  image_url = 'https://images.unsplash.com/photo-1597249536924-b226b1a1259d?w=1080&h=1440&fit=crop&q=80&auto=format'
where id = 'ce7d67bb-6a40-4740-a992-dd17db94a585' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- 3 boules — trois boules glace chocolat bol
-- ancienne : https://jrbirsjowuktpvaympgr.supabase.co/storage/v1/object/public/product-media/f10a3a25-3e69-4092-ac78-cf2dfb290e2d/3-boules-photo-1787038697497-z1iiyi.jpg
update products set
  image_url = 'https://images.unsplash.com/photo-1636696301991-3e176a6b77dc?w=1080&h=1440&fit=crop&q=80&auto=format'
where id = '3e3e67ab-80b4-4118-86e0-4b033d30ff55' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- ─── Hamburger ───────────────────────────────────────────────────

-- Cheese-me Burger — double cheeseburger sauce fromage fondante
-- ancienne : https://jrbirsjowuktpvaympgr.supabase.co/storage/v1/object/public/product-media/f10a3a25-3e69-4092-ac78-cf2dfb290e2d/cheese-me-burger-steak-de-b-uf-sauce-fromage-sauce-burger-cheddar-emental-gruyere-laitue-tomate-oignons-caramelises-creme-parmesan-frites-photo-1787038778608-cb8bfi.jpg
update products set
  image_url = 'https://images.unsplash.com/photo-1607013251379-e6eecfffe234?w=1080&h=1440&fit=crop&q=80&auto=format'
where id = '391915f4-47c8-49ea-b64d-1a8ad33719ec' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- Chicken Burger — burger poulet pané croustillant
-- ancienne : https://jrbirsjowuktpvaympgr.supabase.co/storage/v1/object/public/product-media/f10a3a25-3e69-4092-ac78-cf2dfb290e2d/chicken-burger-escalope-de-poulet-panne-sauce-burger-sauce-fromage-ketchup-frites-photo-1787038721981-22kzgc.jpg
update products set
  image_url = 'https://images.unsplash.com/photo-1703219342329-fce8488cf443?w=1080&h=1440&fit=crop&q=80&auto=format'
where id = '69ed062b-946f-4784-907f-712bd0f46b33' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- Steak Burger — burger bœuf tomate laitue frites
-- ancienne : https://jrbirsjowuktpvaympgr.supabase.co/storage/v1/object/public/product-media/f10a3a25-3e69-4092-ac78-cf2dfb290e2d/steak-burger-steak-de-b-uf-sauce-fromage-ketchup-sauce-burger-tomate-laitue-frites-photo-1787038746546-scz9n8.jpg
update products set
  image_url = 'https://images.unsplash.com/photo-1594212699903-ec8a3eca50f5?w=1080&h=1440&fit=crop&q=80&auto=format'
where id = '9b4c08d8-ca7b-4f46-9a96-4bf06e8c5e2f' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- ─── Iced Coffee Latte ───────────────────────────────────────────

-- Café liégeois — café glacé chantilly paille
-- ancienne : https://jrbirsjowuktpvaympgr.supabase.co/storage/v1/object/public/product-media/f10a3a25-3e69-4092-ac78-cf2dfb290e2d/cafe-liegeois-photo-1787037754591-h9xn4k.jpg
update products set
  image_url = 'https://images.unsplash.com/photo-1719953107038-da34352e407e?w=1080&h=1440&fit=crop&q=80&auto=format'
where id = 'e87ea88e-26bf-4016-b1d8-407132a958dc' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- Iced coffee latte — latte glacé en verre
-- ancienne : https://jrbirsjowuktpvaympgr.supabase.co/storage/v1/object/public/product-media/f10a3a25-3e69-4092-ac78-cf2dfb290e2d/iced-coffee-latte-photo-1787037727775-3r6ks4.jpg
update products set
  image_url = 'https://images.unsplash.com/photo-1517701550927-30cf4ba1dba5?w=1080&h=1440&fit=crop&q=80&auto=format'
where id = '1450d01e-89aa-4993-84fd-3bf42edc173e' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- ─── Les Boissons Chaudes ────────────────────────────────────────

-- Café Express — expresso crema tasse blanche
-- ancienne : https://jrbirsjowuktpvaympgr.supabase.co/storage/v1/object/public/product-media/f10a3a25-3e69-4092-ac78-cf2dfb290e2d/cafe-express-photo-1786981097365-0vu5ss.jpg
update products set
  image_url = 'https://images.unsplash.com/photo-1510591509098-f4fdc6d0ff04?w=1080&h=1440&fit=crop&q=80&auto=format'
where id = '0f11f92a-d2df-4094-ba24-ef2fb3d1d92d' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- Café Express Lavazza — expresso en verre sur soucoupe
-- ancienne : https://jrbirsjowuktpvaympgr.supabase.co/storage/v1/object/public/product-media/f10a3a25-3e69-4092-ac78-cf2dfb290e2d/cafe-express-lavazza-photo-1786981256244-3kd7yh.jpeg
update products set
  image_url = 'https://images.unsplash.com/photo-1610889556528-9a770e32642f?w=1080&h=1440&fit=crop&q=80&auto=format'
where id = '0bdc09d9-5232-4421-85d5-60a4720bc6e9' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- Café au chocolat — moka chaud chocolaté en mug
-- ancienne : https://jrbirsjowuktpvaympgr.supabase.co/storage/v1/object/public/product-media/f10a3a25-3e69-4092-ac78-cf2dfb290e2d/cafe-au-chocolat-photo-1786982403834-ohlimp.jpg
update products set
  image_url = 'https://images.unsplash.com/photo-1618576230663-9714aecfb99a?w=1080&h=1440&fit=crop&q=80&auto=format'
where id = 'fe153542-09d8-4f2b-9a0f-1dbdb8713ecf' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- Cappuccino — cappuccino avec latte art
-- ancienne : https://jrbirsjowuktpvaympgr.supabase.co/storage/v1/object/public/product-media/f10a3a25-3e69-4092-ac78-cf2dfb290e2d/cappuccino-photo-1786982611294-epnzt8.jpg
update products set
  image_url = 'https://images.unsplash.com/photo-1572442388796-11668a67e53d?w=1080&h=1440&fit=crop&q=80&auto=format'
where id = '2a46575f-82d8-4c88-b14d-6400846b4d34' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- Capucin — petit verre café mousse lait
-- ancienne : https://jrbirsjowuktpvaympgr.supabase.co/storage/v1/object/public/product-media/f10a3a25-3e69-4092-ac78-cf2dfb290e2d/capucin-photo-1786981317292-wehg78.jpg
update products set
  image_url = 'https://images.unsplash.com/photo-1647670869056-858f74e5403a?w=1080&h=1440&fit=crop&q=80&auto=format'
where id = '85ce7701-1ac8-4528-bbaf-13df99dd7b27' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- Chocolat Chaud — chocolat chaud versé en tasse
-- ancienne : https://jrbirsjowuktpvaympgr.supabase.co/storage/v1/object/public/product-media/f10a3a25-3e69-4092-ac78-cf2dfb290e2d/chocolat-chaud-photo-1786982751856-25oxiq.avif
update products set
  image_url = 'https://images.unsplash.com/photo-1542990253-0d0f5be5f0ed?w=1080&h=1440&fit=crop&q=80&auto=format'
where id = '9efe0679-70fa-472e-a839-6f759c73a960' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- Thé aux fruits secs (Baklawa) — thé fumant et douceurs amandes
-- ancienne : https://jrbirsjowuktpvaympgr.supabase.co/storage/v1/object/public/product-media/f10a3a25-3e69-4092-ac78-cf2dfb290e2d/the-aux-fruits-secs-baklawa-photo-1786983321482-n3w3rj.jpg
update products set
  image_url = 'https://images.unsplash.com/photo-1608133988679-554453a5a3cc?w=1080&h=1440&fit=crop&q=80&auto=format'
where id = 'e819b81f-df0d-43fe-b2d9-1e4edfe11bb3' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- Thé infusion — infusion avec herbes séchées
-- ancienne : https://jrbirsjowuktpvaympgr.supabase.co/storage/v1/object/public/product-media/f10a3a25-3e69-4092-ac78-cf2dfb290e2d/the-infusion-photo-1786983426031-1cm120.jpeg
update products set
  image_url = 'https://images.unsplash.com/photo-1571934811356-5cc061b6821f?w=1080&h=1440&fit=crop&q=80&auto=format'
where id = '3d4284ab-7052-4923-9e69-923a1d371fd6' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- Thé vert aux amandes — verre de thé et amandes
-- ancienne : https://jrbirsjowuktpvaympgr.supabase.co/storage/v1/object/public/product-media/f10a3a25-3e69-4092-ac78-cf2dfb290e2d/the-vert-aux-amandes-photo-1786982988972-jswo2a.jpg
update products set
  image_url = 'https://images.unsplash.com/photo-1571756681237-bec114be6320?w=1080&h=1440&fit=crop&q=80&auto=format'
where id = '06f68d9d-a047-4aae-a051-03f33c7a6815' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- Thé vert aux pignons — verre thé vert menthe maghrébin
-- ancienne : https://jrbirsjowuktpvaympgr.supabase.co/storage/v1/object/public/product-media/f10a3a25-3e69-4092-ac78-cf2dfb290e2d/the-vert-aux-pignons-photo-1786983155516-hc0n0v.jpg
update products set
  image_url = 'https://images.pexels.com/photos/10805330/pexels-photo-10805330.jpeg?auto=compress&cs=tinysrgb&fit=crop&w=1080&h=1440'
where id = '7319650a-e623-41b9-89bd-926fd3951e15' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- Thé vert à la menthe — thé menthe versé en verres
-- ancienne : https://jrbirsjowuktpvaympgr.supabase.co/storage/v1/object/public/product-media/f10a3a25-3e69-4092-ac78-cf2dfb290e2d/the-vert-a-la-menthe-photo-1786982879317-ke3k69.jpg
update products set
  image_url = 'https://images.unsplash.com/photo-1591299089616-c9604047b1a6?w=1080&h=1440&fit=crop&q=80&auto=format'
where id = 'feeef2ac-8c24-4dc6-818c-891c9a614f58' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- ─── Les Boissons Fraiches ───────────────────────────────────────

-- Boissons énergitique — canette de boisson énergisante
-- ancienne : https://jrbirsjowuktpvaympgr.supabase.co/storage/v1/object/public/product-media/f10a3a25-3e69-4092-ac78-cf2dfb290e2d/boissons-energitique-photo-1787037492515-dm654q.jpg
update products set
  image_url = 'https://images.unsplash.com/photo-1560689189-65b6ed6228e7?w=1080&h=1440&fit=crop&q=80&auto=format'
where id = '2462046a-194c-48a4-983a-595fa5382f6a' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- Eau Gazéifiée — bouteilles vertes eau pétillante
-- ancienne : https://jrbirsjowuktpvaympgr.supabase.co/storage/v1/object/public/product-media/f10a3a25-3e69-4092-ac78-cf2dfb290e2d/eau-gazeifiee-photo-1787037460745-8o32a8.jpg
update products set
  image_url = 'https://images.unsplash.com/photo-1616118134296-63970235de49?w=1080&h=1440&fit=crop&q=80&auto=format'
where id = '5941bee8-10d6-419e-8461-ddc68b19751a' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- Eau Minerale 0.5L — petite bouteille d'eau bouchon bleu
-- ancienne : https://jrbirsjowuktpvaympgr.supabase.co/storage/v1/object/public/product-media/f10a3a25-3e69-4092-ac78-cf2dfb290e2d/produit-photo-1787036702314-4g7ueb.jpeg
update products set
  image_url = 'https://images.unsplash.com/photo-1616118132534-381148898bb4?w=1080&h=1440&fit=crop&q=80&auto=format'
where id = 'a43d9550-8ce5-4917-acbe-6c345afcabd1' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- Eau Minerale 1L — bouteille d'eau plastique transparente
-- ancienne : https://jrbirsjowuktpvaympgr.supabase.co/storage/v1/object/public/product-media/f10a3a25-3e69-4092-ac78-cf2dfb290e2d/eau-minerale-1l-photo-1787036901378-g0fz4p.jpg
update products set
  image_url = 'https://images.unsplash.com/photo-1523362628745-0c100150b504?w=1080&h=1440&fit=crop&q=80&auto=format'
where id = 'c96d1c7e-2ff4-4d3e-854f-c4a5d813c56c' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- soda — verre de soda déjà vérifié
-- ancienne : https://jrbirsjowuktpvaympgr.supabase.co/storage/v1/object/public/product-media/f10a3a25-3e69-4092-ac78-cf2dfb290e2d/soda-photo-1787036517041-qka6px.jpeg
update products set
  image_url = 'https://images.unsplash.com/photo-1554866585-cd94860890b7?w=1080&h=1440&fit=crop&q=80&auto=format'
where id = 'd7777b3c-5d36-45a6-bac4-d506d67460df' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- ─── Les Fraicheurs ──────────────────────────────────────────────

-- Banamoon — smoothie banane crémeux, grand verre
-- ancienne : https://jrbirsjowuktpvaympgr.supabase.co/storage/v1/object/public/product-media/f10a3a25-3e69-4092-ac78-cf2dfb290e2d/banamoon-photo-1786984154753-j23153.jpeg
update products set
  image_url = 'https://images.unsplash.com/photo-1685967836529-b0e8d6938227?w=1080&h=1440&fit=crop&q=80&auto=format'
where id = 'cb9aedd2-c399-4200-8a6f-250c8a85cef2' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- Citronnade — verre citronnade, tranches citron
-- ancienne : https://jrbirsjowuktpvaympgr.supabase.co/storage/v1/object/public/product-media/f10a3a25-3e69-4092-ac78-cf2dfb290e2d/citronnade-photo-1786983644704-jfciuj.webp
update products set
  image_url = 'https://images.unsplash.com/photo-1623084921164-4a8c5c37a912?w=1080&h=1440&fit=crop&q=80&auto=format'
where id = '9e5d3d01-a735-49d5-9d6e-630f54c3d82f' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- Cocktail De Fruit Tropical — smoothie tropical jaune crémeux
-- ancienne : https://jrbirsjowuktpvaympgr.supabase.co/storage/v1/object/public/product-media/f10a3a25-3e69-4092-ac78-cf2dfb290e2d/cocktail-de-fruit-tropical-photo-1786984032563-wqtxsb.jpg
update products set
  image_url = 'https://images.unsplash.com/photo-1662130187270-a4d52c700eb6?w=1080&h=1440&fit=crop&q=80&auto=format'
where id = '25eef68a-7279-476e-bfc8-a696cf6f6028' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- Jus d orange — grand verre jus d'orange
-- ancienne : https://jrbirsjowuktpvaympgr.supabase.co/storage/v1/object/public/product-media/f10a3a25-3e69-4092-ac78-cf2dfb290e2d/jus-d-orange-photo-1786983485496-gnxdj7.jpg
update products set
  image_url = 'https://images.unsplash.com/photo-1600271886742-f049cd451bba?w=1080&h=1440&fit=crop&q=80&auto=format'
where id = '1334db34-77fc-490d-9b34-996bb210a24e' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- Jus de Fraise — smoothie fraise, fraises fraîches
-- ancienne : https://jrbirsjowuktpvaympgr.supabase.co/storage/v1/object/public/product-media/f10a3a25-3e69-4092-ac78-cf2dfb290e2d/jus-de-fraise-photo-1786983552125-7et9v5.webp
update products set
  image_url = 'https://images.unsplash.com/photo-1502741224143-90386d7f8c82?w=1080&h=1440&fit=crop&q=80&auto=format'
where id = '8e16c103-0625-4343-83d3-bf391462d4a2' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- Jus de kiwi — smoothie vert, kiwis coupés
-- ancienne : https://jrbirsjowuktpvaympgr.supabase.co/storage/v1/object/public/product-media/f10a3a25-3e69-4092-ac78-cf2dfb290e2d/jus-de-kiwi-photo-1786983764290-ogzttp.webp
update products set
  image_url = 'https://images.unsplash.com/photo-1610970881699-44a5587cabec?w=1080&h=1440&fit=crop&q=80&auto=format'
where id = '8e8b618d-aba8-4053-bc2e-318f680b819c' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- Lait de poule — milkshake blanc crémeux, grand verre
-- ancienne : https://jrbirsjowuktpvaympgr.supabase.co/storage/v1/object/public/product-media/f10a3a25-3e69-4092-ac78-cf2dfb290e2d/lait-de-poule-photo-1786983850239-bbucw2.jpg
update products set
  image_url = 'https://images.unsplash.com/photo-1568901839119-631418a3910d?w=1080&h=1440&fit=crop&q=80&auto=format'
where id = '565e2ac1-37f5-44e3-8299-a91f5c2879f0' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- Margueritta — mocktails fruits, citron vert, menthe
-- ancienne : https://jrbirsjowuktpvaympgr.supabase.co/storage/v1/object/public/product-media/f10a3a25-3e69-4092-ac78-cf2dfb290e2d/margueritta-photo-1786984329488-iou8ko.jpg
update products set
  image_url = 'https://images.unsplash.com/photo-1619604394865-437a9fd6853c?w=1080&h=1440&fit=crop&q=80&auto=format'
where id = 'f4b19e1c-337d-4b95-bd82-94ad6092e936' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- Piña colada — piña colada verre ananas, coco
-- ancienne : https://jrbirsjowuktpvaympgr.supabase.co/storage/v1/object/public/product-media/f10a3a25-3e69-4092-ac78-cf2dfb290e2d/pina-colada-photo-1786984404035-nyurwb.webp
update products set
  image_url = 'https://images.unsplash.com/photo-1607446045710-d5a8fd9bc1db?w=1080&h=1440&fit=crop&q=80&auto=format'
where id = '2a365436-be5b-4e3e-a298-2c2cced55d4f' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- ─── Menu Chicha ─────────────────────────────────────────────────

-- Chicha Glaçon — chicha moderne fumée blanche glacée
-- ancienne : https://jrbirsjowuktpvaympgr.supabase.co/storage/v1/object/public/product-media/f10a3a25-3e69-4092-ac78-cf2dfb290e2d/chicha-glacon-photo-1787040645142-3uthfz.jpg
update products set
  image_url = 'https://images.unsplash.com/photo-1685003227041-49af807c0113?w=1080&h=1440&fit=crop&q=80&auto=format'
where id = 'cbf1831e-4d83-4aeb-9326-575328e87bda' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- Chicha Kaloud — chicha avec kaloud, table de café (remplacée : doublon entre lots)
-- ancienne : https://jrbirsjowuktpvaympgr.supabase.co/storage/v1/object/public/product-media/f10a3a25-3e69-4092-ac78-cf2dfb290e2d/chicha-kaloud-photo-1787040592537-r02pma.jpg
update products set
  image_url = 'https://images.unsplash.com/photo-1633194454925-4741c7104a1e?w=1080&h=1440&fit=crop&q=80&auto=format'
where id = '814b027f-9f08-4789-85dc-e6f82ce2ebff' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- Chicha Quasar — chicha classique salon rouge (remplacée : doublon entre lots)
-- ancienne : https://jrbirsjowuktpvaympgr.supabase.co/storage/v1/object/public/product-media/f10a3a25-3e69-4092-ac78-cf2dfb290e2d/chicha-quasar-photo-1787040621256-0hdiv6.jpg
update products set
  image_url = 'https://images.unsplash.com/photo-1630175772812-3368aad7982d?w=1080&h=1440&fit=crop&q=80&auto=format'
where id = '8098c03e-104c-4eb9-b524-d0b62620d262' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- ─── Menu Kids ───────────────────────────────────────────────────

-- Mixed Chicken — nuggets de poulet avec frites
-- ancienne : https://jrbirsjowuktpvaympgr.supabase.co/storage/v1/object/public/product-media/f10a3a25-3e69-4092-ac78-cf2dfb290e2d/mixed-chicken-photo-1787039717302-1pl9d6.jpg
update products set
  image_url = 'https://images.unsplash.com/photo-1627662055487-551888db3aa8?w=1080&h=1440&fit=crop&q=80&auto=format'
where id = '119927c5-e65f-4a5c-9265-9b9a65c479fc' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- Pasta Poulet — penne crémeux au poulet
-- ancienne : https://jrbirsjowuktpvaympgr.supabase.co/storage/v1/object/public/product-media/f10a3a25-3e69-4092-ac78-cf2dfb290e2d/pasta-poulet-photo-1787039683179-ds0437.jpg
update products set
  image_url = 'https://images.unsplash.com/photo-1612152328178-4a6c83d96429?w=1080&h=1440&fit=crop&q=80&auto=format'
where id = '0b1c8571-ccef-4bfa-97ef-235e925e3752' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- Pizza thon ou jambon — pizza jambon fromage fondu (remplacée : doublon entre lots)
-- ancienne : https://jrbirsjowuktpvaympgr.supabase.co/storage/v1/object/public/product-media/f10a3a25-3e69-4092-ac78-cf2dfb290e2d/pizza-thon-ou-jambon-photo-1787039652668-7y3x7h.jpg
update products set
  image_url = 'https://images.unsplash.com/photo-1584782930656-e2bc1e803fc7?w=1080&h=1440&fit=crop&q=80&auto=format'
where id = 'bd011ba3-6423-4ffe-99e1-121d1af1cf7e' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- ─── MilkShake ───────────────────────────────────────────────────

-- Milkshake aux choix (fraise / chocolat / Oréo…) — milkshake fraise grand verre
-- ancienne : https://jrbirsjowuktpvaympgr.supabase.co/storage/v1/object/public/product-media/f10a3a25-3e69-4092-ac78-cf2dfb290e2d/milkshake-aux-choix-fraise-chocolat-oreo-photo-1787037793197-47yrys.jpg
update products set
  image_url = 'https://images.unsplash.com/photo-1579954115545-a95591f28bfc?w=1080&h=1440&fit=crop&q=80&auto=format'
where id = 'e658e330-f02b-426a-a404-62be805ce614' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- ─── Mojito ──────────────────────────────────────────────────────

-- Blue Curacao — cocktail bleu menthe glace
-- ancienne : https://jrbirsjowuktpvaympgr.supabase.co/storage/v1/object/public/product-media/f10a3a25-3e69-4092-ac78-cf2dfb290e2d/blue-curacao-photo-1787038029407-0y5hmj.jpg
update products set
  image_url = 'https://images.unsplash.com/photo-1643005499093-cc1c9207f2d0?w=1080&h=1440&fit=crop&q=80&auto=format'
where id = 'dafdcf05-2858-49ce-8898-2f658a5f0b27' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- Mojito Virgin — mojito menthe citron vert
-- ancienne : https://jrbirsjowuktpvaympgr.supabase.co/storage/v1/object/public/product-media/f10a3a25-3e69-4092-ac78-cf2dfb290e2d/mojito-virgin-photo-1787037958579-k6y7gu.jpg
update products set
  image_url = 'https://images.unsplash.com/photo-1568608275764-7a16d7fdfc56?w=1080&h=1440&fit=crop&q=80&auto=format'
where id = '41676866-a8a8-4ff9-837b-ef5ca6138882' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- Red Mojito — mojito rouge menthe citron
-- ancienne : https://jrbirsjowuktpvaympgr.supabase.co/storage/v1/object/public/product-media/f10a3a25-3e69-4092-ac78-cf2dfb290e2d/red-mojito-photo-1787038002202-y5qo65.jpg
update products set
  image_url = 'https://images.unsplash.com/photo-1668533889350-21a05111310b?w=1080&h=1440&fit=crop&q=80&auto=format'
where id = '63529ab6-44bb-480e-9847-f16bebddd388' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- ─── Omelettes ───────────────────────────────────────────────────

-- Omelette au thon — omelette dorée à l'effiloché
-- ancienne : https://jrbirsjowuktpvaympgr.supabase.co/storage/v1/object/public/product-media/f10a3a25-3e69-4092-ac78-cf2dfb290e2d/omelette-au-thon-photo-1787039613655-s0xr2p.jpg
update products set
  image_url = 'https://images.pexels.com/photos/27442281/pexels-photo-27442281.jpeg?auto=compress&cs=tinysrgb&fit=crop&w=1080&h=1440'
where id = '8cdacd66-aa2c-45fe-8fa8-683766fbfef8' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- Omelette aux fromages — omelette poêlée fromage fondu
-- ancienne : https://jrbirsjowuktpvaympgr.supabase.co/storage/v1/object/public/product-media/f10a3a25-3e69-4092-ac78-cf2dfb290e2d/omelette-aux-fromages-photo-1787039563976-v6ouxl.jpg
update products set
  image_url = 'https://images.unsplash.com/photo-1510693206972-df098062cb71?w=1080&h=1440&fit=crop&q=80&auto=format'
where id = 'e00ecbb2-276f-41e8-a4fc-dd59790ea0f3' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- Omelette nature — omelette roulée nature
-- ancienne : https://jrbirsjowuktpvaympgr.supabase.co/storage/v1/object/public/product-media/f10a3a25-3e69-4092-ac78-cf2dfb290e2d/omelette-nature-photo-1787039540695-wydnu7.jpg
update products set
  image_url = 'https://images.unsplash.com/photo-1677137261161-0095c10418ef?w=1080&h=1440&fit=crop&q=80&auto=format'
where id = '35523fa6-06e9-4849-ae6c-d6ef28f043a7' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- ─── Pancake ─────────────────────────────────────────────────────

-- Pancakes aux choix — pile de pancakes sirop myrtilles
-- ancienne : https://jrbirsjowuktpvaympgr.supabase.co/storage/v1/object/public/product-media/f10a3a25-3e69-4092-ac78-cf2dfb290e2d/pancakes-aux-choix-photo-1787040353323-whtdn8.jpg
update products set
  image_url = 'https://images.unsplash.com/photo-1528207776546-365bb710ee93?w=1080&h=1440&fit=crop&q=80&auto=format'
where id = 'cbdaa9cd-8b22-4497-948b-49dd5f7a2a03' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- ─── Pizza (format familial) ─────────────────────────────────────

-- 4 Fromages — pizza au fromage gratiné
-- ancienne : https://jrbirsjowuktpvaympgr.supabase.co/storage/v1/object/public/product-media/f10a3a25-3e69-4092-ac78-cf2dfb290e2d/4-fromages-photo-1787039002809-hjq2n2.jpg
update products set
  image_url = 'https://images.unsplash.com/photo-1732223229355-95a1433404bf?w=1080&h=1440&fit=crop&q=80&auto=format'
where id = '52b5c43d-0efb-428d-a63f-9e91cf9392ce' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- 4 Saisons — pizza jambon champignons olives
-- ancienne : https://jrbirsjowuktpvaympgr.supabase.co/storage/v1/object/public/product-media/f10a3a25-3e69-4092-ac78-cf2dfb290e2d/4-saisons-photo-1787038942044-yxdwho.jpg
update products set
  image_url = 'https://images.unsplash.com/photo-1658171757201-41b9aa2b3651?w=1080&h=1440&fit=crop&q=80&auto=format'
where id = '89838bab-8af8-4244-a993-b62ad7890e55' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- Fruits de mer — pizza aux crevettes et olives
-- ancienne : https://jrbirsjowuktpvaympgr.supabase.co/storage/v1/object/public/product-media/f10a3a25-3e69-4092-ac78-cf2dfb290e2d/fruits-de-mer-photo-1787039026685-c5g88r.jpg
update products set
  image_url = 'https://images.unsplash.com/photo-1652952561151-97e82f26c336?w=1080&h=1440&fit=crop&q=80&auto=format'
where id = '87f3f860-f4e3-49b4-a826-e6d5b93599bd' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- Napolitaine — pizza napolitaine au basilic
-- ancienne : https://jrbirsjowuktpvaympgr.supabase.co/storage/v1/object/public/product-media/f10a3a25-3e69-4092-ac78-cf2dfb290e2d/napolitaine-photo-1787038807591-0huww1.jpg
update products set
  image_url = 'https://images.unsplash.com/photo-1574071318508-1cdbab80d002?w=1080&h=1440&fit=crop&q=80&auto=format'
where id = '5047944f-21aa-4f8c-8cad-415059a43ba0' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- Neptune — pizza au thon émietté
-- ancienne : https://jrbirsjowuktpvaympgr.supabase.co/storage/v1/object/public/product-media/f10a3a25-3e69-4092-ac78-cf2dfb290e2d/neptune-photo-1787038832987-ac2w5a.jpg
update products set
  image_url = 'https://images.unsplash.com/photo-1571207133905-e63101f15248?w=1080&h=1440&fit=crop&q=80&auto=format'
where id = 'e75a3d20-d1b1-4688-9d2e-bf8cff908e6d' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- Pepperoni — pizza pepperoni en gros plan
-- ancienne : https://jrbirsjowuktpvaympgr.supabase.co/storage/v1/object/public/product-media/f10a3a25-3e69-4092-ac78-cf2dfb290e2d/pepperoni-photo-1787038888404-vogod4.jpg
update products set
  image_url = 'https://images.unsplash.com/photo-1605478371310-a9f1e96b4ff4?w=1080&h=1440&fit=crop&q=80&auto=format'
where id = '787c3d06-dd7e-4a2d-a259-85d7517de6db' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- Poulet — pizza au poulet effiloché
-- ancienne : https://jrbirsjowuktpvaympgr.supabase.co/storage/v1/object/public/product-media/f10a3a25-3e69-4092-ac78-cf2dfb290e2d/poulet-photo-1787038915323-ta1lu4.jpg
update products set
  image_url = 'https://images.unsplash.com/photo-1565299624946-b28f40a0ae38?w=1080&h=1440&fit=crop&q=80&auto=format'
where id = '175df84d-8d0d-4959-9ac0-dced5a0eb582' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- Turc — pide turc viande et poivrons
-- ancienne : https://jrbirsjowuktpvaympgr.supabase.co/storage/v1/object/public/product-media/f10a3a25-3e69-4092-ac78-cf2dfb290e2d/turc-photo-1787038965974-n9pyxq.jpg
update products set
  image_url = 'https://images.unsplash.com/photo-1620374230614-0ba831289903?w=1080&h=1440&fit=crop&q=80&auto=format'
where id = '1e68af14-3bfc-42e2-8f24-5f234ded9a28' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- Végétarienne — pizza aux légumes variés
-- ancienne : https://jrbirsjowuktpvaympgr.supabase.co/storage/v1/object/public/product-media/f10a3a25-3e69-4092-ac78-cf2dfb290e2d/vegetarienne-photo-1787038856441-qlr3gw.jpg
update products set
  image_url = 'https://images.unsplash.com/photo-1552539618-7eec9b4d1796?w=1080&h=1440&fit=crop&q=80&auto=format'
where id = '5c2b86d3-5e14-4de8-9c1a-7b90c6899b0f' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- ─── Smoothies ───────────────────────────────────────────────────

-- Blueberry — smoothie violet fruits rouges banane
-- ancienne : https://jrbirsjowuktpvaympgr.supabase.co/storage/v1/object/public/product-media/f10a3a25-3e69-4092-ac78-cf2dfb290e2d/blueberry-jus-de-fraise-banane-fruits-de-bois-yaourt-menthe-photo-1787037835015-k03jrs.jpg
update products set
  image_url = 'https://images.unsplash.com/photo-1615478503562-ec2d8aa0e24e?w=1080&h=1440&fit=crop&q=80&auto=format'
where id = 'c60b3017-05c5-494e-bbdb-3a741469f405' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- Delicious Smoothie — smoothie rose fraise banane
-- ancienne : https://jrbirsjowuktpvaympgr.supabase.co/storage/v1/object/public/product-media/f10a3a25-3e69-4092-ac78-cf2dfb290e2d/delicious-smoothie-banane-kiwi-dattes-fraise-yaourt-photo-1787037919824-zugzxi.jpg
update products set
  image_url = 'https://images.unsplash.com/photo-1589733955941-5eeaf752f6dd?w=1080&h=1440&fit=crop&q=80&auto=format'
where id = '29880294-0224-4ef2-aff0-cdc8004f9cbe' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- Sunshine Smoothie — smoothie jaune crémeux fruits
-- ancienne : https://jrbirsjowuktpvaympgr.supabase.co/storage/v1/object/public/product-media/f10a3a25-3e69-4092-ac78-cf2dfb290e2d/sunshine-smoothie-peche-banane-melon-jus-d-orange-yaourt-photo-1787037875494-hlzjav.jpg
update products set
  image_url = 'https://images.unsplash.com/photo-1623065422902-30a2d299bbe4?w=1080&h=1440&fit=crop&q=80&auto=format'
where id = 'abe7a081-011e-40bb-81c3-7a0db79eac5a' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- ─── Viennoiseries ───────────────────────────────────────────────

-- Cake — part de gâteau chocolat
-- ancienne : https://jrbirsjowuktpvaympgr.supabase.co/storage/v1/object/public/product-media/f10a3a25-3e69-4092-ac78-cf2dfb290e2d/cake-photo-1787038533782-fd9o15.jpg
update products set
  image_url = 'https://images.unsplash.com/photo-1517427294546-5aa121f68e8a?w=1080&h=1440&fit=crop&q=80&auto=format'
where id = 'e8740a88-ee80-46a0-96c3-0e5c026c498a' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- Croissant — croissants dorés feuilletés
-- ancienne : https://jrbirsjowuktpvaympgr.supabase.co/storage/v1/object/public/product-media/f10a3a25-3e69-4092-ac78-cf2dfb290e2d/croissant-photo-1787038562264-82l5ag.jpg
update products set
  image_url = 'https://images.unsplash.com/photo-1623334044303-241021148842?w=1080&h=1440&fit=crop&q=80&auto=format'
where id = 'f2059b10-2567-402d-81b1-b4cf6fd10e32' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- ─── ➕ Suppléments ───────────────────────────────────────────────

-- Noisette / Nutella / Spéculoos / Caramel — pots de Nutella pâte à tartiner
-- ancienne : https://jrbirsjowuktpvaympgr.supabase.co/storage/v1/object/public/product-media/f10a3a25-3e69-4092-ac78-cf2dfb290e2d/noisette-nutella-speculoos-caramel-photo-1787040379893-5eommv.jpg
update products set
  image_url = 'https://images.unsplash.com/photo-1584053386451-f078fff801ae?w=1080&h=1440&fit=crop&q=80&auto=format'
where id = '4efd2ff1-bc6d-402e-9cb0-daa495747444' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- Pistache — pistaches en coque gros plan
-- ancienne : https://jrbirsjowuktpvaympgr.supabase.co/storage/v1/object/public/product-media/f10a3a25-3e69-4092-ac78-cf2dfb290e2d/pistache-photo-1787040403032-sp1l6j.jpg
update products set
  image_url = 'https://images.unsplash.com/photo-1610137512859-aa919f651a05?w=1080&h=1440&fit=crop&q=80&auto=format'
where id = 'f07bf902-2624-4cbc-8c03-77520687cdff' and restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';

-- =============================================================================
--  Vérification
-- =============================================================================
--  Toutes les photos pointent vers les banques d'images :
--    select count(*) from products
--     where restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d'
--       and (image_url like '%images.unsplash.com%' or image_url like '%images.pexels.com%');
--    -- attendu : 100
--
--  Rien d'autre n'a bougé :
--    select count(*) from products where restaurant_id = 'f10a3a25-3e69-4092-ac78-cf2dfb290e2d';  -- attendu : 102
-- =============================================================================
