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

/**
 * Origine déclarée dans OneSignal (Settings → Push & In-App → Web → Site URL).
 *
 * ⚠️ Une application OneSignal est verrouillée sur UNE SEULE origine. Chargée
 * ailleurs, le SDK refuse de s'initialiser :
 *
 *   « Can only be used on: https://… »
 *
 * On compare donc l'origine courante avant d'initialiser : en développement
 * (localhost), le push est simplement désactivé au lieu d'empiler des erreurs
 * en console. Pour tester le push en local, créez une SECONDE application
 * OneSignal pointant sur `http://localhost:3000` et renseignez son App ID via
 * NEXT_PUBLIC_ONESIGNAL_APP_ID dans `.env.local`, ainsi que l'origine
 * ci-dessous via NEXT_PUBLIC_ONESIGNAL_ORIGIN.
 */
export const ONESIGNAL_ORIGIN = (
  process.env.NEXT_PUBLIC_ONESIGNAL_ORIGIN ??
  "https://app-client-backoffice-swart.vercel.app"
).replace(/\/+$/, "");
