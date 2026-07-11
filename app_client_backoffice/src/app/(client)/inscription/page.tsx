import Link from "next/link";
import StatusBar from "@/components/device/StatusBar";
import Icon from "@/components/ui/Icon";
import { colors } from "@/lib/theme";
import { ASSET } from "@/data/images";

const field: React.CSSProperties = {
  height: 54,
  background: "#fff",
  borderRadius: 16,
  boxShadow: "0 4px 14px rgba(0,0,0,.05)",
  display: "flex",
  alignItems: "center",
  gap: 12,
  padding: "0 16px",
  marginBottom: 13,
};

export default function SignUpPage() {
  return (
    <div style={{ position: "absolute", inset: 0, background: "linear-gradient(180deg,#FBDDD0 0%,#FCEAE2 22%,#F6F5F4 42%)", overflowY: "auto" }} className="noscroll">
      <StatusBar />

      <div style={{ textAlign: "center", padding: "18px 24px 0" }}>
        <div style={{ width: 64, height: 64, borderRadius: 18, background: "#1f1f1f", display: "flex", alignItems: "center", justifyContent: "center", margin: "0 auto", boxShadow: "0 10px 24px rgba(0,0,0,.18)" }}>
          {/* eslint-disable-next-line @next/next/no-img-element */}
          <img src={ASSET.logo} alt="Canari" style={{ width: 44, height: "auto" }} />
        </div>
        <div style={{ font: "800 24px var(--font)", color: colors.ink, marginTop: 14 }}>Create account</div>
        <div style={{ font: "400 13px var(--font)", color: colors.inkMute, marginTop: 4 }}>Join Le Canari and start earning points</div>
      </div>

      <div style={{ padding: "24px 24px 40px" }}>
        <div style={field}>
          <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="#bbb" strokeWidth="1.8">
            <circle cx="12" cy="8" r="4" />
            <path d="M4 21c0-4 4-6 8-6s8 2 8 6" />
          </svg>
          <span style={{ font: "500 14px var(--font)", color: colors.ink }}>Sophia Carter</span>
        </div>
        <div style={field}>
          <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="#bbb" strokeWidth="1.8">
            <rect x="3" y="5" width="18" height="14" rx="3" />
            <path d="M3 7l9 6 9-6" />
          </svg>
          <span style={{ font: "500 14px var(--font)", color: colors.ink }}>sophia.carter@email.com</span>
        </div>
        <div style={field}>
          <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="#bbb" strokeWidth="1.8">
            <path d="M22 16.9v3a2 2 0 01-2.2 2 19.8 19.8 0 01-8.6-3 19.5 19.5 0 01-6-6 19.8 19.8 0 01-3-8.6A2 2 0 014.1 2h3a2 2 0 012 1.7c.1.9.3 1.8.7 2.7a2 2 0 01-.5 2.1L8.1 9.9a16 16 0 006 6l1.4-1.2a2 2 0 012.1-.5c.9.4 1.8.6 2.7.7a2 2 0 011.7 2z" />
          </svg>
          <span style={{ font: "500 14px var(--font)", color: "#999" }}>+216 00 000 000</span>
        </div>
        <div style={{ ...field, marginBottom: 0 }}>
          <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="#bbb" strokeWidth="1.8">
            <rect x="4" y="11" width="16" height="10" rx="2" />
            <path d="M8 11V7a4 4 0 018 0v4" />
          </svg>
          <span style={{ flex: 1, font: "500 14px var(--font)", color: colors.ink }}>••••••••</span>
          <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke={colors.brand} strokeWidth="1.8">
            <path d="M2 12s4-7 10-7 10 7 10 7-4 7-10 7-10-7-10-7z" />
            <circle cx="12" cy="12" r="3" />
          </svg>
        </div>

        <Link
          href="/menu"
          style={{ display: "flex", alignItems: "center", justifyContent: "center", width: "100%", height: 58, marginTop: 22, borderRadius: 30, background: colors.brand, color: "#fff", font: "700 16px var(--font)", boxShadow: "0 10px 24px rgba(244,104,46,.35)" }}
        >
          Create Account
        </Link>

        <div style={{ display: "flex", alignItems: "center", gap: 12, margin: "20px 0" }}>
          <div style={{ flex: 1, height: 1, background: "#e3e0dd" }} />
          <span style={{ font: "400 12px var(--font)", color: "#aaa" }}>or sign up with</span>
          <div style={{ flex: 1, height: 1, background: "#e3e0dd" }} />
        </div>

        <div style={{ display: "flex", gap: 12 }}>
          <div style={{ flex: 1, height: 50, borderRadius: 15, background: "#fff", boxShadow: "0 4px 14px rgba(0,0,0,.05)", display: "flex", alignItems: "center", justifyContent: "center", gap: 8, font: "600 13px var(--font)", color: "#444" }}>
            <Icon name="google" size={18} />
            Google
          </div>
          <div style={{ flex: 1, height: 50, borderRadius: 15, background: "#fff", boxShadow: "0 4px 14px rgba(0,0,0,.05)", display: "flex", alignItems: "center", justifyContent: "center", gap: 8, font: "600 13px var(--font)", color: "#444" }}>
            <Icon name="apple" size={17} color="#1a1a1a" />
            Apple
          </div>
        </div>

        <div style={{ textAlign: "center", marginTop: 22, font: "400 13px var(--font)", color: "#888" }}>
          Already have an account?{" "}
          <Link href="/connexion" style={{ color: colors.brand, fontWeight: 600 }}>
            Log in
          </Link>
        </div>
      </div>
    </div>
  );
}
