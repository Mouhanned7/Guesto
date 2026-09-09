-- ============================================================
-- Guesto — FOND DE CAISSE, RAPPORTS X ET Z
-- ------------------------------------------------------------
-- C'est le cœur d'une caisse, et il manquait entièrement. Aujourd'hui, un
-- restaurateur ne peut pas répondre à la seule question qui compte en fin de
-- service : « est-ce que l'argent dans le tiroir correspond aux ventes ? »
--
--   OUVERTURE  → on déclare le FOND DE CAISSE (la monnaie de départ)
--   RAPPORT X  → photographie en cours de service, SANS clôturer. Rejouable
--                autant de fois qu'on veut.
--   RAPPORT Z  → clôture. Numéroté, horodaté, NON REJOUABLE. C'est lui qui
--                fait foi.
--
-- ── POURQUOI LE Z EST FIGÉ, ET PAS RECALCULÉ ───────────────────────────────
-- Les totaux sont ÉCRITS dans la session à la clôture, pas recalculés à
-- l'affichage. Un Z qui se recalculerait changerait de valeur si une commande
-- était modifiée après coup — et un rapport de caisse qui bouge n'est pas un
-- rapport de caisse. Même raisonnement que `order_items.unit_price` : on fige
-- ce qui fait foi.
--
-- ── LES MOUVEMENTS D'ESPÈCES HORS VENTE ────────────────────────────────────
-- Achat de pain, pourboire retiré, appoint de monnaie : sans eux, l'écart
-- constaté au comptage est incompréhensible et on finit par ne plus le
-- regarder.
--
-- IDEMPOTENT : relançable sans risque.
-- ============================================================

create table if not exists caisse_sessions (
  id             uuid primary key default gen_random_uuid(),
  restaurant_id  uuid not null references restaurants(id) on delete cascade,

  -- Numéro de Z, séquentiel PAR RESTAURANT. Attribué à la clôture seulement :
  -- une session ouverte n'a pas encore de numéro.
  numero_z       integer,

  ouverte_le     timestamptz not null default now(),
  ouverte_par    uuid references profiles(id),
  fond_initial   numeric(10,3) not null default 0 check (fond_initial >= 0),

  fermee_le      timestamptz,
  fermee_par     uuid references profiles(id),

  -- Ce que le caissier a COMPTÉ dans le tiroir à la clôture.
  especes_comptees numeric(10,3),

  -- ---- Totaux FIGÉS à la clôture (voir en-tête) ----
  total_ventes     numeric(12,3),
  total_especes    numeric(12,3),
  total_autres     numeric(12,3),
  nb_commandes     integer,
  -- Ventilation TVA du service, une entrée par taux : [{taux, base_ht, tva, ttc}]
  ventilation_tva  jsonb,

  note           text,
  created_at     timestamptz not null default now()
);

create index if not exists caisse_sessions_resto_idx on caisse_sessions(restaurant_id, ouverte_le desc);

-- UNE SEULE session ouverte à la fois par restaurant.
--
-- Deux sessions ouvertes en parallèle, ce sont deux Z qui se disputent les
-- mêmes commandes — et un écart de caisse que personne ne saura expliquer.
create unique index if not exists caisse_sessions_une_seule_ouverte
  on caisse_sessions(restaurant_id)
  where fermee_le is null;

comment on table caisse_sessions is
  'Service de caisse : fond initial, clôture Z numérotée, totaux figés au moment de la clôture.';

-- ---------------------------------------------------------------------------
-- Mouvements d'espèces hors ventes
-- ---------------------------------------------------------------------------
create table if not exists caisse_mouvements (
  id           uuid primary key default gen_random_uuid(),
  session_id   uuid not null references caisse_sessions(id) on delete cascade,
  -- 'entree' = on met de l'argent dans le tiroir · 'sortie' = on en retire
  sens         text not null check (sens in ('entree', 'sortie')),
  montant      numeric(10,3) not null check (montant > 0),
  motif        text not null,
  cree_par     uuid references profiles(id),
  created_at   timestamptz not null default now()
);

create index if not exists caisse_mouvements_session_idx on caisse_mouvements(session_id);

comment on table caisse_mouvements is
  'Entrées/sorties d''espèces hors ventes (achat de pain, retrait de pourboire, appoint).';

-- ---------------------------------------------------------------------------
-- RLS — l'owner et l'équipe Guesto, personne d'autre
-- ---------------------------------------------------------------------------
alter table caisse_sessions enable row level security;
alter table caisse_mouvements enable row level security;

drop policy if exists "caisse : owner" on caisse_sessions;
create policy "caisse : owner" on caisse_sessions
  for all using (is_owner_of(restaurant_id)) with check (is_owner_of(restaurant_id));

drop policy if exists "caisse : admin" on caisse_sessions;
create policy "caisse : admin" on caisse_sessions
  for all using (is_admin()) with check (is_admin());

drop policy if exists "mouvements : owner" on caisse_mouvements;
create policy "mouvements : owner" on caisse_mouvements
  for all
  using (exists (select 1 from caisse_sessions s
                  where s.id = caisse_mouvements.session_id
                    and (is_owner_of(s.restaurant_id) or is_admin())))
  with check (exists (select 1 from caisse_sessions s
                       where s.id = caisse_mouvements.session_id
                         and (is_owner_of(s.restaurant_id) or is_admin())));

-- ---------------------------------------------------------------------------
-- Le rapport : X (en cours) comme Z (clôture)
-- ---------------------------------------------------------------------------
-- La MÊME fonction sert aux deux : un X est un Z qu'on ne fige pas. Deux
-- calculs distincts finiraient par diverger, et le X cesserait d'annoncer ce
-- que le Z va constater — c'est précisément ce qu'on lui demande.
--
-- Ne comptent que les commandes PAYÉES pendant la session. Une commande en
-- cours n'est pas une vente.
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
  v_nb         integer := 0;
  v_entrees    numeric(12,3) := 0;
  v_sorties    numeric(12,3) := 0;
  v_tva        jsonb := '[]'::jsonb;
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

  -- Par moyen de paiement : c'est la ligne « espèces » qu'on comparera au
  -- comptage du tiroir. Le reste (carte…) ne s'y trouve pas.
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
    -- CE QUI DEVRAIT ÊTRE DANS LE TIROIR. C'est le seul chiffre que le
    -- caissier compare à ce qu'il compte.
    'especes_attendues', v_s.fond_initial + v_especes + v_entrees - v_sorties,
    'especes_comptees',  v_s.especes_comptees,
    'ecart',
      case when v_s.especes_comptees is null then null
           else v_s.especes_comptees - (v_s.fond_initial + v_especes + v_entrees - v_sorties)
      end,
    'ventilation_tva', v_tva
  );
end $$;

revoke all on function caisse_rapport(uuid) from public;
grant execute on function caisse_rapport(uuid) to authenticated;

-- ---------------------------------------------------------------------------
-- La clôture
-- ---------------------------------------------------------------------------
-- Le numéro de Z et les totaux sont posés ICI, en une transaction. Un Z ne se
-- rejoue pas : une session déjà fermée est refusée.
create or replace function caisse_cloturer(p_session uuid, p_comptees numeric, p_note text default null)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_s       caisse_sessions%rowtype;
  v_rapport jsonb;
  v_numero  integer;
begin
  select * into v_s from caisse_sessions where id = p_session for update;
  if not found then
    raise exception 'Session de caisse introuvable.';
  end if;
  if not is_owner_of(v_s.restaurant_id) then
    raise exception 'Clôture réservée au responsable du restaurant.';
  end if;
  if v_s.fermee_le is not null then
    raise exception 'Cette session est déjà clôturée (Z n°%).', v_s.numero_z;
  end if;

  -- Numéro séquentiel par restaurant. `for update` plus haut sérialise deux
  -- clôtures simultanées, qui prendraient sinon le même numéro.
  select coalesce(max(numero_z), 0) + 1 into v_numero
    from caisse_sessions where restaurant_id = v_s.restaurant_id;

  -- On calcule AVANT de fermer : `caisse_rapport` borne à `fermee_le` quand
  -- elle existe, et on veut le décompte jusqu'à maintenant.
  update caisse_sessions
     set fermee_le = now(),
         fermee_par = auth.uid(),
         especes_comptees = p_comptees,
         note = p_note,
         numero_z = v_numero
   where id = p_session;

  v_rapport := caisse_rapport(p_session);

  -- Les totaux sont FIGÉS : le Z ne doit pas changer si une commande est
  -- modifiée demain.
  update caisse_sessions
     set total_ventes    = (v_rapport->>'total_ventes')::numeric,
         total_especes   = (v_rapport->>'total_especes')::numeric,
         total_autres    = (v_rapport->>'total_autres')::numeric,
         nb_commandes    = (v_rapport->>'nb_commandes')::integer,
         ventilation_tva = v_rapport->'ventilation_tva'
   where id = p_session;

  return v_rapport;
end $$;

revoke all on function caisse_cloturer(uuid, numeric, text) from public;
grant execute on function caisse_cloturer(uuid, numeric, text) to authenticated;

-- ============================================================
-- Vérification
-- ============================================================
--   -- 1. Ouvrir un service (remplacez le slug) :
--   --   insert into caisse_sessions (restaurant_id, ouverte_par, fond_initial)
--   --   select id, auth.uid(), 100 from restaurants where slug = '...'
--   --   returning id, ouverte_le;
--
--   -- 2. Rapport X — rejouable autant qu'on veut, ne clôture rien :
--   select jsonb_pretty(caisse_rapport('<uuid-session>'));
--
--   -- 3. UNE SEULE session ouverte : ce second insert DOIT échouer.
--   --   insert into caisse_sessions (restaurant_id, fond_initial)
--   --   select id, 50 from restaurants where slug = '...';
--   --   → duplicate key value violates unique constraint
--
--   -- 4. Clôture (Z) :
--   select jsonb_pretty(caisse_cloturer('<uuid-session>', 342.500, 'RAS'));
--
--   -- 5. LE CONTRÔLE QUI COMPTE : l'écart.
--   --    especes_attendues = fond + encaissements espèces + entrées − sorties
--   --    ecart = comptées − attendues.  0 = la caisse tombe juste.
--
--   -- 6. Un Z ne se rejoue pas : ceci DOIT lever une exception.
--   --   select caisse_cloturer('<uuid-session>', 342.500);
--
--   -- 7. Les Z d'un restaurant, dans l'ordre :
--   select numero_z, fermee_le, total_ventes, total_especes, especes_comptees,
--          especes_comptees - (fond_initial + total_especes) as ecart_brut
--     from caisse_sessions
--    where fermee_le is not null
--    order by numero_z desc limit 20;
-- ============================================================
