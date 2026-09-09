-- ===========================================================================
-- CANAUX DE VENTE — sur place, à emporter, livraison
-- ===========================================================================
-- À jouer APRÈS remises-et-annulations.sql (`_journaliser`,
-- `recalculer_total_commande`). Idempotent.
--
-- ── Ce qui existait déjà, et pourquoi ça ne suffit pas ────────────────────
-- La table « En ligne » (`REMOTE_TABLE_LABEL`) sert aujourd'hui de fourre-tout
-- pour tout ce qui n'est pas dans la salle : commande passée par un lien
-- partagé, un flyer, une story Instagram. Le convive laisse un numéro
-- (`contact_phone`) et le restaurant le rappelle.
--
-- Ça marche, mais ça ne DIT rien. Le restaurant ne sait pas s'il doit préparer
-- un sac ou dresser une assiette, ni si quelqu'un va venir chercher ou s'il
-- faut livrer. La cuisine dresse un plat qui refroidira pendant vingt minutes
-- de scooter, ou emballe un plat qu'on venait manger sur place.
--
-- Le canal est donc une donnée à part entière — pas une déduction à partir
-- d'un libellé de table.
--
-- ── Ce qu'on ne fait PAS ──────────────────────────────────────────────────
-- Aucune intégration de livreur, aucun calcul de distance, aucun suivi de
-- course. Le restaurant livre avec son propre scooter, ou confie à Glovo par
-- leur application — ce n'est pas ce logiciel qui doit s'en charger. Ici, on
-- enregistre l'ADRESSE, les FRAIS et l'HEURE VOULUE : les trois choses que la
-- cuisine et la caisse ont besoin de connaître.
--
-- ── ⚠️ Les frais de livraison SONT une vente ──────────────────────────────
-- Ils entrent dans `total_amount`, donc dans la TVA et dans la commission.
-- C'est correct : le restaurant les facture, ils font partie de la note. Les
-- traiter à part aurait donné un ticket dont le total ne tombe pas juste.
-- ===========================================================================

alter table orders
  add column if not exists canal            text        not null default 'sur_place',
  add column if not exists heure_voulue     timestamptz,
  add column if not exists adresse_livraison text,
  add column if not exists frais_livraison  numeric(10,3) not null default 0;

do $$
begin
  if not exists (select 1 from pg_constraint where conname = 'orders_canal_connu') then
    alter table orders
      add constraint orders_canal_connu
        check (canal in ('sur_place', 'a_emporter', 'livraison'));
  end if;
  if not exists (select 1 from pg_constraint where conname = 'orders_frais_positifs') then
    alter table orders
      add constraint orders_frais_positifs check (frais_livraison >= 0);
  end if;
end $$;

comment on column orders.canal is
  'sur_place · a_emporter · livraison. Décide de la présentation en cuisine autant que de la note.';
comment on column orders.heure_voulue is
  'Quand le convive veut récupérer (ou être livré). Null = dès que prêt.';
comment on column orders.adresse_livraison is
  'Adresse en TEXTE LIBRE : une adresse tunisienne ne se met pas en cases.';
comment on column orders.frais_livraison is
  'Frais facturés. Ils ENTRENT dans le total, donc dans la TVA et la commission.';

-- ---------------------------------------------------------------------------
-- Réglages du restaurant
-- ---------------------------------------------------------------------------
-- Chaque canal s'active indépendamment : beaucoup de restaurants font
-- l'emporter sans livrer.
alter table restaurants
  add column if not exists emporter_actif  boolean       not null default false,
  add column if not exists livraison_active boolean      not null default false,
  add column if not exists frais_livraison_defaut numeric(10,3) not null default 0,
  add column if not exists delai_preparation_min  integer not null default 20;

comment on column restaurants.delai_preparation_min is
  'Délai annoncé au convive pour une commande à emporter. Sert à proposer une heure, pas à promettre.';

-- ---------------------------------------------------------------------------
-- Le total inclut les frais
-- ---------------------------------------------------------------------------
-- `recalculer_total_commande` ignorait les frais : une commande livrée
-- affichait le prix des plats seuls, et le livreur encaissait un montant que
-- la caisse ne connaissait pas.
create or replace function recalculer_total_commande(p_order uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_lignes numeric(12,3);
  v_remise numeric(12,3);
  v_frais  numeric(12,3);
begin
  select coalesce(sum(
           case
             when coalesce(i.offert, false) then 0
             -- `greatest(..., 0)` : une remise supérieure au prix ne crée pas
             -- une ligne négative qui rembourserait le reste de la note.
             else greatest(i.unit_price * i.qty - coalesce(i.remise_montant, 0), 0)
           end), 0)
    into v_lignes
    from order_items i
   where i.order_id = p_order
     and coalesce(to_jsonb(i) ->> 'item_status', 'accepted') <> 'rejected';

  select coalesce(remise_montant, 0),
         -- Colonne optionnelle : `to_jsonb` évite de faire échouer toute la
         -- fonction là où canaux-de-vente.sql n'est pas joué.
         coalesce((to_jsonb(o) ->> 'frais_livraison')::numeric, 0)
    into v_remise, v_frais
    from orders o where o.id = p_order;

  -- LES FRAIS S'AJOUTENT APRÈS LA REMISE. Une remise de 10 % sur une note
  -- livrée porte sur les plats, pas sur la course : le restaurant ne se fait
  -- pas de cadeau sur ce qu'il paie à son livreur.
  update orders
     set total_amount = greatest(v_lignes - v_remise, 0) + v_frais
   where id = p_order;
end $$;

-- ---------------------------------------------------------------------------
-- Poser le canal d'une commande
-- ---------------------------------------------------------------------------
create or replace function definir_canal(
  p_order    uuid,
  p_canal    text,
  p_adresse  text default null,
  p_heure    timestamptz default null,
  p_frais    numeric default null,
  p_server   uuid default null,
  p_nom      text default null
)
returns boolean
language plpgsql
security definer
set search_path = public
as $$
declare
  v_resto  uuid;
  v_statut text;
  v_frais  numeric(10,3);
begin
  if p_canal not in ('sur_place', 'a_emporter', 'livraison') then
    raise exception 'Canal inconnu : %', p_canal;
  end if;

  select restaurant_id, status::text into v_resto, v_statut
    from orders where id = p_order;

  if v_resto is null then
    raise exception 'Commande introuvable.';
  end if;
  if not _peut_geste_caisse(v_resto) then
    raise exception 'Vous n''avez pas le droit de modifier cette commande.';
  end if;
  if v_statut in ('paid', 'cancelled') then
    raise exception 'Cette note est close.';
  end if;

  -- UNE LIVRAISON SANS ADRESSE N'EST PAS UNE LIVRAISON. On refuse plutôt que
  -- d'enregistrer une course que personne ne saura effectuer.
  if p_canal = 'livraison' and btrim(coalesce(p_adresse, '')) = '' then
    raise exception 'Une livraison demande une adresse.';
  end if;

  -- Frais : ceux qu'on passe, sinon ceux du restaurant, et zéro hors livraison.
  if p_canal = 'livraison' then
    v_frais := coalesce(
      p_frais,
      (select frais_livraison_defaut from restaurants where id = v_resto),
      0);
  else
    v_frais := 0;
  end if;

  update orders
     set canal             = p_canal,
         adresse_livraison = case when p_canal = 'livraison'
                                  then btrim(p_adresse) else null end,
         heure_voulue      = p_heure,
         frais_livraison   = v_frais
   where id = p_order;

  perform recalculer_total_commande(p_order);
  perform _journaliser(
    v_resto, 'canal', p_order, v_frais,
    format('canal : %s', p_canal), p_server, p_nom);

  return true;
end $$;

revoke all on function definir_canal(uuid, text, text, timestamptz, numeric, uuid, text) from public;
grant execute on function definir_canal(uuid, text, text, timestamptz, numeric, uuid, text) to authenticated;

-- ---------------------------------------------------------------------------
-- La cuisine doit VOIR le canal
-- ---------------------------------------------------------------------------
-- C'est l'information qui décide du geste : dresser une assiette ou remplir
-- une barquette. L'écran de poste l'affiche en tête de carte, à côté de la
-- table — un plat à emporter dressé comme un plat de salle arrive froid et
-- renversé.
drop function if exists station_orders(text);
drop function if exists station_orders(text, boolean);

create or replace function station_orders(
  p_code           text,
  p_inclure_faites boolean default false
)
returns table (
  order_id      uuid,
  order_number  int,
  status        text,
  table_label   text,
  confirmed_at  timestamptz,
  item_id       uuid,
  unite         int,
  unites_total  int,
  product_name  text,
  note          text,
  client_note   text,
  diner_name    text,
  image_url     text,
  fait          boolean,
  canal         text,
  heure_voulue  timestamptz
)
language plpgsql
security definer
set search_path = public
as $$
declare
  v_station stations%rowtype;
begin
  select * into v_station
    from stations
   where pairing_code = upper(btrim(p_code))
     and is_active;

  if not found then
    return; -- code inconnu : aucune ligne, aucune explication
  end if;

  return query
  select o.id,
         o.order_number,
         o.status::text,
         coalesce(t.label, '—'),
         o.confirmed_at,
         i.id,
         u.rang::int,
         greatest(coalesce(i.qty, 1), 1)::int,
         i.product_name,
         coalesce(i.note, ''),
         -- `client_note` n'existe que si order-item-client-note.sql est joué.
         coalesce(to_jsonb(i) ->> 'client_note', ''),
         coalesce(p.display_name, 'client_anonyme'),
         -- LA PHOTO. C'est elle qui remplace vraiment le ticket papier : un
         -- cuisinier reconnaît un plat d'un coup d'œil bien avant de lire son
         -- nom. Instantané pris à la commande, comme le prix et le libellé.
         coalesce(i.image_url, ''),
         (d.item_id is not null) as fait,
         -- Colonnes optionnelles : lues par `to_jsonb` pour que l'écran de
         -- cuisine continue de fonctionner là où ce patch n'est pas joué.
         coalesce(to_jsonb(o) ->> 'canal', 'sur_place'),
         (to_jsonb(o) ->> 'heure_voulue')::timestamptz
    from orders o
    join order_items i on i.order_id = o.id
    -- LE DÉCOUPAGE. Une ligne de quantité 3 donne trois lignes, numérotées
    -- 1, 2, 3. `greatest(..., 1)` protège d'une quantité nulle ou absente :
    -- `generate_series(1, 0)` ne renvoie rien, et l'assiette disparaîtrait de
    -- l'écran sans que personne le remarque.
    join lateral generate_series(1, greatest(coalesce(i.qty, 1), 1)) as u(rang)
              on true
    left join tables t on t.id = o.table_id
    left join order_participants p on p.id = i.participant_id
    left join products pr on pr.id = i.product_id
    left join station_articles_faits d
           on d.station_id = v_station.id
          and d.item_id    = i.id
          and d.unite      = u.rang
   where o.restaurant_id = v_station.restaurant_id
     -- Tableau VIDE = tout le menu.
     and (
       cardinality(v_station.category_ids) = 0
       or pr.category_id = any (v_station.category_ids)
     )
     -- Un ajout refusé par le serveur ne doit jamais atteindre la production.
     and coalesce(to_jsonb(i) ->> 'item_status', 'accepted') <> 'rejected'
     and (
       case
         -- Mode NORMAL : ce qu'il reste à préparer, assiette par assiette.
         when not p_inclure_faites then
           d.item_id is null
           and (
             o.status in ('confirmed', 'preparing')
             -- LE DESSERT COMMANDÉ APRÈS LE PLAT. Sur une commande déjà
             -- servie, seuls comptent les articles arrivés APRÈS l'heure du
             -- service : les autres sont sortis de cuisine depuis longtemps.
             or (
               o.status = 'served'
               and o.served_at is not null
               and i.created_at > o.served_at
             )
           )
         -- Mode HISTORIQUE : ce que ce poste a terminé AUJOURD'HUI.
         else
           d.item_id is not null and d.done_at >= date_trunc('day', now())
       end
     )
   -- L'HEURE VOULUE D'ABORD quand il y en a une : une commande à emporter pour
   -- 20 h passe avant une commande de salle arrivée plus tôt, sinon elle sort
   -- froide ou en retard.
   order by coalesce((to_jsonb(o) ->> 'heure_voulue')::timestamptz, o.confirmed_at)
              nulls last,
            o.order_number, i.id, u.rang;
end $$;

revoke all on function station_orders(text, boolean) from public;
grant execute on function station_orders(text, boolean) to anon, authenticated;

notify pgrst, 'reload schema';

-- ===========================================================================
-- Vérification
-- ===========================================================================
select 'orders.canal' as objet,
       case when exists (select 1 from information_schema.columns
                          where table_name='orders' and column_name='canal')
            then 'présente' else 'ABSENTE' end as etat
union all
select 'orders.frais_livraison',
       case when exists (select 1 from information_schema.columns
                          where table_name='orders' and column_name='frais_livraison')
            then 'présente' else 'ABSENTE' end
union all
select 'restaurants.livraison_active',
       case when exists (select 1 from information_schema.columns
                          where table_name='restaurants' and column_name='livraison_active')
            then 'présente' else 'ABSENTE' end
union all
select 'definir_canal',
       case when exists (select 1 from pg_proc where proname='definir_canal')
            then 'présente' else 'ABSENTE' end;

-- LE TEST QUI COMPTE — les frais entrent dans le total ET dans la TVA.
--   1. select definir_canal('<commande>', 'livraison', 'Rue de Marseille, Tunis', null, 5);
--   2. le total doit avoir augmenté de 5,000 ;
--   3. la ventilation doit toujours tomber juste :
-- select o.total_amount,
--        (select sum(total_ttc) from order_tva(o.id)) as ventilation
--   from orders o where o.id = '<commande>';
--
-- ⚠️ Si les deux DIFFÈRENT de 5,000, c'est normal et voulu : `order_tva` ne
-- ventile que les ARTICLES. Les frais de livraison portent leur propre TVA,
-- au taux de service — à trancher avec votre comptable avant d'éditer des
-- tickets de livraison. C'est le seul point de ce patch qui demande une
-- décision fiscale, et il vaut mieux le savoir maintenant.
