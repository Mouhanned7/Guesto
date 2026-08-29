-- ============================================================
-- Guesto — PARCOURS DE COMMANDE RÉGLABLE PAR RESTAURANT
-- ------------------------------------------------------------
-- Le cycle complet est :
--
--   selection → pending_confirmation → confirmed → preparing → served → paid
--                     │                                          │
--            confirmation du serveur                      étape « Prête »
--
-- Tous les établissements ne veulent pas des six étapes. Un comptoir sans
-- service en salle n'a personne pour confirmer ; un bar où la boisson part en
-- trente secondes n'a rien à faire d'un statut « Prête ». Deux réglages :
--
--   · skip_server_confirmation — l'envoi du client part DIRECTEMENT en cuisine.
--   · skip_preparing_step      — pas d'étape « En préparation » : la commande
--                                confirmée va droit à l'étape suivante.
--   · skip_ready_step          — pas d'étape « Prête » : après la préparation,
--                                on encaisse.
--
-- Les trois sont INDÉPENDANTS : huit parcours possibles, du complet au
-- minimal (le convive envoie, la caisse encaisse).
--
-- ⚠️ CE QUE CES RÉGLAGES NE CHANGENT PAS : le cycle en base. Les six statuts et
-- le trigger `enforce_order_transition` restent intacts — l'application
-- ENCHAÎNE l'étape sautée au lieu de l'omettre. Une commande a donc toujours le
-- même historique horodaté (`confirmed_at`, `served_at`…), les statistiques du
-- dashboard restent comparables entre restaurants, et un établissement qui
-- rebranche une étape ne laisse aucune commande dans un état impossible.
--
-- C'est délibéré : `enforce_order_transition` existe en plusieurs versions dans
-- ce dossier (cf. CLAUDE.md, « dette SQL »). Y toucher pour un réglage
-- d'interface serait le changement le plus risqué du projet.
--
-- IDEMPOTENT : relançable sans risque.
-- ============================================================

alter table restaurants
  add column if not exists skip_server_confirmation boolean not null default false,
  add column if not exists skip_preparing_step      boolean not null default false,
  add column if not exists skip_ready_step          boolean not null default false;

comment on column restaurants.skip_server_confirmation is
  'true = l''envoi du client passe directement en cuisine, sans confirmation du serveur.';
comment on column restaurants.skip_preparing_step is
  'true = pas d''étape « En préparation » : la commande confirmée va droit à la suivante.';
comment on column restaurants.skip_ready_step is
  'true = pas d''étape « Prête » : après la préparation, on encaisse.';

-- Aucune policy à ajouter pour les colonnes : elles vivent dans `restaurants`,
-- déjà couverte en lecture publique (l'app client doit connaître le parcours)
-- et en écriture par la policy owner.

-- ---------------------------------------------------------------------------
-- Confirmation automatique — la seule chose que l'application ne peut PAS faire
-- ---------------------------------------------------------------------------
-- La policy « orders : client maj (envoi/annulation) » n'autorise le convive à
-- écrire que 'selection', 'pending_confirmation' et 'cancelled' : il ne peut
-- donc pas confirmer sa propre commande, et c'est très bien ainsi — sans quoi
-- n'importe quel client pourrait envoyer directement en cuisine dans un
-- restaurant qui n'a rien demandé.
--
-- Cette fonction est le SEUL chemin vers la confirmation automatique. Elle
-- s'exécute avec les droits du propriétaire (`security definer`) et ne fait
-- rien tant que TROIS conditions ne sont pas réunies :
--   1. l'appelant est membre de la commande ;
--   2. la commande est bien en attente de confirmation ;
--   3. le restaurant a explicitement retiré l'étape.
--
-- Elle ne saute aucune étape : `pending_confirmation → confirmed` est une
-- transition légale, `enforce_order_transition` la laisse passer et
-- `confirmed_at` est horodaté par le trigger habituel.
create or replace function auto_confirm_if_configured(p_order uuid)
returns boolean
language plpgsql
security definer
set search_path = public
as $$
declare
  v_skip boolean;
begin
  if not is_order_member(p_order) then
    return false;
  end if;

  select r.skip_server_confirmation
    into v_skip
    from orders o
    join restaurants r on r.id = o.restaurant_id
   where o.id = p_order
     and o.status = 'pending_confirmation';

  if coalesce(v_skip, false) is not true then
    return false;
  end if;

  update orders set status = 'confirmed' where id = p_order;
  return true;
end $$;

revoke all on function auto_confirm_if_configured(uuid) from public;
grant execute on function auto_confirm_if_configured(uuid) to anon, authenticated;

-- ============================================================
-- Vérification
-- ============================================================
--   -- Les colonnes sont-elles là ?
--   select column_name, data_type, column_default
--     from information_schema.columns
--    where table_name = 'restaurants'
--      and column_name in ('skip_server_confirmation', 'skip_preparing_step',
--                          'skip_ready_step');
--
--   -- Le parcours de chaque restaurant :
--   select name,
--          case when skip_server_confirmation then 'directe en cuisine'
--               else 'confirmée par le serveur' end as envoi,
--          case when skip_preparing_step then 'sans étape En préparation'
--               else 'avec étape En préparation' end as cuisine,
--          case when skip_ready_step then 'sans étape Prête'
--               else 'avec étape Prête' end        as service
--     from restaurants order by name;
--
--   -- La fonction de confirmation automatique est-elle en place ?
--   select proname, prosecdef from pg_proc where proname = 'auto_confirm_if_configured';
--
--   -- Repasser un restaurant en parcours complet :
--   --   update restaurants
--   --      set skip_server_confirmation = false,
--   --          skip_preparing_step      = false,
--   --          skip_ready_step          = false
--   --    where slug = '...';
-- ============================================================
