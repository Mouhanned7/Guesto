/**
 * Edge Function Supabase — `notifications` → push OneSignal.
 *
 * Point d'envoi UNIQUE des trois apps. Chaque ligne insérée dans la table
 * `notifications` (par les triggers du cycle de commande, de paiement ou de
 * vérification d'identité) devient un push adressé à `profile_id` :
 *
 *   client  → « Commande confirmée », « En préparation », « Servie », « Payée »
 *   serveur → « Nouvelle commande », « Demande d'encaissement », « Identité vérifiée »
 *   owner   → « Commande confirmée »
 *
 * Le ciblage se fait par `external_id` = l'uuid Supabase du profil, que les
 * SDK renseignent via `OneSignal.login(userId)` (web) et
 * `OneSignal.login(serverId)` (Flutter).
 *
 * ── Déploiement ────────────────────────────────────────────────────────────
 *   supabase secrets set ONESIGNAL_APP_ID=xxxx ONESIGNAL_REST_API_KEY=yyyy
 *   supabase functions deploy push-notification --no-verify-jwt
 *
 * ── Branchement ────────────────────────────────────────────────────────────
 *   Dashboard → Database → Webhooks → Create :
 *     Table  : notifications
 *     Events : INSERT
 *     Type   : Supabase Edge Function → push-notification
 *
 * La clé REST reste côté serveur : elle n'apparaît jamais dans les apps.
 */

/**
 * Version du code déployé. Renvoyée dans chaque réponse : si vous ne la voyez
 * pas apparaître après un déploiement, c'est que l'ANCIENNE version tourne
 * encore (déploiement non effectué ou échoué).
 */
const FUNCTION_VERSION = "2026-08-28.9";

const ONESIGNAL_APP_ID = (Deno.env.get("ONESIGNAL_APP_ID") ?? "").trim();
// `.trim()` : une clé copiée-collée traîne souvent une espace ou un retour à
// la ligne — invisible à l'œil, mais suffisant pour un refus 401.
const ONESIGNAL_REST_API_KEY = (Deno.env.get("ONESIGNAL_REST_API_KEY") ?? "").trim();

/**
 * Empreinte NON SENSIBLE de la clé, pour diagnostiquer un 401 sans jamais
 * exposer le secret : longueur, 4 premiers caractères, et détection de la
 * confusion la plus fréquente — avoir collé l'App ID (un UUID) à la place de
 * la clé API.
 */
function keyFingerprint() {
  const k = ONESIGNAL_REST_API_KEY;
  const looksLikeUuid = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i.test(k);
  return {
    length: k.length,
    starts_with: k.slice(0, 4),
    // Deux pièges classiques, signalés explicitement.
    looks_like_app_id: looksLikeUuid || k === ONESIGNAL_APP_ID,
    hint: looksLikeUuid
      ? "La valeur ressemble à un App ID (UUID), pas à une clé API. Recopiez la REST/App API Key."
      : k.length < 20
        ? "Clé anormalement courte — probablement tronquée."
        : undefined,
  };
}

/** Ligne `notifications` telle qu'envoyée par le webhook Supabase. */
interface NotificationRow {
  id: string;
  profile_id: string | null;
  kind: string | null;
  title: string | null;
  body: string | null;
  meta: Record<string, unknown> | null;
}

interface WebhookPayload {
  type: "INSERT" | "UPDATE" | "DELETE";
  table: string;
  record: NotificationRow | null;
}

/**
 * Adresse publique du site, utilisée pour construire les liens des push.
 *
 * ⚠️ OneSignal REFUSE les chemins relatifs : « Option Begin your notification
 * web_url with http:// or https ». Le lien doit donc être ABSOLU.
 *
 * Configurable : `supabase secrets set SITE_URL=https://www.guesto-service.com`.
 * Le repli reste `localhost` : un secret oublié doit sauter aux yeux au premier
 * test, pas envoyer silencieusement les clients vers une adresse périmée.
 */
const SITE_URL = (Deno.env.get("SITE_URL") ?? "http://localhost:3000")
  .trim()
  .replace(/\/+$/, "");

/** Lien ABSOLU ouvert au clic sur le push, selon l'app destinataire. */
function deepLink(row: NotificationRow): string | undefined {
  const meta = row.meta ?? {};
  const orderId = typeof meta.order_id === "string" ? meta.order_id : null;
  const audience = typeof meta.audience === "string" ? meta.audience : null;

  const restaurantId = typeof meta.restaurant_id === "string" ? meta.restaurant_id : null;
  const serverId = typeof meta.server_id === "string" ? meta.server_id : null;

  // Fil support à destination d'un SERVEUR : pas d'URL web — l'app Flutter
  // route elle-même vers /support d'après le meta (un web_url pointerait vers
  // un site où le serveur n'a pas de compte).
  if (audience === "server") return undefined;

  const path =
    audience === "client"
      ? row.kind === "message"
        ? "/messages"
        : "/panier"
      : // Chat interne restaurant/serveur ↔ équipe Guesto (support_messages).
        audience === "admin"
        ? serverId
          ? `/superadmin/messages?serveur=${serverId}`
          : `/superadmin/messages${restaurantId ? `?resto=${restaurantId}` : ""}`
        : audience === "owner"
          ? "/admin/contact"
          : orderId
            ? `/admin/tables?commande=${orderId}`
            : row.kind === "invitation"
              ? "/admin/serveurs"
              : null;

  return path ? `${SITE_URL}${path}` : undefined;
}

/**
 * CANAL ANDROID de l'App Serveur — c'est lui qui porte le SON.
 *
 * Depuis Android 8, une notification affichée par le système sonne selon son
 * canal, pas selon le message : `android_sound` n'a plus d'effet. Les jingles
 * de Guesto ne s'entendaient donc que l'application ouverte, jouée par elle
 * (`lib/data/notification_sounds.dart`) — or un serveur en salle a le téléphone
 * en poche, application fermée.
 *
 * Les canaux sont déclarés côté natif dans `GuestoApplication.kt`. Ce choix-ci
 * MIROITE exactement `NotificationSounds.forNotification` : même ordre, mêmes
 * mots-clés. Si vous touchez à l'un, touchez à l'autre — sinon le même
 * événement sonnera différemment selon que l'app est ouverte ou fermée.
 *
 * ⚠️ Le TITRE émis par le trigger SQL est le contrat. Le renommer côté base
 * change le son.
 *
 * Sans effet ailleurs : le push web (client, back-office) ignore ce champ, et
 * une version de l'app antérieure à ces canaux retombe sur celui de OneSignal
 * — elle sonne comme avant, elle ne perd pas ses notifications.
 */
function androidChannel(row: NotificationRow): string {
  const t = (row.title ?? "").toLowerCase();
  const kind = row.kind ?? "";

  if (t.includes("ajout à valider")) return "guesto_commande_v1";
  // « encaisse » couvre « Demande d'encaissement », le titre réellement émis.
  if (
    t.includes("paiement") ||
    t.includes("régler") ||
    t.includes("addition") ||
    t.includes("encaisse")
  ) {
    return "guesto_paiement_v1";
  }
  if (t.includes("message") || kind === "chat") return "guesto_message_v1";
  if (t.includes("nouvelle commande")) return "guesto_commande_v1";
  // « servie » : ancien libellé, encore émis par les bases où le patch de
  // renommage n'a pas été rejoué.
  if (t.includes("prête") || t.includes("pret") || t.includes("servie")) {
    return "guesto_pret_v1";
  }
  if (t.includes("commande") || t.includes("préparation")) return "guesto_statut_v1";
  return "guesto_info_v1";
}

Deno.serve(async (req) => {
  if (req.method !== "POST") {
    return new Response("Method Not Allowed", { status: 405 });
  }

  if (!ONESIGNAL_APP_ID || !ONESIGNAL_REST_API_KEY) {
    // Push non configuré : on ne fait pas échouer l'insertion en base.
    console.warn("OneSignal non configuré — push ignoré.");
    return new Response(JSON.stringify({ skipped: "not_configured" }), {
      headers: { "Content-Type": "application/json" },
    });
  }

  let payload: WebhookPayload;
  try {
    payload = await req.json();
  } catch {
    return new Response("Corps JSON invalide", { status: 400 });
  }

  const row = payload.record;
  if (payload.type !== "INSERT" || !row?.profile_id) {
    return new Response(JSON.stringify({ skipped: "no_target" }), {
      headers: { "Content-Type": "application/json" },
    });
  }

  const url = deepLink(row);
  const payloadBody = JSON.stringify({
    app_id: ONESIGNAL_APP_ID,
    // Cible l'utilisateur par son uuid Supabase (external_id).
    include_aliases: { external_id: [row.profile_id] },
    target_channel: "push",
    headings: { fr: row.title ?? "Guesto", en: row.title ?? "Guesto" },
    contents: { fr: row.body ?? "", en: row.body ?? "" },
    // Données utiles à l'app pour router l'utilisateur au clic.
    data: {
      notification_id: row.id,
      kind: row.kind,
      ...(row.meta ?? {}),
    },
    // `web_url` uniquement (URL absolue) : `app_url` attend un DEEP LINK
    // d'application mobile, pas une URL web — l'App Serveur Flutter route
    // l'utilisateur elle-même à partir du champ `data` ci-dessus.
    ...(url ? { web_url: url } : {}),

    // ---- Alerte SONORE -----------------------------------------------
    // Une commande qui arrive doit s'entendre : le personnel ne regarde pas
    // l'écran en permanence, et le téléphone reste en poche.
    //
    // ANDROID : le son vient du CANAL, déclaré dans l'app
    // (`GuestoApplication.kt`, fichiers dans res/raw/). C'est ce qui fait
    // sonner le bon jingle APPLICATION FERMÉE — le champ `android_sound`
    // ci-dessous n'a plus d'effet depuis Android 8, il ne reste que pour les
    // rares appareils antérieurs.
    existing_android_channel_id: androidChannel(row),
    android_sound: "default",
    // iOS : un son personnalisé doit être EMBARQUÉ dans le bundle et au format
    // aiff/wav/caf — nos jingles sont des MP3, qu'iOS refuse. Son système en
    // attendant que l'app iOS existe.
    ios_sound: "default",
    // Priorité haute : l'alerte perce le mode économie d'énergie d'Android et
    // s'affiche immédiatement (sinon elle peut être différée de plusieurs
    // minutes — inacceptable pour une commande en salle).
    priority: 10,
    android_visibility: 1,
  });

  const send = (scheme: "Key" | "Basic") =>
    fetch("https://api.onesignal.com/notifications", {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
        Authorization: `${scheme} ${ONESIGNAL_REST_API_KEY}`,
      },
      body: payloadBody,
    });

  // OneSignal a deux générations de clés, avec des schémas d'autorisation
  // DIFFÉRENTS :
  //   • App API Key (depuis nov. 2024) → « Key <clé> »
  //   • Legacy REST API Key            → « Basic <clé> »
  // Impossible de les distinguer de façon fiable à l'œil : on tente le format
  // moderne, et on rejoue en Basic si l'authentification est refusée.
  let response = await send("Key");
  let scheme = "Key";
  if (response.status === 401) {
    response = await send("Basic");
    scheme = "Basic";
  }

  const result = await response.text();

  // ⚠️ OneSignal répond 200 même quand la notification n'atteint PERSONNE
  // (« All included players are not subscribed »). Se fier au seul code HTTP
  // ferait croire à un envoi réussi. On inspecte donc le corps : un tableau
  // `errors` non vide, ou un `id` vide, signifient qu'aucun appareil n'a été
  // touché.
  let delivered = response.ok;
  let reason: string | undefined;
  try {
    const parsed = JSON.parse(result) as {
      id?: string;
      errors?: string[] | Record<string, unknown>;
    };
    const errors = Array.isArray(parsed.errors) ? parsed.errors : undefined;
    if (errors?.length) {
      delivered = false;
      reason = errors[0];
    } else if (response.ok && !parsed.id) {
      delivered = false;
      reason = "OneSignal n'a créé aucune notification (aucun destinataire).";
    }
  } catch {
    // Réponse non JSON : on s'en tient au code HTTP.
  }

  if (!delivered) {
    // On journalise sans renvoyer d'erreur : un push raté ne doit jamais
    // empêcher l'enregistrement de la notification en base.
    console.error("Push non délivré", response.status, result);
  }

  return new Response(
    JSON.stringify({
      v: FUNCTION_VERSION,
      // `sent` reflète une VRAIE délivrance, pas seulement un HTTP 200.
      sent: delivered,
      status: response.status,
      scheme,
      target: row.profile_id,
      ...(reason ? { reason } : {}),
      // Aide au diagnostic uniquement en cas de refus d'authentification.
      ...(response.status === 401 ? { key: keyFingerprint() } : {}),
      // Réponse brute de OneSignal, visible dans `net._http_response.content`.
      onesignal: result.slice(0, 300),
    }),
    { headers: { "Content-Type": "application/json" } },
  );
});
