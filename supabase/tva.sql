-- ============================================================
-- Guesto — TVA ET MENTIONS FISCALES
-- ------------------------------------------------------------
-- Sans ventilation HT / TVA / TTC ni matricule fiscal, un ticket Guesto n'est
-- pas un justificatif valable : le restaurant doit tenir sa comptabilité avec
-- un autre outil à côté. C'est le seul manque qui empêche d'utiliser Guesto
-- comme caisse, quoi qu'on fasse par ailleurs.
--
-- ── LES PRIX RESTENT TTC ────────────────────────────────────────────────────
-- `products.price` est, et reste, le prix que le convive voit et paie. La TVA
-- s'en DÉDUIT, elle ne s'y ajoute pas :
--
--     HT  = TTC / (1 + taux/100)      arrondi au millime
--     TVA = TTC − HT                  ← par différence, JAMAIS recalculé
--
-- Calculer la TVA séparément puis l'additionner ferait dériver le total de
-- quelques millimes sur une note de vingt lignes — et une addition qui ne
-- tombe pas juste est un ticket qu'on ne peut pas donner au client. En
-- déduisant la TVA par différence, la somme des bases plus la somme des taxes
-- égale TOUJOURS le total, à l'unité près.
--
-- ── LE TAUX EST FIGÉ À L'AJOUT ──────────────────────────────────────────────
-- `order_items` fige déjà `product_name`, `unit_price` et `image_url` : le taux
-- suit le même idiome. Une commande de la semaine dernière garde le taux qui
-- s'appliquait ce jour-là, même si l'owner l'a changé depuis. Recalculer une
-- note passée à partir du menu actuel produirait des rapports faux.
--
-- ── LES TAUX NE SONT PAS EN DUR ─────────────────────────────────────────────
-- La Tunisie applique 7, 13 et 19 %, et le taux qui s'applique dépend du
-- classement de l'établissement. Le défaut du restaurant est donc paramétrable,
-- et chaque produit peut le surcharger (une bouteille d'eau et un plat cuisiné
-- ne relèvent pas forcément du même taux).
--
-- IDEMPOTENT : relançable sans risque.
-- ============================================================

-- ---------------------------------------------------------------------------
-- 1. Identité fiscale du restaurant
-- ---------------------------------------------------------------------------
alter table restaurants
  add column if not exists matricule_fiscal text,
  add column if not exists raison_sociale   text,
  add column if not exists adresse_fiscale  text,
  add column if not exists tva_taux_defaut  numeric(5,2) not null default 19
    check (tva_taux_defaut >= 0 and tva_taux_defaut <= 100);

comment on column restaurants.matricule_fiscal is
  'Matricule fiscal imprimé en pied de ticket. Sans lui, le ticket n''est pas un justificatif.';
comment on column restaurants.raison_sociale is
  'Dénomination légale, si elle diffère du nom commercial affiché aux convives.';
comment on column restaurants.tva_taux_defaut is
  'Taux appliqué aux produits qui n''en fixent pas (Tunisie : 7, 13 ou 19 selon le classement).';

-- ---------------------------------------------------------------------------
-- 2. Taux par produit — NULL = on prend celui du restaurant
-- ---------------------------------------------------------------------------
alter table products
  add column if not exists tva_taux numeric(5,2)
    check (tva_taux is null or (tva_taux >= 0 and tva_taux <= 100));

comment on column products.tva_taux is
  'Taux de TVA propre à ce produit. NULL = celui du restaurant (restaurants.tva_taux_defaut).';

-- ---------------------------------------------------------------------------
-- 3. Taux FIGÉ sur la ligne de commande
-- ---------------------------------------------------------------------------
alter table order_items
  add column if not exists tva_taux numeric(5,2)
    check (tva_taux is null or (tva_taux >= 0 and tva_taux <= 100));

comment on column order_items.tva_taux is
  'Taux au moment de l''ajout — instantané, comme unit_price. Ne se recalcule jamais.';

-- Le taux est posé PAR LA BASE, pas par l'application.
--
-- Trois applications écrivent dans `order_items` : l'App Client, l'App Serveur
-- et le back-office. Leur demander à toutes de renseigner le taux, c'est
-- accepter qu'une l'oublie un jour — et une ligne sans taux fausse
-- silencieusement un rapport Z. Le trigger le garantit pour tout le monde.
create or replace function set_order_item_tva()
returns trigger
language plpgsql
as $$
declare
  v_taux numeric(5,2);
begin
  -- Un taux explicitement fourni est respecté (reprise de données, correction).
  if new.tva_taux is not null then
    return new;
  end if;

  select coalesce(p.tva_taux, r.tva_taux_defaut)
    into v_taux
    from orders o
    join restaurants r on r.id = o.restaurant_id
    left join products p on p.id = new.product_id
   where o.id = new.order_id;

  -- Repli à 19 % : mieux vaut un taux standard qu'une ligne sans taux, qui
  -- disparaîtrait de la ventilation sans que personne le voie.
  new.tva_taux := coalesce(v_taux, 19);
  return new;
end $$;

drop trigger if exists trg_order_item_tva on order_items;
create trigger trg_order_item_tva
  before insert on order_items
  for each row execute function set_order_item_tva();

-- Lignes déjà en base : on leur pose le taux courant. Les commandes passées
-- avant ce patch n'en avaient aucun ; sans ce rattrapage elles seraient
-- absentes de toute ventilation.
--
-- ⚠️ Le calcul passe par une SOUS-REQUÊTE, et ce n'est pas un choix de style.
-- Dans un `update ... from`, PostgreSQL REFUSE qu'une condition de jointure
-- référence la table mise à jour :
--
--     update order_items i ... from orders o
--       left join products p on p.id = i.product_id   ← 42P01
--
-- « invalid reference to FROM-clause entry for table "i" ». La table cible
-- n'est visible que dans le `set` et le `where`, jamais dans les jointures du
-- `from`. On calcule donc tout dans un sous-ensemble autonome, puis on le
-- raccroche par l'identifiant de ligne.
update order_items i
   set tva_taux = calcul.taux
  from (
    select oi.id,
           coalesce(p.tva_taux, r.tva_taux_defaut, 19) as taux
      from order_items oi
      join orders o       on o.id = oi.order_id
      join restaurants r  on r.id = o.restaurant_id
      left join products p on p.id = oi.product_id
     where oi.tva_taux is null
  ) as calcul
 where calcul.id = i.id;

-- ---------------------------------------------------------------------------
-- 4. Ventilation d'une commande
-- ---------------------------------------------------------------------------
-- Une ligne par taux présent dans la commande. C'est ce qu'imprime le pied de
-- ticket et ce qu'additionne le rapport Z.
--
-- `security definer` : lisible par le personnel via les mêmes droits que la
-- commande elle-même — la fonction ne fait que réagréger des lignes déjà
-- visibles.
create or replace function order_tva(p_order uuid)
returns table (
  taux        numeric(5,2),
  base_ht     numeric(12,3),
  montant_tva numeric(12,3),
  total_ttc   numeric(12,3)
)
language sql
stable
security definer
set search_path = public
as $$
  with lignes as (
    select coalesce(i.tva_taux, 19) as taux,
           sum(i.unit_price * i.qty) as ttc
      from order_items i
     where i.order_id = p_order
       -- Un ajout refusé par le serveur n'est pas vendu : il ne doit apparaître
       -- ni sur la note, ni dans la TVA collectée.
       and coalesce(to_jsonb(i) ->> 'item_status', 'accepted') <> 'rejected'
     group by coalesce(i.tva_taux, 19)
  )
  select taux,
         round(ttc / (1 + taux / 100), 3)                as base_ht,
         ttc - round(ttc / (1 + taux / 100), 3)          as montant_tva,
         ttc                                             as total_ttc
    from lignes
   order by taux;
$$;

revoke all on function order_tva(uuid) from public;
grant execute on function order_tva(uuid) to anon, authenticated;

-- ============================================================
-- Vérification
-- ============================================================
--   -- 1. Les colonnes sont-elles en place ?
--   select table_name, column_name, data_type
--     from information_schema.columns
--    where (table_name = 'restaurants' and column_name like '%tva%' or column_name = 'matricule_fiscal')
--       or (table_name = 'products'    and column_name = 'tva_taux')
--       or (table_name = 'order_items' and column_name = 'tva_taux')
--    order by table_name, column_name;
--
--   -- 2. Reste-t-il des lignes SANS taux ? (doit renvoyer 0)
--   select count(*) from order_items where tva_taux is null;
--
--   -- 3. Le trigger pose-t-il le taux tout seul ?
--   --    (ajouter un article depuis l'app, puis :)
--   select id, product_name, unit_price, tva_taux
--     from order_items order by id desc limit 5;
--
--   -- 4. LA VÉRIFICATION QUI COMPTE : la ventilation tombe-t-elle juste ?
--   --    La somme des TTC par taux doit égaler EXACTEMENT le total de la
--   --    commande. Un écart, même d'un millime, invalide le ticket.
--   with v as (select * from order_tva('<uuid-commande>'))
--   select sum(base_ht)     as total_ht,
--          sum(montant_tva) as total_tva,
--          sum(total_ttc)   as total_ttc,
--          sum(base_ht) + sum(montant_tva) - sum(total_ttc) as ecart  -- doit être 0
--     from v;
--
--   -- 5. Régler l'identité fiscale d'un restaurant :
--   --   update restaurants
--   --      set matricule_fiscal = '1234567/A/M/000',
--   --          raison_sociale   = 'SARL ...',
--   --          tva_taux_defaut  = 19
--   --    where slug = '...';
-- ============================================================
