"use client";

import { useActionState } from "react";
import { colors } from "@/lib/theme";
import { clientSignup, type AuthState } from "@/lib/client-auth-actions";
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
  marginBottom: 13,
};

const input: React.CSSProperties = {
  flex: 1,
  border: "none",
  outline: "none",
  background: "transparent",
  font: "500 14px var(--font)",
  color: colors.ink,
};

// Un compte créé pendant le parcours conserve le message de succès (email à vérifier).
const isSuccessMsg = (msg?: string) => Boolean(msg && msg.startsWith("Compte créé"));

export default function SignupForm() {
  const [state, formAction, pending] = useActionState<AuthState, FormData>(clientSignup, {});

  return (
    <form action={formAction}>
      <div style={field}>
        <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="#bbb" strokeWidth="1.8">
          <circle cx="12" cy="8" r="4" />
          <path d="M4 21c0-4 4-6 8-6s8 2 8 6" />
        </svg>
        <input name="full_name" type="text" autoComplete="name" required placeholder="Votre nom" style={input} />
      </div>

      <div style={field}>
        <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="#bbb" strokeWidth="1.8">
          <rect x="3" y="5" width="18" height="14" rx="3" />
          <path d="M3 7l9 6 9-6" />
        </svg>
        <input name="email" type="email" autoComplete="email" required placeholder="votre@email.com" style={input} />
      </div>

      <div style={field}>
        <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="#bbb" strokeWidth="1.8">
          <path d="M22 16.9v3a2 2 0 01-2.2 2 19.8 19.8 0 01-8.6-3 19.5 19.5 0 01-6-6 19.8 19.8 0 01-3-8.6A2 2 0 014.1 2h3a2 2 0 012 1.7c.1.9.3 1.8.7 2.7a2 2 0 01-.5 2.1L8.1 9.9a16 16 0 006 6l1.4-1.2a2 2 0 012.1-.5c.9.4 1.8.6 2.7.7a2 2 0 011.7 2z" />
        </svg>
        <input name="phone" type="tel" autoComplete="tel" placeholder="+216 00 000 000" style={input} />
      </div>

      <div style={{ ...field, marginBottom: 0 }}>
        <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="#bbb" strokeWidth="1.8">
          <rect x="4" y="11" width="16" height="10" rx="2" />
          <path d="M8 11V7a4 4 0 018 0v4" />
        </svg>
        <input name="password" type="password" autoComplete="new-password" required minLength={6} placeholder="Mot de passe (min. 6)" style={input} />
      </div>

      {state.error && (
        <div
          role="alert"
          style={{
            marginTop: 16,
            padding: "11px 14px",
            borderRadius: 12,
            background: isSuccessMsg(state.error) ? "#EAF7EF" : "#FDECEC",
            font: "500 13px var(--font)",
            color: isSuccessMsg(state.error) ? colors.success : colors.danger,
          }}
        >
          {state.error}
        </div>
      )}

      <button
        type="submit"
        disabled={pending}
        style={{ display: "flex", alignItems: "center", justifyContent: "center", width: "100%", height: 58, marginTop: 22, borderRadius: 30, border: "none", background: colors.brand, color: "#fff", font: "700 16px var(--font)", boxShadow: "0 10px 24px color-mix(in srgb, var(--brand, #F4682E) 35%, transparent)", opacity: pending ? 0.7 : 1 }}
      >
        {pending ? "Création…" : "Créer mon compte"}
      </button>

      <div style={{ display: "flex", alignItems: "center", gap: 12, margin: "20px 0" }}>
        <div style={{ flex: 1, height: 1, background: "#e3e0dd" }} />
        <span style={{ font: "400 12px var(--font)", color: "#aaa" }}>ou s&apos;inscrire avec</span>
        <div style={{ flex: 1, height: 1, background: "#e3e0dd" }} />
      </div>

      <OAuthButtons next="/menu" />
    </form>
  );
}
