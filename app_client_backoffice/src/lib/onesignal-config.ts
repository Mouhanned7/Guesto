/**
 * Configuration OneSignal (notifications push).
 *
 * ⚠️ C'EST ICI QU'ON RENSEIGNE L'IDENTIFIANT DE L'APPLICATION.
 * Créez une app sur https://dashboard.onesignal.com (plateforme « Web Push »
 * pour les deux apps web, « Android/iOS » pour l'App Serveur Flutter), puis
 * copiez l'App ID ci-dessous — ou définissez NEXT_PUBLIC_ONESIGNAL_APP_ID
 * dans .env, qui a la priorité.
 *
 * L'App ID est PUBLIC (il part dans le navigateur). La clé REST, elle, est
 * SECRÈTE : elle ne vit que côté serveur (Edge Function Supabase), jamais ici.
 */
export const ONESIGNAL_APP_ID =
  process.env.NEXT_PUBLIC_ONESIGNAL_APP_ID ??
  "cca86234-8df6-48a2-a7ab-51ce0b567045";

/** Le push est actif seulement si un App ID est renseigné. */
export const pushEnabled = ONESIGNAL_APP_ID.length > 0;
