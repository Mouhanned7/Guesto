  -- ============================================================
  -- Guesto — Liens publics du restaurant (Google Maps, Instagram, Facebook)
  -- ------------------------------------------------------------
  -- Après le paiement, le client est invité à noter sa visite. C'est LE moment
  -- où il est le plus disposé à laisser un avis public : on lui propose donc
  -- aussi la fiche Google du restaurant (référencement local), son Instagram
  -- et sa page Facebook.
  --
  -- Ces liens sont renseignés par l'équipe Guesto depuis le superadmin, au même
  -- endroit que l'identité du restaurant (nom / logo / thème).
  --
  -- À exécuter dans Supabase : SQL Editor → coller → Run. Idempotent.
  -- ============================================================

  alter table restaurants
    add column if not exists google_maps_url text,
    add column if not exists instagram_url   text,
    add column if not exists facebook_url    text;

  -- ---------------------------------------------------------------------------
  -- Republication de la vue publique
  -- ---------------------------------------------------------------------------
  -- `restaurant_summary` est bâtie sur `r.*` : les colonnes ont été FIGÉES à sa
  -- création. Sans ce drop/create, les deux nouvelles colonnes n'apparaîtraient
  -- jamais dans la vue — et l'App Client, qui lit la vue et non la table, ne les
  -- verrait pas. `create or replace` ne suffit pas : les colonnes ajoutées
  -- s'insèrent AVANT avg_rating/review_count, ce que Postgres refuse.
  drop view if exists restaurant_summary cascade;

  create view restaurant_summary
    with (security_invoker = on) as
  select r.*,
        round(coalesce(avg(rt.rating), 0), 1) as avg_rating,
        count(rt.id) as review_count
    from restaurants r
    left join ratings rt on rt.restaurant_id = r.id and rt.target = 'restaurant'
  group by r.id;

  -- La vue recréée repart des privilèges par défaut : on les repose
  -- explicitement (l'App Client la lit en anonyme, avant toute connexion).
  grant select on restaurant_summary to anon, authenticated;

  -- Vérification :
  --   select name, google_maps_url, instagram_url, facebook_url from restaurant_summary;
