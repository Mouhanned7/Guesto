import Link from "next/link";
import StatusBar from "@/components/device/StatusBar";
import LoginForm from "@/components/auth/LoginForm";
import GuestButton from "@/components/auth/GuestButton";
import { colors } from "@/lib/theme";
import { ASSET } from "@/data/images";

export default function LoginPage() {
  return (
    <div style={{ position: "absolute", inset: 0, background: "linear-gradient(180deg,#FBDDD0 0%,#FCEAE2 22%,#F6F5F4 42%)", overflowY: "auto" }} className="noscroll">
      <StatusBar />

      <div style={{ textAlign: "center", padding: "34px 24px 0" }}>
        <div style={{ width: 74, height: 74, borderRadius: 22, background: "#1f1f1f", display: "flex", alignItems: "center", justifyContent: "center", margin: "0 auto", boxShadow: "0 12px 28px rgba(0,0,0,.2)" }}>
          {/* eslint-disable-next-line @next/next/no-img-element */}
          <img src={ASSET.logo} alt="Canari" style={{ width: 50, height: "auto" }} />
        </div>
        <div style={{ font: "800 26px var(--font)", color: colors.ink, marginTop: 18 }}>Bon retour</div>
        <div style={{ font: "400 13px var(--font)", color: colors.inkMute, marginTop: 4 }}>Connectez-vous pour continuer sur Le Canari</div>
      </div>

      <div style={{ padding: "30px 24px 40px" }}>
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
