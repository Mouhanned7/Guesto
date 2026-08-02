"use client";

import Script from "next/script";
import { useCallback, useEffect, useRef, useState } from "react";
import { createClient } from "@/lib/supabase/client";
import { ONESIGNAL_APP_ID, ONESIGNAL_ORIGIN, pushEnabled } from "@/lib/onesignal-config";

/**
 * Notifications push web (OneSignal) pour l'App Client et le back-office.
 *
 * Deux responsabilités :
 *  1. charger et initialiser le SDK OneSignal ;
 *  2. rattacher l'abonnement à l'utilisateur Supabase connecté via
 *     `login(external_id)` — c'est cet identifiant qui permet à l'Edge
 *     Function d'envoyer un push à LA bonne personne (le serveur d'une table,
 *     l'owner du restaurant, le client qui suit sa commande).
 *
 * Sans App ID configuré, le composant ne rend rien : l'app fonctionne
 * normalement, simplement sans push.
 */

type OneSignalApi = {
  init: (options: Record<string, unknown>) => Promise<void>;
  login: (externalId: string) => Promise<void>;
  logout: () => Promise<void>;
  Notifications: {
    permission: boolean;
    requestPermission: () => Promise<void>;
  };
};

declare global {
  interface Window {
    OneSignalDeferred?: Array<(os: OneSignalApi) => void | Promise<void>>;
  }
}

/**
 * Le push web exige une origine SÛRE : `https://…`, ou `http://localhost` /
 * `http://127.0.0.1` que les navigateurs considèrent comme sûrs.
 *
 * Depuis la v16, le SDK OneSignal refuse explicitement les sites HTTP
 * (« HTTP sites are no longer supported »). En développement, l'app est
 * souvent ouverte via l'IP du réseau local (http://192.168.x.x:3000) pour
 * tester depuis un téléphone : cette origine n'est PAS sûre, et initialiser
 * le SDK ne ferait qu'empiler des erreurs en console.
 *
 * `isSecureContext` couvre exactement ces cas — on s'en sert pour n'activer
 * le push que là où il peut réellement fonctionner.
 */
function isPushCapable(): boolean {
  if (typeof window === "undefined" || !window.isSecureContext) return false;
  // Une app OneSignal est verrouillée sur UNE origine (« Site URL » du
  // dashboard). Chargée ailleurs, `init()` échoue avec « Can only be used
  // on: … ». On vérifie donc avant d'appeler quoi que ce soit.
  return window.location.origin === ONESIGNAL_ORIGIN;
}

export default function OneSignalProvider() {
  const started = useRef(false);
  // Résolu APRÈS le montage : `isSecureContext` n'existe pas au rendu serveur,
  // et le lire pendant le rendu provoquerait une différence d'hydratation.
  const [capable, setCapable] = useState(false);

  useEffect(() => {
    if (!pushEnabled || started.current) return;
    if (!isPushCapable()) {
      console.info(
        window.isSecureContext
          ? `[Guesto] Push désactivé ici : cette application OneSignal est déclarée sur ${ONESIGNAL_ORIGIN}, ` +
              `la page est servie depuis ${window.location.origin}. C'est normal en développement.`
          : `[Guesto] Push désactivé : origine non sécurisée (${window.location.origin}). ` +
              "Le push web exige https:// — ou http://localhost.",
      );
      return;
    }
    started.current = true;
    setCapable(true);

    window.OneSignalDeferred = window.OneSignalDeferred ?? [];
    window.OneSignalDeferred.push(async (OneSignal) => {
      await OneSignal.init({
        appId: ONESIGNAL_APP_ID,
        // Le service worker est servi à la racine (public/OneSignalSDKWorker.js),
        // emplacement par défaut du SDK : aucun réglage à faire côté dashboard.
        //
        // On ne réclame PAS la permission ici : un pop-up au chargement est
        // massivement refusé, et un refus navigateur est définitif. Elle est
        // demandée sur un geste — cf. <PushOptIn /> plus bas.
        autoResubscribe: true,
        // Chrome traite http://localhost comme une origine sûre : indispensable
        // pour tester le push en développement.
        allowLocalhostAsSecureOrigin: true,
      });

      // Rattache l'abonnement au compte Supabase (external_id).
      //
      // ⚠️ Y COMPRIS les sessions ANONYMES : le client commande sans compte,
      // et ses notifications d'état visent `orders.created_by`, c'est-à-dire
      // l'uuid de cette session anonyme. L'exclure reviendrait à ne jamais
      // pouvoir le prévenir que sa commande est confirmée ou servie.
      // (Lors du passage à Google, `linkIdentity` conserve le MÊME uuid :
      //  l'abonnement suit tout seul.)
      const supabase = createClient();
      const {
        data: { user },
      } = await supabase.auth.getUser();
      if (user) await OneSignal.login(user.id);

      // Suit les changements de session (connexion, déconnexion).
      supabase.auth.onAuthStateChange((event, session) => {
        const id = session?.user?.id;
        if (id && (event === "SIGNED_IN" || event === "USER_UPDATED")) {
          void OneSignal.login(id);
        } else if (event === "SIGNED_OUT") {
          void OneSignal.logout();
        }
      });

      // Rattrapage : la session anonyme est créée CÔTÉ SERVEUR (premier ajout
      // au panier) et n'émet donc aucun événement dans cet onglet. On
      // re-vérifie au retour sur la page — sinon l'abonnement resterait
      // orphelin, sans External ID, jusqu'au prochain rechargement complet.
      let linked = user?.id ?? null;
      document.addEventListener("visibilitychange", async () => {
        if (document.visibilityState !== "visible") return;
        const {
          data: { user: current },
        } = await supabase.auth.getUser();
        if (current && current.id !== linked) {
          linked = current.id;
          await OneSignal.login(current.id);
        }
      });
    });
  }, []);

  // Le SDK n'est téléchargé que si le push peut réellement fonctionner.
  // (L'ordre n'importe pas : `OneSignalDeferred` est une file que le SDK
  //  vide à son chargement, même si elle a été remplie avant.)
  if (!pushEnabled || !capable) return null;

  return (
    <Script
      src="https://cdn.onesignal.com/sdks/web/v16/OneSignalSDK.page.js"
      strategy="afterInteractive"
      defer
    />
  );
}

/**
 * Bouton d'activation des notifications.
 *
 * La permission est demandée sur un GESTE de l'utilisateur (recommandation des
 * navigateurs) : un pop-up réclamé au chargement est massivement refusé, et un
 * refus est définitif. À placer là où la valeur est évidente — suivi de
 * commande côté client, alertes de table côté serveur/owner.
 */
export function PushOptIn({
  label = "Activer les notifications",
  style,
}: {
  label?: string;
  style?: React.CSSProperties;
}) {
  // `blocked` : l'utilisateur (ou le navigateur) a refusé les notifications
  // pour cette origine. Le refus est MÉMORISÉ — plus aucun code ne peut
  // redemander la permission, `requestPermission()` échoue immédiatement
  // (« Permission blocked »). Seul un déblocage manuel dans le navigateur
  // permet d'en sortir : autant l'expliquer plutôt que d'afficher un bouton
  // qui ne réagit pas.
  const [state, setState] = useState<"idle" | "asking" | "on" | "blocked">("idle");
  // Origine non sécurisée (http://192.168.x.x) → le bouton n'aurait aucun
  // effet : on ne l'affiche pas plutôt que de promettre l'impossible.
  const [capable, setCapable] = useState(false);
  // iPhone/iPad : le push web n'existe QUE si l'app est INSTALLÉE sur l'écran
  // d'accueil (iOS 16.4+). Dans un onglet Safari, l'API Notification n'existe
  // pas : demander la permission ne ferait RIEN — le bouton semblerait cassé.
  // On affiche donc le mode d'emploi d'installation à la place.
  const [needsInstall, setNeedsInstall] = useState(false);

  useEffect(() => {
    setCapable(isPushCapable());

    const isIos =
      /iphone|ipad|ipod/i.test(navigator.userAgent) ||
      // iPadOS se présente comme un Mac — le multi-touch le trahit.
      (navigator.platform === "MacIntel" && navigator.maxTouchPoints > 1);
    const standalone =
      window.matchMedia("(display-mode: standalone)").matches ||
      (navigator as unknown as { standalone?: boolean }).standalone === true;
    const hasApi = "Notification" in window && "serviceWorker" in navigator;
    if (isIos && !standalone && !hasApi) {
      setNeedsInstall(true);
      return;
    }

    // État réel côté navigateur : « granted » / « denied » / « default ».
    if (typeof Notification !== "undefined") {
      if (Notification.permission === "granted") setState("on");
      else if (Notification.permission === "denied") setState("blocked");
    }
  }, []);

  const ask = useCallback(() => {
    setState("asking");
    window.OneSignalDeferred = window.OneSignalDeferred ?? [];
    window.OneSignalDeferred.push(async (OneSignal) => {
      try {
        await OneSignal.Notifications.requestPermission();

        // On (re)rattache l'abonnement au compte MAINTENANT.
        //
        // Indispensable : la session anonyme du client est créée CÔTÉ SERVEUR
        // au premier ajout au panier. Le client navigateur ne la découvre
        // qu'au chargement suivant — au moment où la page a été rendue, il n'y
        // avait donc souvent aucun utilisateur, et `login()` n'a pas été
        // appelé. Sans ce rappel, l'abonnement reste SANS External ID et
        // aucune notification ne peut l'atteindre.
        const supabase = createClient();
        const {
          data: { user },
        } = await supabase.auth.getUser();
        if (user) await OneSignal.login(user.id);

        setState(OneSignal.Notifications.permission ? "on" : "idle");
      } catch {
        // Le SDK jette « Permission blocked » quand le refus est mémorisé.
        setState(
          typeof Notification !== "undefined" && Notification.permission === "denied"
            ? "blocked"
            : "idle",
        );
      }
    });
  }, []);

  if (!pushEnabled || !capable) return null;

  // Les variantes « explication » sont des PARAGRAPHES, pas des boutons : on
  // ne reprend du style de l'appelant que l'espacement. Reprendre `height`
  // (dimensionné pour un bouton) écrasait la hauteur du texte, qui débordait
  // par-dessus le contenu de la page.
  const noticeStyle: React.CSSProperties = {
    padding: "10px 14px",
    borderRadius: 12,
    font: "500 12px/1.5 var(--font)",
    marginTop: style?.marginTop,
    marginBottom: style?.marginBottom,
    maxWidth: "100%",
    boxSizing: "border-box",
    overflowWrap: "anywhere",
  };

  // iPhone dans Safari (app non installée) : la permission est impossible à
  // demander — on guide vers l'installation au lieu d'un bouton muet.
  if (needsInstall) {
    return (
      <div style={{ ...noticeStyle, background: "#EAF1FE", color: "#2A5DB0" }}>
        📲 Sur iPhone, les notifications demandent d&apos;installer l&apos;app :
        touchez <b>Partager</b> (carré avec flèche) → <b>Sur l&apos;écran
        d&apos;accueil</b>, puis rouvrez Guesto depuis l&apos;icône et réessayez.
      </div>
    );
  }

  // Refus mémorisé : on explique comment le lever, le bouton serait inopérant.
  if (state === "blocked") {
    return (
      <div style={{ ...noticeStyle, background: "#FDF0E3", color: "#8A6A2A" }}>
        Notifications bloquées pour ce site. Pour les réactiver : cliquez sur
        l&apos;icône à gauche de l&apos;adresse (🔒 ou ⓘ) → <b>Notifications</b> →
        <b> Autoriser</b>, puis rechargez la page.
      </div>
    );
  }

  return (
    <button
      type="button"
      onClick={ask}
      disabled={state !== "idle"}
      style={{
        height: 44,
        padding: "0 16px",
        borderRadius: 12,
        border: "1px solid #E4DFDA",
        background: "#fff",
        color: "#1A1520",
        font: "600 13px var(--font)",
        cursor: state === "idle" ? "pointer" : "default",
        ...style,
      }}
    >
      {state === "on" ? "Notifications activées ✓" : state === "asking" ? "…" : label}
    </button>
  );
}
