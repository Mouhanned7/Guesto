import { IMG } from "@/data/images";
import LoginForm from "@/components/admin/LoginForm";

export default function OwnerLoginPage() {
  return (
    <div className="login-split" style={{ display: "flex", height: "100dvh", fontFamily: "var(--font)", overflow: "hidden" }}>
      {/* Panneau de marque — masqué sur mobile (cf. .login-brand) : à 46 % de
          largeur il écrasait le formulaire et hachait le titre mot par mot. */}
      <div className="login-brand" style={{ flex: "0 0 46%", position: "relative", background: "#17131C", overflow: "hidden" }}>
        {/* eslint-disable-next-line @next/next/no-img-element */}
        <img src={IMG.hero} alt="" style={{ position: "absolute", inset: 0, width: "100%", height: "100%", objectFit: "cover", opacity: 0.45 }} />
        <div style={{ position: "absolute", inset: 0, background: "linear-gradient(160deg, rgba(244,104,46,.55), rgba(23,19,28,.85))" }} />
        <div style={{ position: "relative", padding: 56, height: "100%", display: "flex", flexDirection: "column", justifyContent: "space-between", boxSizing: "border-box" }}>
          <div style={{ display: "flex", alignItems: "center", gap: 13 }}>
            {/* Logo Guesto officiel — cartouche blanc, zoom 1.5 pour compenser
                les marges du fichier source. */}
            <div style={{ width: 46, height: 46, borderRadius: 14, background: "#fff", overflow: "hidden", flex: "none" }}>
              {/* eslint-disable-next-line @next/next/no-img-element */}
              <img src="/brand/guesto-logo.png" alt="Guesto" style={{ width: "100%", height: "100%", objectFit: "cover", transform: "scale(1.5)" }} />
            </div>
            <span style={{ font: "800 26px var(--font)", color: "#fff" }}>Guesto</span>
          </div>
          <div>
            <div style={{ font: "800 42px/1.15 var(--font)", color: "#fff", maxWidth: 440 }}>Pilotez votre restaurant, sans friction.</div>
            <div style={{ font: "400 16px/1.6 var(--font)", color: "rgba(255,255,255,.8)", marginTop: 16, maxWidth: 420 }}>
              Commandes en temps réel, tables, menu, serveurs et facturation — réunis dans un seul back-office.
            </div>
          </div>
        </div>
      </div>

      {/* form */}
      <div style={{ flex: 1, background: "#F5F3F1", display: "flex", alignItems: "center", justifyContent: "center", padding: 24 }}>
        <div style={{ width: 400, maxWidth: "100%", background: "#fff", borderRadius: 24, padding: 40, boxShadow: "0 20px 50px rgba(23,19,28,.08)" }}>
          <LoginForm />
        </div>
      </div>
    </div>
  );
}
