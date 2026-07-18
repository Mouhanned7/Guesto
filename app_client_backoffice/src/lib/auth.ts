/**
 * Auth du back-office = Supabase Auth (cookies gérés par @supabase/ssr).
 * - Connexion : `login` dans auth-actions.ts (signInWithPassword + rôle owner)
 * - Garde de route : src/proxy.ts (rafraîchit la session et protège /admin/*)
 * - Lecture de session : src/lib/session.ts
 *
 * Ce module ne garde que des constantes importables côté client.
 */

/** Compte de démo créé par supabase/seed.sql — affiché sur l'écran de connexion. */
export const DEMO_HINT = { email: "owner1@guesto.tn", password: "guesto123" };
