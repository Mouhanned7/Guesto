-- ============================================================
-- Jeux de fidélité — 1 partie par jour et par jeu, points réels crédités.
-- À exécuter dans Supabase : SQL Editor → coller → Run.
-- ============================================================

-- Une ligne = une partie jouée par un utilisateur, un jour donné, un jeu donné.
create table if not exists game_plays (
  profile_id  uuid not null references profiles (id) on delete cascade,
  game_key    text not null,
  played_on   date not null default current_date,
  points      integer not null,
  created_at  timestamptz not null default now(),
  primary key (profile_id, game_key, played_on)
);

alter table game_plays enable row level security;

-- Chacun lit ses propres parties (pour savoir ce qui est déjà joué aujourd'hui).
drop policy if exists "parties : lecture de soi" on game_plays;
create policy "parties : lecture de soi" on game_plays
  for select using (profile_id = auth.uid());
-- Aucune policy d'écriture : seule la RPC security definer ci-dessous écrit.

-- ------------------------------------------------------------
-- RPC : réclamer la récompense d'un jeu.
-- Le montant est décidé ICI (serveur) — le client ne peut pas tricher.
-- Un seul gain par jeu et par jour. Renvoie { awarded, balance, already }.
-- ------------------------------------------------------------
create or replace function claim_game_reward(
  p_game text,
  p_restaurant uuid default null,
  p_score int default null
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_awarded int;
begin
  if v_uid is null then
    return jsonb_build_object('error', 'not_authenticated');
  end if;

  -- Déjà joué ce jeu aujourd'hui ?
  if exists (
    select 1 from game_plays
    where profile_id = v_uid and game_key = p_game and played_on = current_date
  ) then
    return jsonb_build_object('already', true, 'balance', points_balance(v_uid));
  end if;

  -- Gain calculé côté serveur, avec plafond par jeu.
  v_awarded := case p_game
    when 'spin'    then 10 + floor(random() * 491)::int          -- 10..500
    when 'quiz'    then least(greatest(coalesce(p_score, 0), 0), 5) * 40  -- 0..200
    when 'scratch' then floor(random() * 151)::int               -- 0..150
    when 'memory'  then 50 + floor(random() * 251)::int          -- 50..300
    else 0
  end;

  if v_awarded <= 0 and p_game <> 'quiz' then
    v_awarded := 10; -- filet : un lot minimal (sauf quiz raté = 0)
  end if;

  insert into game_plays (profile_id, game_key, points)
  values (v_uid, p_game, v_awarded);

  insert into points_transactions (profile_id, restaurant_id, type, points, label)
  values (v_uid, p_restaurant, 'earned', v_awarded, 'Jeu: ' || p_game);

  return jsonb_build_object('awarded', v_awarded, 'balance', points_balance(v_uid));
end $$;

grant execute on function claim_game_reward(text, uuid, int) to anon, authenticated;
