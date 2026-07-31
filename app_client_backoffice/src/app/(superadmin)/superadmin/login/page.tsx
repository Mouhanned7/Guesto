import { IMG } from "@/data/images";
import SuperLoginForm from "@/components/superadmin/SuperLoginForm";

const ACCENT = "#8A4FBE";

export default function SuperAdminLoginPage() {
  return (
    <div className="login-split" style={{ display: "flex", height: "100dvh", fontFamily: "var(--font)", overflow: "hidden" }}>
      {/* Panneau de marque — masqué sur mobile (cf. .login-brand dans
          globals.css) : à 46 % de largeur il écrasait le formulaire. */}
      <div className="login-brand" style={{ flex: "0 0 46%", position: "relative", background: "#17131C", overflow: "hidden" }}>
        {/* eslint-disable-next-line @next/next/no-img-element */}
        <img src={IMG.hero} alt="" style={{ position: "absolute", inset: 0, width: "100%", height: "100%", objectFit: "cover", opacity: 0.35 }} />
        <div style={{ position: "absolute", inset: 0, background: "linear-gradient(160deg, rgba(138,79,190,.55), rgba(23,19,28,.88))" }} />
        <div style={{ position: "relative", padding: 56, height: "100%", display: "flex", flexDirection: "column", justifyContent: "space-between", boxSizing: "border-box" }}>
          <div style={{ display: "flex", alignItems: "center", gap: 13 }}>
            {/* Logo Guesto officiel — cartouche blanc, zoom 1.5 pour compenser
                les marges du fichier source. */}
            <div style={{ width: 46, height: 46, borderRadius: 14, background: "#fff", overflow: "hidden", flex: "none" }}>
              {/* eslint-disable-next-line @next/next/no-img-element */}
              <img src="/brand/guesto-logo.png" alt="Guesto" style={{ width: "100%", height: "100%", objectFit: "cover", transform: "scale(1.5)" }} />
            </div>
            <div>
              <span style={{ font: "800 26px var(--font)", color: "#fff" }}>Guesto</span>
              <div style={{ font: "600 11px var(--font)", color: "#C9A8E8", letterSpacing: ".14em" }}>SUPERADMIN</div>
            </div>
          </div>
          <div>
            <div style={{ font: "800 42px/1.15 var(--font)", color: "#fff", maxWidth: 440 }}>Opérez la plateforme, en un coup d&apos;œil.</div>
            <div style={{ font: "400 16px/1.6 var(--font)", color: "rgba(255,255,255,.8)", marginTop: 16, maxWidth: 420 }}>
              Restaurants partenaires, vérification des serveurs, abonnements et revenus — le cockpit de l&apos;équipe Guesto.
            </div>
          </div>
        </div>
      </div>

      {/* form */}
      <div style={{ flex: 1, background: "#F5F3F1", display: "flex", alignItems: "center", justifyContent: "center", padding: 24 }}>
        <div style={{ width: 400, maxWidth: "100%", background: "#fff", borderRadius: 24, padding: 40, boxShadow: "0 20px 50px rgba(23,19,28,.08)" }}>
          <SuperLoginForm />
        </div>
      </div>
    </div>
  );
}
