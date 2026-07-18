-- ============================================================
-- Jeux v2 — nouveaux jeux + gain lié à la performance.
-- Le montant reste décidé côté serveur (anti-triche) : le client
-- n'envoie qu'un SCORE de performance, la RPC le convertit en points
-- avec un plafond par jeu. 1 gain par jeu et par jour (inchangé).
-- À exécuter dans Supabase : SQL Editor → coller → Run.
-- (Remplace la fonction claim_game_reward de games.sql.)
-- ============================================================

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
  v_score int := greatest(coalesce(p_score, 0), 0);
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
    -- Jeux de chance : montant aléatoire (le score est ignoré).
    when 'spin'    then 10 + floor(random() * 491)::int            -- 10..500
    when 'scratch' then floor(random() * 151)::int                 -- 0..150
    -- Jeux d'adresse : le gain suit la performance (score plafonné).
    when 'quiz'    then least(v_score, 5) * 40                      -- 0..200 (bonnes réponses)
    when 'memory'  then greatest(50, least(round(v_score * 3.0)::int, 300))  -- score 0..100 → 50..300
    when 'taquin'  then greatest(40, least(round(v_score * 4.0)::int, 400))  -- score 0..100 → 40..400
    when 'tower'   then least(v_score, 20) * 25                     -- 0..500 (étages)
    when 'simon'   then least(v_score, 15) * 30                     -- 0..450 (longueur atteinte)
    when 'anagram' then least(v_score, 6) * 50                      -- 0..300 (mots trouvés)
    else 0
  end;

  -- Filet : un lot minimal pour les jeux de chance / d'essai (le quiz raté = 0).
  if v_awarded <= 0 and p_game not in ('quiz', 'anagram', 'tower', 'simon') then
    v_awarded := 10;
  end if;

  insert into game_plays (profile_id, game_key, points)
  values (v_uid, p_game, v_awarded);

  insert into points_transactions (profile_id, restaurant_id, type, points, label)
  values (v_uid, p_restaurant, 'earned', v_awarded, 'Jeu: ' || p_game);

  return jsonb_build_object('awarded', v_awarded, 'balance', points_balance(v_uid));
end $$;

grant execute on function claim_game_reward(text, uuid, int) to anon, authenticated;
