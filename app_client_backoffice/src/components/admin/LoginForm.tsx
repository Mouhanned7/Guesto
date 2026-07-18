"use client";

import { useActionState } from "react";
import { colors } from "@/lib/theme";
import { DEMO_HINT } from "@/lib/auth";
import { login, type LoginState } from "@/lib/auth-actions";

const fieldWrap: React.CSSProperties = {
  height: 52,
  border: "1px solid #E4DFDA",
  borderRadius: 14,
  display: "flex",
  alignItems: "center",
  padding: "0 16px",
  gap: 11,
  background: "#fff",
};

const input: React.CSSProperties = {
  flex: 1,
  border: "none",
  outline: "none",
  background: "transparent",
  font: "500 14px var(--font)",
  color: "#1A1520",
};

export default function LoginForm() {
  const [state, formAction, pending] = useActionState<LoginState, FormData>(login, {});

  return (
    <form action={formAction}>
      <div style={{ font: "700 26px var(--font)", color: "#1A1520" }}>Bon retour 👋</div>
      <div style={{ font: "400 14px var(--font)", color: "#8A8288", marginTop: 6 }}>
        Connectez-vous à votre espace propriétaire
      </div>

      <label htmlFor="email" style={{ display: "block", font: "600 13px var(--font)", color: "#1A1520", margin: "26px 0 8px" }}>
        Adresse email
      </label>
      <div style={fieldWrap}>
        <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="#B0A8AE" strokeWidth="1.9">
          <rect x="3" y="5" width="18" height="14" rx="2" />
          <path d="M3 7l9 6 9-6" />
        </svg>
        <input
          id="email"
          name="email"
          type="email"
          autoComplete="email"
          required
          defaultValue={DEMO_HINT.email}
          placeholder="karim@lecanari.com"
          style={input}
        />
      </div>

      <label htmlFor="password" style={{ display: "block", font: "600 13px var(--font)", color: "#1A1520", margin: "18px 0 8px" }}>
        Mot de passe
      </label>
      <div style={fieldWrap}>
        <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="#B0A8AE" strokeWidth="1.9">
          <rect x="4" y="10" width="16" height="11" rx="2" />
          <path d="M8 10V7a4 4 0 018 0v3" />
        </svg>
        <input
          id="password"
          name="password"
          type="password"
          autoComplete="current-password"
          required
          placeholder="••••••••"
          style={input}
        />
      </div>

      <div style={{ textAlign: "right", marginTop: 12 }}>
        <span style={{ font: "500 13px var(--font)", color: colors.brand, cursor: "pointer" }}>Mot de passe oublié ?</span>
      </div>

      {state.error && (
        <div
          role="alert"
          style={{
            marginTop: 16,
            padding: "11px 14px",
            borderRadius: 12,
            background: "#FDECEC",
            border: `1px solid ${colors.danger}33`,
            font: "500 13px var(--font)",
            color: colors.danger,
            display: "flex",
            alignItems: "center",
            gap: 9,
          }}
        >
          <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke={colors.danger} strokeWidth="2.2">
            <circle cx="12" cy="12" r="9" />
            <path d="M12 8v5M12 16h.01" />
          </svg>
          {state.error}
        </div>
      )}

      <button
        type="submit"
        disabled={pending}
        style={{
          display: "flex",
          alignItems: "center",
          justifyContent: "center",
          width: "100%",
          height: 54,
          marginTop: 20,
          borderRadius: 14,
          border: "none",
          background: colors.brand,
          color: "#fff",
          font: "700 16px var(--font)",
          boxShadow: "0 12px 26px rgba(244,104,46,.35)",
          cursor: pending ? "default" : "pointer",
          opacity: pending ? 0.75 : 1,
        }}
      >
        {pending ? "Connexion…" : "Se connecter"}
      </button>

      <div
        style={{
          marginTop: 18,
          padding: "10px 14px",
          borderRadius: 12,
          background: "#F5F3F1",
          font: "500 12px/1.5 var(--font)",
          color: "#8A8288",
          textAlign: "center",
        }}
      >
        Démo · <b style={{ color: "#5C5560" }}>{DEMO_HINT.email}</b> / <b style={{ color: "#5C5560" }}>{DEMO_HINT.password}</b>
      </div>
    </form>
  );
}
