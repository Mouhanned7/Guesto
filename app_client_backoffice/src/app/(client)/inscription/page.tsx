import Link from "next/link";
import StatusBar from "@/components/device/StatusBar";
import SignupForm from "@/components/auth/SignupForm";
import GuestButton from "@/components/auth/GuestButton";
import { colors } from "@/lib/theme";
import { getRestaurant } from "@/data/restaurant";

export default async function SignUpPage() {
  const restaurant = await getRestaurant();
  return (
    <div style={{ position: "absolute", inset: 0, background: "linear-gradient(180deg,color-mix(in srgb, var(--brand, #F4682E) 24%, #fff) 0%,color-mix(in srgb, var(--brand, #F4682E) 12%, #fff) 22%,#F6F5F4 42%)", overflowY: "auto" }} className="noscroll">
      <StatusBar />

      <div style={{ textAlign: "center", padding: "18px 24px 0" }}>
        <div style={{ width: 64, height: 64, borderRadius: 18, background: "#1f1f1f", display: "flex", alignItems: "center", justifyContent: "center", margin: "0 auto", boxShadow: "0 10px 24px rgba(0,0,0,.18)", overflow: "hidden" }}>
          {/* eslint-disable-next-line @next/next/no-img-element */}
          <img src={restaurant.logo} alt={restaurant.name} style={{ width: "100%", height: "100%", objectFit: "cover" }} />
        </div>
        <div style={{ font: "800 24px var(--font)", color: colors.ink, marginTop: 14 }}>Créer un compte</div>
        <div style={{ font: "400 13px var(--font)", color: colors.inkMute, marginTop: 4 }}>Rejoignez {restaurant.name} — points de fidélité bientôt disponibles</div>
      </div>

      <div style={{ padding: "24px 24px 40px" }}>
        <SignupForm />
        <GuestButton />

        <div style={{ textAlign: "center", marginTop: 22, font: "400 13px var(--font)", color: "#888" }}>
          Vous avez déjà un compte ?{" "}
          <Link href="/connexion" style={{ color: colors.brand, fontWeight: 600 }}>
            Se connecter
          </Link>
        </div>
      </div>
    </div>
  );
}
