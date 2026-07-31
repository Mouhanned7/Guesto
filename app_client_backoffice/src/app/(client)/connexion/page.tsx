import Link from "next/link";
import StatusBar from "@/components/device/StatusBar";
import LoginForm from "@/components/auth/LoginForm";
import GuestButton from "@/components/auth/GuestButton";
import { colors } from "@/lib/theme";
import { getRestaurant } from "@/data/restaurant";

export default async function LoginPage({
  searchParams,
}: {
  searchParams: Promise<{ [key: string]: string | string[] | undefined }>;
}) {
  const [restaurant, params] = await Promise.all([getRestaurant(), searchParams]);
  // Motif d'échec transmis par /auth/callback (connexion Google refusée…).
  const oauthError = typeof params.erreur === "string" ? params.erreur : null;

  return (
    <div style={{ position: "absolute", inset: 0, background: "linear-gradient(180deg,color-mix(in srgb, var(--brand, #F4682E) 24%, #fff) 0%,color-mix(in srgb, var(--brand, #F4682E) 12%, #fff) 22%,#F6F5F4 42%)", overflowY: "auto" }} className="noscroll">
      <StatusBar />

      <div style={{ textAlign: "center", padding: "34px 24px 0" }}>
        <div style={{ width: 74, height: 74, borderRadius: 22, background: "#1f1f1f", display: "flex", alignItems: "center", justifyContent: "center", margin: "0 auto", boxShadow: "0 12px 28px rgba(0,0,0,.2)", overflow: "hidden" }}>
          {/* eslint-disable-next-line @next/next/no-img-element */}
          <img src={restaurant.logo} alt={restaurant.name} style={{ width: "100%", height: "100%", objectFit: "cover" }} />
        </div>
        <div style={{ font: "800 26px var(--font)", color: colors.ink, marginTop: 18 }}>Bon retour</div>
        <div style={{ font: "400 13px var(--font)", color: colors.inkMute, marginTop: 4 }}>Connectez-vous pour continuer sur {restaurant.name}</div>
      </div>

      <div style={{ padding: "30px 24px 40px" }}>
        {oauthError && (
          <div
            role="alert"
            style={{ marginBottom: 18, padding: "13px 15px", borderRadius: 14, background: "#FDECEC", border: "1px solid #F3C9C9" }}
          >
            <div style={{ font: "700 13px var(--font)", color: "#D64545" }}>Connexion Google impossible</div>
            <div style={{ font: "400 12px/1.5 var(--font)", color: "#8A5A5A", marginTop: 4, wordBreak: "break-word" }}>
              {oauthError}
            </div>
          </div>
        )}

        <LoginForm />
        <GuestButton />

        <div style={{ textAlign: "center", marginTop: 26, font: "400 13px var(--font)", color: "#888" }}>
          Vous n&apos;avez pas de compte ?{" "}
          <Link href="/inscription" style={{ color: colors.brand, fontWeight: 600 }}>
            S&apos;inscrire
          </Link>
        </div>
      </div>
    </div>
  );
}
