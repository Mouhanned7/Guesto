-- ===========================================================================
-- RUPTURE DE STOCK EN UN GESTE — « on n'a plus de loup »
-- ===========================================================================
-- À jouer APRÈS remises-et-annulations.sql (`_journaliser`). Idempotent.
--
-- ── Pourquoi le back-office ne suffit pas ─────────────────────────────────
-- Retirer un plat de la carte existe déjà : `is_available = false`, depuis la
-- fiche produit. Mais c'est l'OWNER qui peut le faire, depuis un ordinateur.
--
-- Or celui qui apprend la rupture, c'est le SERVEUR — la cuisine le lui dit au
-- passe, en plein coup de feu. S'il doit trouver le patron, qui doit ouvrir le
-- back-office, le plat continue d'être vendu pendant vingt minutes. Et vingt
-- minutes plus tard, ce sont trois convives à qui il faut expliquer que leur
-- plat n'existe pas.
--
-- Le geste doit donc être à portée du serveur, dans son écran de saisie, et
-- prendre une seconde.
--
-- ── Ce qu'on trace, et pourquoi ───────────────────────────────────────────
-- `rupture_le` et `rupture_par` : QUAND et PAR QUI. Sans eux, un plat
-- disparaît de la carte sans que personne sache depuis quand — et au service
-- suivant, personne n'ose le remettre de peur qu'il manque encore.
--
-- C'est aussi ce qui permet d'afficher « en rupture depuis 19 h 12 » et de
-- tout remettre d'un geste en début de service, le vrai moment où l'on répare.
--
-- ⚠️ On ne remet RIEN automatiquement. Une carte qui se répare toute seule à
-- minuit vendrait le loup au premier convive du lendemain matin, alors que la
-- livraison n'arrive qu'à onze heures. C'est un geste humain, en connaissance
-- de cause.
-- ===========================================================================

alter table products
  add column if not exists rupture_le  timestamptz,
  add column if not exists rupture_par uuid references servers(id) on delete set null;

comment on column products.rupture_le is
  'Quand le plat a été mis en rupture. Null = il n''a pas été retiré par ce geste.';
comment on column products.rupture_par is
  'Qui l''a signalé. Null = le patron depuis le back-office, ou personne d''identifié.';

-- ---------------------------------------------------------------------------
-- Marquer (ou lever) une rupture
-- ---------------------------------------------------------------------------
-- Le SERVEUR ACTIF y a droit, pas seulement l'owner : c'est tout l'intérêt.
-- Il ne modifie rien d'autre — ni le prix, ni le nom, ni la photo. Une
-- fonction qui n'écrit que deux colonnes ne peut pas servir à autre chose.
create or replace function marquer_rupture(
  p_product uuid,
  p_rupture boolean default true,
  p_server  uuid    default null,
  p_nom     text    default null
)
returns boolean
language plpgsql
security definer
set search_path = public
as $$
declare
  v_resto uuid;
  v_nom   text;
begin
  select restaurant_id, name into v_resto, v_nom
    from products where id = p_product;

  if v_resto is null then
    raise exception 'Produit introuvable.';
  end if;
  if not _peut_geste_caisse(v_resto) then
    raise exception 'Vous n''avez pas le droit de modifier la carte de ce restaurant.';
  end if;

  update products
     set is_available = not p_rupture,
         rupture_le   = case when p_rupture then now() else null end,
         rupture_par  = case when p_rupture then p_server else null end
   where id = p_product;

  perform _journaliser(
    v_resto, 'rupture', null, null,
    format('%s : %s', v_nom, case when p_rupture then 'en rupture' else 'remis à la carte' end),
    p_server, p_nom);

  return p_rupture;
end $$;

-- ---------------------------------------------------------------------------
-- Ce qui est en rupture, pour l'écran qui le répare
-- ---------------------------------------------------------------------------
-- On ne renvoie QUE les plats retirés par ce geste (`rupture_le is not null`),
-- jamais ceux que l'owner a désactivés volontairement depuis la fiche produit :
-- un plat d'hiver rangé en juin n'a rien à faire dans la liste des ruptures du
-- soir, et le remettre d'un « tout remettre » serait une mauvaise surprise.
create or replace function produits_en_rupture(p_restaurant uuid)
returns table (
  id         uuid,
  nom        text,
  categorie  text,
  depuis     timestamptz,
  par        text
)
language sql
stable
security definer
set search_path = public
as $$
  select p.id,
         p.name,
         coalesce(c.name, ''),
         p.rupture_le,
         coalesce(pr.full_name, '')
    from products p
    left join categories c on c.id = p.category_id
    left join profiles pr  on pr.id = p.rupture_par
   where p.restaurant_id = p_restaurant
     and p.rupture_le is not null
     and p.is_available = false
   order by p.rupture_le desc;
$$;

-- ---------------------------------------------------------------------------
-- Tout remettre à la carte — le geste de début de service
-- ---------------------------------------------------------------------------
create or replace function lever_toutes_ruptures(
  p_restaurant uuid,
  p_server     uuid default null,
  p_nom        text default null
)
returns integer
language plpgsql
security definer
set search_path = public
as $$
declare
  v_n integer;
begin
  if not _peut_geste_caisse(p_restaurant) then
    raise exception 'Vous n''avez pas le droit de modifier la carte de ce restaurant.';
  end if;

  update products
     set is_available = true,
         rupture_le   = null,
         rupture_par  = null
   where restaurant_id = p_restaurant
     and rupture_le is not null
     and is_available = false;
  get diagnostics v_n = row_count;

  if v_n > 0 then
    perform _journaliser(
      p_restaurant, 'rupture', null, null,
      format('%s plat(s) remis à la carte', v_n), p_server, p_nom);
  end if;

  return v_n;
end $$;

revoke all on function marquer_rupture(uuid, boolean, uuid, text) from public;
grant execute on function marquer_rupture(uuid, boolean, uuid, text) to authenticated;

revoke all on function produits_en_rupture(uuid) from public;
grant execute on function produits_en_rupture(uuid) to authenticated;

revoke all on function lever_toutes_ruptures(uuid, uuid, text) from public;
grant execute on function lever_toutes_ruptures(uuid, uuid, text) to authenticated;

notify pgrst, 'reload schema';

-- ===========================================================================
-- Vérification
-- ===========================================================================
select 'products.rupture_le' as objet,
       case when exists (select 1 from information_schema.columns
                          where table_name='products' and column_name='rupture_le')
            then 'présente' else 'ABSENTE' end as etat
union all
select 'marquer_rupture',
       case when exists (select 1 from pg_proc where proname='marquer_rupture')
            then 'présente' else 'ABSENTE' end
union all
select 'produits_en_rupture',
       case when exists (select 1 from pg_proc where proname='produits_en_rupture')
            then 'présente' else 'ABSENTE' end
union all
select 'lever_toutes_ruptures',
       case when exists (select 1 from pg_proc where proname='lever_toutes_ruptures')
            then 'présente' else 'ABSENTE' end;

-- LE TEST QUI COMPTE : un plat désactivé DEPUIS LA FICHE PRODUIT ne doit pas
-- apparaître dans les ruptures, et « tout remettre » ne doit pas le rallumer.
--   1. depuis le back-office, désactivez un plat d'hiver ;
--   2. depuis l'app serveur, marquez un autre plat en rupture ;
--   3. select * from produits_en_rupture('<restaurant>');  → UNE seule ligne
--   4. select lever_toutes_ruptures('<restaurant>');       → 1
--   5. le plat d'hiver doit être TOUJOURS désactivé.
