import Link from "next/link";
import { colors } from "@/lib/theme";
import { IMG } from "@/data/images";

export default function AddServerPage() {
  return (
    <div style={{ position: "fixed", inset: 0, background: "rgba(23,19,28,.32)", display: "flex", alignItems: "center", justifyContent: "center", zIndex: 50 }}>
      <div style={{ width: 440, maxWidth: "92vw", background: "#fff", borderRadius: 22, boxShadow: "0 30px 70px rgba(23,19,28,.3)", overflow: "hidden", fontFamily: "var(--font)" }}>
        <div style={{ padding: "24px 28px 0", display: "flex", alignItems: "center", justifyContent: "space-between" }}>
          <div style={{ font: "700 19px var(--font)", color: "#1A1520" }}>Ajouter un serveur</div>
          <Link href="/admin/serveurs" style={{ width: 32, height: 32, borderRadius: 10, background: "#F5F3F1", display: "flex", alignItems: "center", justifyContent: "center" }} aria-label="Fermer">
            <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="#5C5560" strokeWidth="2.2"><path d="M6 6l12 12M18 6L6 18" /></svg>
          </Link>
        </div>

        <div style={{ padding: "6px 28px 0", font: "400 13px/1.55 var(--font)", color: "#9A9299" }}>
          Saisissez le code unique communiqué par le serveur. Il recevra une invitation à confirmer.
        </div>

        <div style={{ padding: "20px 28px 0" }}>
          <div style={{ font: "600 12px var(--font)", color: "#1A1520", marginBottom: 8 }}>Code serveur</div>
          <div style={{ height: 52, border: `1.5px solid ${colors.brand}`, borderRadius: 14, display: "flex", alignItems: "center", padding: "0 16px", gap: 11, background: "#FFF9F6" }}>
            <svg width="19" height="19" viewBox="0 0 24 24" fill="none" stroke={colors.brand} strokeWidth="1.9"><rect x="3" y="4" width="18" height="16" rx="2.5" /><path d="M8 9h8M8 13h5" /></svg>
            <span style={{ font: "700 16px var(--font)", color: "#1A1520", letterSpacing: 2 }}>SRV-4827</span>
          </div>
        </div>

        {/* preview found */}
        <div style={{ margin: "18px 28px 0", background: "#F5F3F1", borderRadius: 16, padding: 16, display: "flex", alignItems: "center", gap: 14 }}>
          {/* eslint-disable-next-line @next/next/no-img-element */}
          <img src={IMG.avatarMan} alt="Sofiane" style={{ width: 52, height: 52, borderRadius: 14, objectFit: "cover" }} />
          <div style={{ flex: 1 }}>
            <div style={{ font: "700 15px var(--font)", color: "#1A1520" }}>Sofiane Rahmani</div>
            <div style={{ display: "flex", alignItems: "center", gap: 5, marginTop: 3 }}>
              <svg width="13" height="13" viewBox="0 0 24 24" fill={colors.star}><path d="M12 2l3 6 7 1-5 5 1 7-6-3-6 3 1-7-5-5 7-1z" /></svg>
              <span style={{ font: "600 12px var(--font)", color: "#5C5560" }}>4.9 · 3 ans d&apos;expérience</span>
            </div>
          </div>
          <span style={{ display: "flex", alignItems: "center", gap: 5, padding: "5px 11px", borderRadius: 10, background: "#E7F6EC", color: "#1F9D5B", font: "600 11px var(--font)" }}>
            <svg width="12" height="12" viewBox="0 0 24 24" fill="none" stroke="#1F9D5B" strokeWidth="2.6"><path d="M20 6L9 17l-5-5" /></svg>
            Trouvé
          </span>
        </div>

        <div style={{ padding: "22px 28px 24px", display: "flex", gap: 12 }}>
          <Link href="/admin/serveurs" style={{ flex: 1, height: 50, borderRadius: 14, border: "1px solid #E4DFDA", background: "#fff", color: "#5C5560", font: "600 14px var(--font)", display: "flex", alignItems: "center", justifyContent: "center" }}>
            Annuler
          </Link>
          <Link href="/admin/serveurs" style={{ flex: 1.4, height: 50, borderRadius: 14, background: colors.brand, color: "#fff", font: "700 14px var(--font)", boxShadow: "0 10px 22px rgba(244,104,46,.3)", display: "flex", alignItems: "center", justifyContent: "center" }}>
            Envoyer l&apos;invitation
          </Link>
        </div>
      </div>
    </div>
  );
}
