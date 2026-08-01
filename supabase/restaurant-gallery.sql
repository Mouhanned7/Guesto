-- ============================================================
-- Guesto — Photos du PROFIL restaurant (galerie dédiée)
-- ------------------------------------------------------------
-- Le profil public du restaurant (App Client → tap sur le logo) affiche une
-- section « Photos ». Jusqu'ici elle se rabattait sur les photos des produits
-- du menu ; cette galerie DÉDIÉE (salle, ambiance, équipe, plats signature…)
-- est gérée depuis le back-office : Personnalisation → Photos du restaurant.
--
-- Tant que la galerie est vide (ou ce patch non exécuté), le profil continue
-- d'afficher les photos des produits — la section n'est jamais vide.
--
-- À exécuter dans Supabase : SQL Editor → coller → Run. Idempotent.
-- ============================================================

alter table restaurants
  add column if not exists gallery text[];

-- `restaurant_summary` est bâtie sur `r.*` : colonnes FIGÉES à sa création —
-- il faut la republier pour que l'App Client (qui lit la vue) voie `gallery`.
drop view if exists restaurant_summary cascade;

create view restaurant_summary
  with (security_invoker = on) as
select r.*,
      round(coalesce(avg(rt.rating), 0), 1) as avg_rating,
      count(rt.id) as review_count
  from restaurants r
  left join ratings rt on rt.restaurant_id = r.id and rt.target = 'restaurant'
group by r.id;

grant select on restaurant_summary to anon, authenticated;
