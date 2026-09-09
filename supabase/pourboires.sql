-- ===========================================================================
-- POURBOIRES
-- ===========================================================================
-- À jouer APRÈS paiements-multiples.sql. Idempotent.
--
-- ── Pourquoi ils n'avaient aucun chemin ───────────────────────────────────
-- `encaisser` REFUSE tout dépassement du montant dû — c'est ce qui empêche
-- d'encaisser deux fois la même table. Conséquence : un client qui laisse
-- 50 DT sur une note de 46 ne pouvait pas être servi. Le caissier n'avait que
-- de mauvaises options : rendre la monnaie qu'on ne lui demandait pas, ou
-- gonfler une remise à l'envers.
--
-- ── Un pourboire n'est PAS un règlement ───────────────────────────────────
-- Il ne solde rien : la note reste due à hauteur de son total. Il vit donc
-- dans une colonne à part, et `montant_restant` ne le voit jamais. C'est ce
-- qui garantit que l'ajout des pourboires ne peut pas dérégler l'encaissement.
--
-- Il n'entre pas non plus dans le chiffre d'affaires : pas de TVA dessus, pas
-- de commission. Comme `orders.total_amount` l'ignore, c'est automatique — il
-- n'y avait rien à retrancher, seulement à ne rien ajouter.
--
-- ── ⚠️ LE DÉTAIL QUI FAIT TOMBER LA CAISSE JUSTE ──────────────────────────
-- Un pourboire EN ESPÈCES entre physiquement dans le tiroir. S'il ne comptait
-- pas dans « espèces attendues », le comptage du soir afficherait un excédent
-- tous les jours — et un écart qu'on voit tous les soirs est un écart que
-- personne ne regarde plus. Les pourboires par carte, eux, n'y sont pas.
-- ===========================================================================

alter table payments
  add column if not exists pourboire numeric(10,3) not null default 0;

do $$
begin
  if not exists (
    select 1 from pg_constraint where conname = 'payments_pourboire_positif'
  ) then
    alter table payments
      add constraint payments_pourboire_positif check (pourboire >= 0);
  end if;
end $$;

comment on column payments.pourboire is
  'Pourboire reçu AVEC ce règlement. Hors chiffre d''affaires, hors TVA — il ne solde rien.';

-- ---------------------------------------------------------------------------
-- Encaisser, pourboire compris
-- ---------------------------------------------------------------------------
create or replace function encaisser(
  p_order       uuid,
  p_moyen       text,
  p_montant     numeric default null,
  p_participant uuid    default null,
  p_note        text    default null,
  p_server      uuid    default null,
  p_nom         text    default null,
  p_pourboire   numeric default 0
)
returns numeric
language plpgsql
security definer
set search_path = public
as $$
declare
  v_resto     uuid;
  v_statut    text;
  v_restant   numeric(12,3);
  v_montant   numeric(12,3);
  v_pourboire numeric(12,3);
begin
  select restaurant_id, status::text into v_resto, v_statut
    from orders where id = p_order;

  if v_resto is null then
    raise exception 'Commande introuvable.';
  end if;
  if not _peut_geste_caisse(v_resto) then
    raise exception 'Vous n''avez pas le droit d''encaisser cette note.';
  end if;
  if v_statut = 'cancelled' then
    raise exception 'Cette commande est annulée.';
  end if;

  -- RELECTURE EN BASE, dans la transaction. C'est tout l'intérêt de la
  -- fonction : le montant restant n'est jamais celui qu'affichait l'écran il y
  -- a trente secondes.
  v_restant := montant_restant(p_order);
  if v_restant <= 0 then
    raise exception 'Cette note est déjà réglée.';
  end if;

  -- Sans montant : on solde. C'est le cas courant, et le geste le plus rapide.
  v_montant := round(coalesce(p_montant, v_restant), 3);
  v_pourboire := round(greatest(coalesce(p_pourboire, 0), 0), 3);

  if v_montant <= 0 then
    raise exception 'Le montant doit être supérieur à zéro.';
  end if;
  -- On REFUSE de dépasser plutôt que d'absorber la différence : un excédent
  -- silencieux est un écart de caisse que personne ne retrouve le soir. Le
  -- pourboire, lui, passe par `p_pourboire` — pas par le montant réglé.
  if v_montant > v_restant then
    raise exception 'Le montant dépasse ce qui reste dû (% DT). Un surplus se saisit en pourboire.', v_restant;
  end if;

  insert into payments
    (order_id, restaurant_id, provider, state, amount, settled_at,
     participant_id, encaisse_par, nom_encaisseur, note, pourboire)
  values
    (p_order, v_resto, p_moyen::payment_provider, 'succeeded', v_montant, now(),
     p_participant, p_server, p_nom, nullif(btrim(coalesce(p_note, '')), ''),
     v_pourboire);

  v_restant := montant_restant(p_order);

  if v_restant <= 0 then
    -- SOLDÉE. Le cycle n'autorise `paid` que depuis `served` : quand la note
    -- est réglée avant d'être servie (paiement d'avance, table « en ligne »),
    -- on marque le PAIEMENT sans forcer le statut — le service continue, et la
    -- commande basculera normalement.
    if v_statut = 'served' then
      update orders set status = 'paid' where id = p_order and status::text = 'served';
    else
      update orders set payment_status = 'paid' where id = p_order;
    end if;
  else
    update orders set payment_status = 'partial' where id = p_order;
  end if;

  perform _journaliser(
    v_resto, 'encaissement', p_order, v_montant,
    format('%s%s%s', p_moyen,
           case when p_participant is null then '' else ' · part d''un convive' end,
           case when v_pourboire > 0 then format(' · pourboire %s', v_pourboire) else '' end),
    p_server, p_nom);

  return v_restant;
end $$;

revoke all on function encaisser(uuid, text, numeric, uuid, text, uuid, text, numeric) from public;
grant execute on function encaisser(uuid, text, numeric, uuid, text, uuid, text, numeric) to authenticated;

-- L'ancienne signature à sept arguments deviendrait ambiguë face à celle-ci,
-- dont le huitième paramètre a une valeur par défaut.
drop function if exists encaisser(uuid, text, numeric, uuid, text, uuid, text);

-- ---------------------------------------------------------------------------
-- Qui a reçu combien — le partage de fin de service
-- ---------------------------------------------------------------------------
-- Les pourboires se répartissent, et la répartition se discute. Elle se
-- discute mieux avec un chiffre qu'avec des souvenirs.
create or replace function pourboires_par_serveur(p_session uuid)
returns table (
  server_id uuid,
  nom       text,
  especes   numeric(12,3),
  autres    numeric(12,3),
  total     numeric(12,3)
)
language sql
stable
security definer
set search_path = public
as $$
  with s as (select * from caisse_sessions where id = p_session)
  select p.encaisse_par,
         coalesce(max(p.nom_encaisseur), 'Non identifié'),
         coalesce(sum(p.pourboire) filter (where p.provider = 'cash'), 0),
         coalesce(sum(p.pourboire) filter (where p.provider <> 'cash'), 0),
         coalesce(sum(p.pourboire), 0)
    from payments p
    join orders o on o.id = p.order_id
    cross join s
   where o.restaurant_id = s.restaurant_id
     and p.state = 'succeeded'
     and p.pourboire > 0
     and p.created_at >= s.ouverte_le
     and p.created_at <= coalesce(s.fermee_le, now())
   group by p.encaisse_par
   having coalesce(sum(p.pourboire), 0) > 0
   order by 5 desc;
$$;

revoke all on function pourboires_par_serveur(uuid) from public;
grant execute on function pourboires_par_serveur(uuid) to authenticated;

-- ---------------------------------------------------------------------------
-- Le rapport X / Z compte les pourboires — et le tiroir avec
-- ---------------------------------------------------------------------------
create or replace function caisse_rapport(p_session uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = public
as $$
declare
  v_s          caisse_sessions%rowtype;
  v_fin        timestamptz;
  v_ventes     numeric(12,3) := 0;
  v_especes    numeric(12,3) := 0;
  v_autres     numeric(12,3) := 0;
  v_pb_especes numeric(12,3) := 0;
  v_pb_autres  numeric(12,3) := 0;
  v_nb         integer := 0;
  v_entrees    numeric(12,3) := 0;
  v_sorties    numeric(12,3) := 0;
  v_tva        jsonb := '[]'::jsonb;
  v_attendues  numeric(12,3);
begin
  select * into v_s from caisse_sessions where id = p_session;
  if not found then
    return null;
  end if;
  if not (is_owner_of(v_s.restaurant_id) or is_admin()) then
    return null;
  end if;

  -- Session ouverte : on arrête le décompte à MAINTENANT (rapport X).
  v_fin := coalesce(v_s.fermee_le, now());

  select coalesce(sum(o.total_amount), 0), count(*)
    into v_ventes, v_nb
    from orders o
   where o.restaurant_id = v_s.restaurant_id
     and o.status = 'paid'
     and o.paid_at >= v_s.ouverte_le
     and o.paid_at <= v_fin;

  -- Par moyen de paiement, ET les pourboires du même mouvement. La colonne
  -- `pourboire` peut manquer si ce patch n'est pas joué : on la lit
  -- séparément, en repli silencieux.
  select
    coalesce(sum(p.amount) filter (where p.provider = 'cash'), 0),
    coalesce(sum(p.amount) filter (where p.provider <> 'cash'), 0)
    into v_especes, v_autres
    from payments p
    join orders o on o.id = p.order_id
   where o.restaurant_id = v_s.restaurant_id
     and p.state = 'succeeded'
     and p.created_at >= v_s.ouverte_le
     and p.created_at <= v_fin;

  begin
    select
      coalesce(sum(p.pourboire) filter (where p.provider = 'cash'), 0),
      coalesce(sum(p.pourboire) filter (where p.provider <> 'cash'), 0)
      into v_pb_especes, v_pb_autres
      from payments p
      join orders o on o.id = p.order_id
     where o.restaurant_id = v_s.restaurant_id
       and p.state = 'succeeded'
       and p.created_at >= v_s.ouverte_le
       and p.created_at <= v_fin;
  exception when others then
    v_pb_especes := 0;
    v_pb_autres := 0;
  end;

  select
    coalesce(sum(m.montant) filter (where m.sens = 'entree'), 0),
    coalesce(sum(m.montant) filter (where m.sens = 'sortie'), 0)
    into v_entrees, v_sorties
    from caisse_mouvements m
   where m.session_id = p_session;

  -- Ventilation TVA du service. `order_tva` (supabase/tva.sql) peut ne pas
  -- exister : le rapport sort quand même, sans son pied fiscal.
  begin
    select coalesce(jsonb_agg(t order by t->>'taux'), '[]'::jsonb)
      into v_tva
      from (
        select jsonb_build_object(
                 'taux', taux,
                 'base_ht', sum(base_ht),
                 'tva', sum(montant_tva),
                 'ttc', sum(total_ttc)
               ) as t
          from orders o
          cross join lateral order_tva(o.id)
         where o.restaurant_id = v_s.restaurant_id
           and o.status = 'paid'
           and o.paid_at >= v_s.ouverte_le
           and o.paid_at <= v_fin
         group by taux
      ) x;
  exception when others then
    v_tva := '[]'::jsonb;
  end;

  -- CE QUI DEVRAIT ÊTRE DANS LE TIROIR. Les pourboires EN ESPÈCES y sont
  -- physiquement : les omettre ferait apparaître un excédent tous les soirs.
  -- Ceux par carte n'y sont pas.
  v_attendues := v_s.fond_initial + v_especes + v_pb_especes + v_entrees - v_sorties;

  return jsonb_build_object(
    'session_id',      v_s.id,
    'numero_z',        v_s.numero_z,
    'ouverte_le',      v_s.ouverte_le,
    'fermee_le',       v_s.fermee_le,
    'cloturee',        v_s.fermee_le is not null,
    'fond_initial',    v_s.fond_initial,
    'total_ventes',    v_ventes,
    'total_especes',   v_especes,
    'total_autres',    v_autres,
    'nb_commandes',    v_nb,
    'entrees',         v_entrees,
    'sorties',         v_sorties,
    -- POURBOIRES — hors chiffre d'affaires, donc affichés à part et jamais
    -- additionnés aux ventes.
    'pourboires_especes', v_pb_especes,
    'pourboires_autres',  v_pb_autres,
    'pourboires_total',   v_pb_especes + v_pb_autres,
    'especes_attendues', v_attendues,
    'especes_comptees',  v_s.especes_comptees,
    'ecart',
      case when v_s.especes_comptees is null then null
           else v_s.especes_comptees - v_attendues
      end,
    'ventilation_tva', v_tva
  );
end $$;

revoke all on function caisse_rapport(uuid) from public;
grant execute on function caisse_rapport(uuid) to authenticated;

notify pgrst, 'reload schema';

-- ===========================================================================
-- Vérification
-- ===========================================================================
select 'payments.pourboire' as objet,
       case when exists (select 1 from information_schema.columns
                          where table_name='payments' and column_name='pourboire')
            then 'présente' else 'ABSENTE' end as etat
union all
select 'encaisser(… , p_pourboire)',
       case when exists (
              select 1 from pg_proc
               where proname='encaisser'
                 and pg_get_function_identity_arguments(oid)
                     = 'uuid, text, numeric, uuid, text, uuid, text, numeric')
            then 'présente' else 'ABSENTE' end
union all
select 'pourboires_par_serveur',
       case when exists (select 1 from pg_proc where proname='pourboires_par_serveur')
            then 'présente' else 'ABSENTE' end;

-- LE TEST QUI COMPTE — le tiroir doit tomber juste.
--   1. ouvrez une session avec 100 DT de fond ;
--   2. encaissez une note de 46 DT en espèces avec 4 DT de pourboire ;
--   3. `especes_attendues` doit valoir 150,000 — et non 146,000 :
-- select (caisse_rapport('<session>')->>'especes_attendues')::numeric;
--   4. `total_ventes` doit rester à 46,000 : un pourboire n'est pas une vente.
