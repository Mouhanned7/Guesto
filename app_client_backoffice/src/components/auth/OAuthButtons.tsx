"use client";

import { useState } from "react";
import { createClient } from "@/lib/supabase/client";
import Icon from "@/components/ui/Icon";

/**
 * Connexion Google via Supabase OAuth.
 * Redirige vers Google, qui revient sur /auth/callback ; la session est
 * alors posée en cookies et le trigger `handle_new_user` crée le profil
 * au premier passage. `next` = destination après connexion.
 *
 * (Apple pourra être réactivé ici quand le compte Apple Developer sera
 * disponible — provider "apple" dans signInWithOAuth, rien d'autre.)
 */
export default function OAuthButtons({ next = "/menu" }: { next?: string }) {
  const [pending, setPending] = useState(false);
  const [error, setError] = useState<string | null>(null);

  const signIn = async () => {
    if (pending) return;
    setPending(true);
    setError(null);

    const supabase = createClient();
    const options = {
      redirectTo: `${window.location.origin}/auth/callback?next=${encodeURIComponent(next)}`,
    };

    // Session anonyme en cours (panier créé au premier ajout) : on UPGRADE le
    // compte via linkIdentity → même user id, donc la commande en cours et les
    // points restent attachés. signInWithOAuth créerait un AUTRE utilisateur
    // et orphelinerait le panier.
    const {
      data: { user },
    } = await supabase.auth.getUser();

    if (user?.is_anonymous) {
      const { error } = await supabase.auth.linkIdentity({ provider: "google", options });
      if (!error) return; // le navigateur part chez Google
      // linkIdentity indisponible (manual linking désactivé, identité déjà
      // liée à un autre compte…) → connexion Google classique en secours.
    }

    const { error } = await supabase.auth.signInWithOAuth({ provider: "google", options });

    // En cas de succès le navigateur part chez Google — on ne revient ici
    // qu'en cas d'échec immédiat (provider désactivé, réseau…).
    if (error) {
      // Message BRUT de Supabase : « Unsupported provider: provider is not
      // enabled » indique par exemple que Google n'est pas activé dans
      // Authentication → Providers. Le masquer derrière un texte générique
      // rendait le diagnostic impossible.
      setError(
        /not enabled|unsupported provider/i.test(error.message)
          ? "Google n'est pas activé dans Supabase (Authentication → Providers → Google)."
          : error.message,
      );
      setPending(false);
    }
  };

  return (
    <div>
      <button
        type="button"
        onClick={signIn}
        disabled={pending}
        style={{
          width: "100%",
          height: 50,
          borderRadius: 15,
          background: "#fff",
          boxShadow: "0 4px 14px rgba(0,0,0,.05)",
          display: "flex",
          alignItems: "center",
          justifyContent: "center",
          gap: 10,
          font: "600 14px var(--font)",
          color: "#444",
          opacity: pending ? 0.7 : 1,
        }}
      >
        <Icon name="google" size={19} />
        {pending ? "Redirection vers Google…" : "Continuer avec Google"}
      </button>
      {error && (
        <p style={{ margin: "10px 0 0", textAlign: "center", font: "500 12px var(--font)", color: "var(--danger)" }}>
          {error}
        </p>
      )}
    </div>
  );
}
