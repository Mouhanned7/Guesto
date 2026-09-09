-- ===========================================================================
-- Moyens de paiement multiples et PARTAGE DE NOTE
-- ===========================================================================
-- À jouer dans le SQL Editor de Supabase. Idempotent.
--
-- ⚠️ SI LA PREMIÈRE SECTION ÉCHOUE avec « ALTER TYPE ... cannot run inside a
-- transaction block », exécutez SEULEMENT les trois `alter type` ci-dessous,
-- puis relancez le fichier entier. PostgreSQL 12+ les accepte dans une
-- transaction, mais certains clients SQL enveloppent tout le script.
--
-- ── Ce qui manquait ────────────────────────────────────────────────────────
-- `payments` portait déjà `provider`, `amount` et `state` : le modèle était à
-- moitié là. Il manquait trois choses, et ce sont elles qui font le quotidien
-- d'un service :
--   · les MOYENS réels d'un restaurant tunisien — carte au TPE, chèque
--     restaurant, virement — là où l'enum s'arrêtait aux paiements en ligne ;
--   · le RÈGLEMENT PARTIEL, donc plusieurs paiements sur une même note ;
--   · le PARTAGE : qui paie quoi, quand six personnes se répartissent l'addition.
--
-- ── L'invariant qui compte ─────────────────────────────────────────────────
-- **Le montant dû se recalcule EN BASE à chaque encaissement.** Jamais une
-- accumulation venue de l'interface : deux caissiers sur deux postes, ou le
-- même caissier qui double-clique, encaisseraient deux fois la même table. La
-- fonction `encaisser` relit le total et la somme des règlements dans la même
-- transaction, puis refuse tout dépassement.
-- ===========================================================================

-- ---------------------------------------------------------------------------
-- 1. Les moyens de paiement réels
-- ---------------------------------------------------------------------------
-- `cash` existait déjà. On ajoute ce qu'un restaurant encaisse vraiment au
-- comptoir. Les valeurs ne sont PAS utilisées plus bas dans ce script (les
-- fonctions les reçoivent en `text` et castent à l'exécution) : c'est ce qui
-- rend l'ajout et l'usage compatibles dans un même fichier.
alter type payment_provider add value if not exists 'card';
alter type payment_provider add value if not exists 'cheque_resto';
alter type payment_provider add value if not exists 'virement';

-- ---------------------------------------------------------------------------
-- 2. Qui a payé, qui a encaissé
-- ---------------------------------------------------------------------------
alter table payments
  add column if not exists participant_id uuid references order_participants(id) on delete set null,
  add column if not exists encaisse_par   uuid references servers(id) on delete set null,
  add column if not exists nom_encaisseur text,
  add column if not exists note           text;

comment on column payments.participant_id is
  'Le CONVIVE qui règle cette part, quand la note est partagée. Null = règlement de la note entière.';
comment on column payments.encaisse_par is
  'Le membre du personnel identifié au PIN. Sans lui, tout est attribué au compte connecté — le patron.';

create index if not exists payments_order_idx on payments(order_id, state);

-- ---------------------------------------------------------------------------
-- 3. Ce qui reste dû — la seule source de vérité
-- ---------------------------------------------------------------------------
-- Seuls les règlements `succeeded` sont déduits. Un paiement en ligne
-- `pending` n'est PAS de l'argent reçu : le déduire laisserait partir un
-- client dont la transaction échoue ensuite.
create or replace function montant_restant(p_order uuid)
returns numeric
language sql
stable
security definer
set search_path = public
as $$
  select greatest(
           coalesce((select total_amount from orders where id = p_order), 0)
           - coalesce((select sum(amount) from payments
                        where order_id = p_order and state = 'succeeded'), 0),
           0);
$$;

-- ---------------------------------------------------------------------------
-- 4. La RÉPARTITION de la note, convive par convive
-- ---------------------------------------------------------------------------
-- C'est ce qui rend le partage utilisable : chacun voit SA part, calculée sur
-- SES plats. `order_participants` porte déjà le nom saisi à table — on s'en
-- sert plutôt que de demander au caissier de refaire l'addition de tête.
--
-- Les lignes sans convive (saisies par le serveur, ou commandées avant que
-- quiconque se nomme) forment un lot à part, `participant_id` à null. Les
-- ignorer ferait une somme des parts inférieure à la note, et le partage ne
-- tomberait jamais juste.
--
-- La remise de note se répartit AU PRORATA des parts : une remise de 10 DT sur
-- une note de 100 allège chaque convive de 10 % de sa part, ce qui est la seule
-- répartition que personne ne conteste à table.
create or replace function note_repartition(p_order uuid)
returns table (
  participant_id uuid,
  nom            text,
  du             numeric(12,3),
  regle          numeric(12,3),
  restant        numeric(12,3)
)
language sql
stable
security definer
set search_path = public
as $$
  with lignes as (
    select i.participant_id,
           sum(case when coalesce(i.offert, false) then 0
                    else greatest(i.unit_price * i.qty - coalesce(i.remise_montant, 0), 0)
               end) as brut
      from order_items i
     where i.order_id = p_order
       and coalesce(to_jsonb(i) ->> 'item_status', 'accepted') <> 'rejected'
     group by i.participant_id
  ),
  total as (select coalesce(sum(brut), 0) as s from lignes),
  remise as (select coalesce(remise_montant, 0) as r from orders where id = p_order),
  parts as (
    select l.participant_id,
           case when t.s > 0 then round(l.brut - rm.r * l.brut / t.s, 3) else 0 end as du
      from lignes l cross join total t cross join remise rm
  ),
  regles as (
    select p.participant_id, coalesce(sum(p.amount), 0) as regle
      from payments p
     where p.order_id = p_order and p.state = 'succeeded'
     group by p.participant_id
  )
  select parts.participant_id,
         coalesce(op.display_name, 'Sans convive') as nom,
         parts.du,
         coalesce(r.regle, 0) as regle,
         greatest(parts.du - coalesce(r.regle, 0), 0) as restant
    from parts
    left join order_participants op on op.id = parts.participant_id
    left join regles r on r.participant_id is not distinct from parts.participant_id
   order by (parts.participant_id is null), nom;
$$;

-- ---------------------------------------------------------------------------
-- 5. ENCAISSER
-- ---------------------------------------------------------------------------
-- Renvoie ce qu'il RESTE après ce règlement — la seule valeur dont l'interface
-- a besoin, et la seule qui ne puisse pas être périmée.
create or replace function encaisser(
  p_order       uuid,
  p_moyen       text,
  p_montant     numeric default null,
  p_participant uuid    default null,
  p_note        text    default null,
  p_server      uuid    default null,
  p_nom         text    default null
)
returns numeric
language plpgsql
security definer
set search_path = public
as $$
declare
  v_resto   uuid;
  v_statut  text;
  v_restant numeric(12,3);
  v_montant numeric(12,3);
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

  if v_montant <= 0 then
    raise exception 'Le montant doit être supérieur à zéro.';
  end if;
  -- On REFUSE de dépasser plutôt que d'absorber la différence : un excédent
  -- silencieux est un écart de caisse que personne ne retrouve le soir. Le
  -- pourboire, lui, n'est pas un règlement — il ne passe pas par ici.
  if v_montant > v_restant then
    raise exception 'Le montant dépasse ce qui reste dû (% DT).', v_restant;
  end if;

  insert into payments
    (order_id, restaurant_id, provider, state, amount, settled_at,
     participant_id, encaisse_par, nom_encaisseur, note)
  values
    (p_order, v_resto, p_moyen::payment_provider, 'succeeded', v_montant, now(),
     p_participant, p_server, p_nom, nullif(btrim(coalesce(p_note, '')), ''));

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
    format('%s%s', p_moyen, case when p_participant is null then '' else ' · part d''un convive' end),
    p_server, p_nom);

  return v_restant;
end $$;

-- ---------------------------------------------------------------------------
-- 6. ANNULER un règlement saisi par erreur
-- ---------------------------------------------------------------------------
-- Indispensable, précisément PARCE QUE `encaisser` refuse tout dépassement :
-- sans marche arrière, une erreur de saisie bloquerait la note. Le règlement
-- n'est pas supprimé — il passe en `refunded` et reste au journal. Effacer une
-- ligne de caisse, même fausse, c'est ce qu'on ne fait jamais.
create or replace function annuler_encaissement(
  p_payment uuid,
  p_motif   text,
  p_server  uuid default null,
  p_nom     text default null
)
returns numeric
language plpgsql
security definer
set search_path = public
as $$
declare
  v_resto   uuid;
  v_order   uuid;
  v_montant numeric(12,3);
  v_restant numeric(12,3);
begin
  if p_motif is null or btrim(p_motif) = '' then
    raise exception 'Le motif est obligatoire pour annuler un règlement.';
  end if;

  select restaurant_id, order_id, amount into v_resto, v_order, v_montant
    from payments where id = p_payment and state = 'succeeded';

  if v_resto is null then
    raise exception 'Règlement introuvable, ou déjà annulé.';
  end if;
  if not _peut_geste_caisse(v_resto) then
    raise exception 'Vous n''avez pas le droit d''annuler ce règlement.';
  end if;

  update payments set state = 'refunded' where id = p_payment;

  v_restant := montant_restant(v_order);
  update orders
     set payment_status = case when v_restant <= 0 then 'paid'
                               when v_restant < total_amount then 'partial'
                               else 'unpaid' end
   where id = v_order;

  perform _journaliser(v_resto, 'annulation', v_order, v_montant,
                       format('règlement annulé : %s', btrim(p_motif)), p_server, p_nom);
  return v_restant;
end $$;

-- ---------------------------------------------------------------------------
-- 7. Droits
-- ---------------------------------------------------------------------------
revoke all on function montant_restant(uuid) from public;
grant execute on function montant_restant(uuid) to anon, authenticated;

revoke all on function note_repartition(uuid) from public;
grant execute on function note_repartition(uuid) to anon, authenticated;

revoke all on function encaisser(uuid, text, numeric, uuid, text, uuid, text) from public;
grant execute on function encaisser(uuid, text, numeric, uuid, text, uuid, text) to authenticated;

revoke all on function annuler_encaissement(uuid, text, uuid, text) from public;
grant execute on function annuler_encaissement(uuid, text, uuid, text) to authenticated;

notify pgrst, 'reload schema';

-- ===========================================================================
-- Vérification
-- ===========================================================================
select 'payments.participant_id' as objet,
       case when exists (select 1 from information_schema.columns
                          where table_name='payments' and column_name='participant_id')
            then 'présente' else 'ABSENTE' end as etat
union all select 'montant_restant',
       case when exists (select 1 from pg_proc where proname='montant_restant')
            then 'présente' else 'ABSENTE' end
union all select 'note_repartition',
       case when exists (select 1 from pg_proc where proname='note_repartition')
            then 'présente' else 'ABSENTE' end
union all select 'encaisser',
       case when exists (select 1 from pg_proc where proname='encaisser')
            then 'présente' else 'ABSENTE' end
union all select 'annuler_encaissement',
       case when exists (select 1 from pg_proc where proname='annuler_encaissement')
            then 'présente' else 'ABSENTE' end;

-- Les moyens disponibles (doit contenir card, cheque_resto, virement) :
select enumlabel from pg_enum
 where enumtypid = 'payment_provider'::regtype order by enumsortorder;

-- LE TEST QUI COMPTE — le double encaissement.
--   1. sur une note de 100 DT, encaisser 60 en carte ;
--   2. depuis un SECOND onglet resté sur l'ancien affichage, tenter d'encaisser
--      100 en espèces → doit être REFUSÉ (« dépasse ce qui reste dû »), et non
--      accepté en portant le total encaissé à 160.
-- select montant_restant('<uuid>');
