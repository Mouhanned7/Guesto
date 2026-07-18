-- ============================================================
-- Inscription client : capturer aussi le téléphone dans profiles.
-- Remplace handle_new_user() pour lire raw_user_meta_data->>'phone'.
-- À exécuter dans Supabase : SQL Editor → coller → Run. Idempotent.
-- ============================================================

create or replace function handle_new_user()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  insert into profiles (id, role, full_name, avatar_url, email, phone)
  values (
    new.id,
    coalesce((new.raw_user_meta_data ->> 'role')::user_role, 'client'),
    coalesce(new.raw_user_meta_data ->> 'full_name', new.raw_user_meta_data ->> 'name'),
    new.raw_user_meta_data ->> 'avatar_url',
    new.email,
    new.raw_user_meta_data ->> 'phone'
  )
  on conflict (id) do nothing;
  return new;
end $$;

-- Le trigger on_auth_user_created existe déjà et pointe vers cette fonction.
