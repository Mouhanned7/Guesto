-- ============================================================
-- Guesto — Identité du restaurant verrouillée après la 1re publication
-- ------------------------------------------------------------
-- Le nom, le logo et le thème (couleurs, police) constituent l'identité
-- visible du restaurant : ils figurent sur les QR codes imprimés, dans l'App
-- Client et sur les tickets. Les laisser modifiables en permanence expose à
-- des changements accidentels en plein service.
--
-- Règle retenue : l'owner les définit UNE FOIS à sa première connexion. Ensuite
-- l'écran passe en lecture seule ; seule l'ÉQUIPE GUESTO (superadmin) peut
-- rouvrir la modification.
--
-- `theme_locked` :
--   false → l'owner peut encore publier (1re configuration)
--   true  → verrouillé, l'owner doit contacter l'équipe Guesto
--
-- À exécuter dans Supabase : SQL Editor → coller → Run. Idempotent.
-- ============================================================

alter table restaurants
  add column if not exists theme_locked boolean not null default false;

-- Les restaurants DÉJÀ configurés (un thème a été publié) sont verrouillés
-- d'emblée : sans cela, ils bénéficieraient tous d'une modification « offerte »
-- après l'application du patch.
update restaurants
   set theme_locked = true
 where theme_locked = false
   and theme is not null
   and theme <> '{}'::jsonb;

-- ------------------------------------------------------------
-- Garde-fou : un owner ne peut pas lever son propre verrou.
-- ------------------------------------------------------------
-- La policy « orders/restaurants : owner met à jour » l'autorise à écrire sur
-- sa ligne : sans ce trigger, il lui suffirait de repasser `theme_locked` à
-- false pour contourner la règle. Seuls l'équipe Guesto (is_admin) et le
-- service_role peuvent déverrouiller.
create or replace function guard_theme_lock()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if old.theme_locked = true
     and new.theme_locked = false
     and not is_admin()
     and auth.role() <> 'service_role' then
    raise exception 'Seule l''équipe Guesto peut rouvrir la personnalisation du restaurant.';
  end if;
  return new;
end $$;

drop trigger if exists restaurants_guard_theme_lock on restaurants;
create trigger restaurants_guard_theme_lock
  before update on restaurants
  for each row execute function guard_theme_lock();

-- Vérification :
--   select name, theme_locked from restaurants order by created_at;
