-- ===========================================================================
-- La cuisine voit les plats ajoutés APRÈS le service
-- ===========================================================================
-- À jouer APRÈS stations-articles-faits.sql. Idempotent.
--
-- ── Le trou, et il est en production ──────────────────────────────────────
-- Un convive PEUT ajouter un plat à une commande déjà servie : le dessert, le
-- café, la deuxième tournée. `client-adds-to-open-order.sql` l'autorise
-- explicitement sur `confirmed`, `preparing` ET `served`.
--
-- Mais `station_orders` ne regardait que `confirmed` et `preparing`. Ce plat
-- n'apparaissait donc **sur aucun écran de cuisine**. Le convive le voit sur
-- son téléphone, le serveur reçoit une notification « ajout à valider », le
-- back-office l'affiche sur la note — et personne ne le prépare. C'est le pire
-- genre de panne : tout le monde croit que ça marche.
--
-- ── La règle exacte : ce qui est arrivé APRÈS `served_at` ─────────────────
-- On ne peut pas simplement ajouter `served` aux statuts acceptés. Une
-- commande peut être marquée « Prête » à la main par le serveur, sans que la
-- cuisine ait rayé quoi que ce soit sur son écran : tous ses plats
-- réapparaîtraient alors, comme s'il fallait les refaire.
--
-- On ne retient donc, sur une commande servie, que les articles **créés après
-- l'heure du service**. Ceux-là n'ont, par construction, jamais été préparés.
--
-- Un `served_at` absent (donnée ancienne, statut posé sans horodatage) fait
-- retomber la condition à FAUX : on préfère ne rien afficher qu'afficher toute
-- une commande déjà servie.
-- ===========================================================================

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
  fait          boolean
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
         (d.item_id is not null) as fait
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
         -- Mode HISTORIQUE : ce que ce poste a terminé AUJOURD'HUI. Borné à la
         -- journée — un écran de passe n'a rien à faire de la semaine dernière,
         -- et une requête non bornée finirait par ramener tout le service d'un
         -- restaurant qui tourne depuis un an.
         else
           d.item_id is not null and d.done_at >= date_trunc('day', now())
       end
     )
   order by o.confirmed_at nulls last, o.order_number, i.id, u.rang;
end $$;

revoke all on function station_orders(text, boolean) from public;
grant execute on function station_orders(text, boolean) to anon, authenticated;

-- ---------------------------------------------------------------------------
-- Le passage automatique en « Prête » ne doit pas se déclencher deux fois
-- ---------------------------------------------------------------------------
-- `station_production_terminee` regarde TOUS les articles couverts. Un plat
-- ajouté après le service rendrait la commande « incomplète » à nouveau — sans
-- conséquence, puisque `station_commande_prete` ne sait pas revenir en arrière
-- et qu'une commande déjà `served` n'y gagne rien. Aucun changement nécessaire,
-- mais il valait mieux l'avoir vérifié que le découvrir en salle.

notify pgrst, 'reload schema';

-- ===========================================================================
-- Vérification
-- ===========================================================================
-- LE TEST QUI COMPTE, en conditions réelles :
--   1. sur une commande marquée « Prête », ajoutez un dessert depuis l'app
--      client ;
--   2. il doit apparaître SEUL sur l'écran de cuisine — pas les plats déjà
--      servis :
-- select order_number, status, product_name, unite, unites_total
--   from station_orders('XXXXXX')
--  order by order_number;
--
--   3. contrôle inverse : marquez une commande « Prête » à la main SANS que la
--      cuisine ait rien rayé, et vérifiez qu'elle ne réapparaît PAS.
