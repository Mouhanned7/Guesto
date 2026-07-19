"use client";

import { useActionState } from "react";
import { colors } from "@/lib/theme";
import { clientLogin, type AuthState } from "@/lib/client-auth-actions";
import OAuthButtons from "@/components/auth/OAuthButtons";

const field: React.CSSProperties = {
  height: 54,
  background: "#fff",
  borderRadius: 16,
  boxShadow: "0 4px 14px rgba(0,0,0,.05)",
  display: "flex",
  alignItems: "center",
  gap: 12,
  padding: "0 16px",
};

const input: React.CSSProperties = {
  flex: 1,
  border: "none",
  outline: "none",
  background: "transparent",
  font: "500 14px var(--font)",
  color: colors.ink,
};

export default function LoginForm() {
  const [state, formAction, pending] = useActionState<AuthState, FormData>(clientLogin, {});

  return (
    <form action={formAction}>
      <div style={{ ...field, marginBottom: 14 }}>
        <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="#bbb" strokeWidth="1.8">
          <rect x="3" y="5" width="18" height="14" rx="3" />
          <path d="M3 7l9 6 9-6" />
        </svg>
        <input name="email" type="email" autoComplete="email" required placeholder="votre@email.com" style={input} />
      </div>

      <div style={field}>
        <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="#bbb" strokeWidth="1.8">
          <rect x="4" y="11" width="16" height="10" rx="2" />
          <path d="M8 11V7a4 4 0 018 0v4" />
        </svg>
        <input name="password" type="password" autoComplete="current-password" required placeholder="••••••••" style={input} />
      </div>

      {state.error && (
        <div role="alert" style={{ marginTop: 14, padding: "11px 14px", borderRadius: 12, background: "#FDECEC", font: "500 13px var(--font)", color: colors.danger }}>
          {state.error}
        </div>
      )}

      <button
        type="submit"
        disabled={pending}
        style={{ display: "flex", alignItems: "center", justifyContent: "center", width: "100%", height: 58, marginTop: 22, borderRadius: 30, border: "none", background: colors.brand, color: "#fff", font: "700 16px var(--font)", boxShadow: "0 10px 24px color-mix(in srgb, var(--brand, #F4682E) 35%, transparent)", opacity: pending ? 0.7 : 1 }}
      >
        {pending ? "Connexion…" : "Se connecter"}
      </button>

      <div style={{ display: "flex", alignItems: "center", gap: 12, margin: "22px 0" }}>
        <div style={{ flex: 1, height: 1, background: "#e3e0dd" }} />
        <span style={{ font: "400 12px var(--font)", color: "#aaa" }}>ou continuer avec</span>
        <div style={{ flex: 1, height: 1, background: "#e3e0dd" }} />
      </div>

      <OAuthButtons next="/menu" />
    </form>
  );
}
