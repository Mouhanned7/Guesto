"use client";

import { useActionState, useEffect, useState } from "react";
import { colors, FONT_CSS } from "@/lib/theme";
import { compressFileInput } from "@/lib/image-utils";
import { saveTheme, type ActionState } from "@/lib/admin-actions";
import type { RestaurantTheme } from "@/data/admin";
import ColorWheelPicker from "@/components/ui/ColorWheelPicker";

const inputStyle: React.CSSProperties = {
  width: "100%",
  height: 48,
  border: "1px solid #E4DFDA",
  borderRadius: 13,
  padding: "0 14px",
  font: "500 14px var(--font)",
  color: "#1A1520",
  outline: "none",
  boxSizing: "border-box",
  background: "#fff",
};

const card: React.CSSProperties = { background: "#fff", borderRadius: 18, padding: 22, boxShadow: "0 8px 24px rgba(23,19,28,.05)" };
const FONTS = [
  { name: "Poppins", css: FONT_CSS.Poppins, hint: "Actuelle" },
  { name: "Playfair", css: FONT_CSS.Playfair, hint: "Serif élégant" },
  { name: "Mono", css: FONT_CSS.Mono, hint: "Moderne" },
];

/** Apparence d'un champ figé après verrouillage de l'identité. */
const lockedField: React.CSSProperties = {
  background: "#F5F3F1",
  color: "#9A9299",
  cursor: "not-allowed",
};

/**
 * Personnalisation de l'app client : nom du restaurant, couleurs, police,
 * logo — persistée dans restaurants (name, theme jsonb, accent_color,
 * logo_url). L'aperçu affiche une maquette statique du menu client
 * (/admin/theme-preview) dans un cadre téléphone, mise à jour en direct à
 * chaque réglage — aucun appel Supabase, donc jamais de boucle de
 * rechargement même si le réseau flanche.
 */
export default function ThemeEditor({ initial }: { initial: RestaurantTheme }) {
  const [primary, setPrimary] = useState(initial.primary);
  const [secondary, setSecondary] = useState(initial.secondary);
  const [font, setFont] = useState(initial.font);
  const [name, setName] = useState(initial.restaurantName);
  const [logoPreview, setLogoPreview] = useState<string>(initial.logoUrl);
  const [coverPreview, setCoverPreview] = useState<string>(initial.coverUrl);
  const [state, formAction, pending] = useActionState<ActionState, FormData>(saveTheme, {});
  // Verrouillé dès la 1re publication réussie — `state.success` couvre le cas
  // où l'owner vient tout juste de publier, sans attendre un rechargement.
  const locked = initial.locked || !!state.success;

  // Le nom est débouncé (400 ms) pour ne pas recharger l'iframe à chaque
  // frappe ; les couleurs/police/logo, eux, s'appliquent immédiatement.
  const [previewName, setPreviewName] = useState(initial.restaurantName);
  useEffect(() => {
    const timer = setTimeout(() => setPreviewName(name), 400);
    return () => clearTimeout(timer);
  }, [name]);

  const previewSrc =
    "/admin/theme-preview?" +
    new URLSearchParams({ primary, secondary, font, name: previewName, logo: logoPreview }).toString();

  const initialLetter = (initial.restaurantName || "G").charAt(0).toUpperCase();

  return (
    <form action={formAction}>
      <input type="hidden" name="primary" value={primary} />
      <input type="hidden" name="secondary" value={secondary} />
      <input type="hidden" name="font" value={font} />

      <div style={{ display: "flex", alignItems: "flex-start", justifyContent: "space-between", gap: 14, flexWrap: "wrap" }}>
        <div>
          <div style={{ font: "700 24px var(--font)", color: "#1A1520" }}>Personnalisation</div>
          <div style={{ font: "500 13px var(--font)", color: "#9A9299", marginTop: 3 }}>Apparence de l&apos;app client</div>
        </div>
        <div style={{ display: "flex", alignItems: "center", gap: 12, flexWrap: "wrap" }}>
          {state.success && <span style={{ font: "600 12px var(--font)", color: colors.success }}>{state.success}</span>}
          {state.error && <span role="alert" style={{ font: "600 12px var(--font)", color: colors.danger }}>{state.error}</span>}
          {!locked && (
            <button type="submit" disabled={pending} style={{ padding: "0 22px", height: 44, borderRadius: 13, border: "none", cursor: pending ? "default" : "pointer", background: colors.brand, color: "#fff", font: "700 13px var(--font)", boxShadow: "0 10px 22px rgba(244,104,46,.3)", opacity: pending ? 0.75 : 1 }}>
              {pending ? "Publication…" : "Publier définitivement"}
            </button>
          )}
        </div>
      </div>

      {/* ---- Identité figée après la première publication -----------------
          Nom, logo et couleurs se retrouvent sur les QR codes imprimés et
          dans l'App Client : on évite qu'ils changent par inadvertance en
          plein service. */}
      {locked ? (
        <div style={{ display: "flex", gap: 12, alignItems: "flex-start", margin: "18px 0 0", padding: "14px 16px", borderRadius: 14, background: "#F5EEF9", border: "1px solid #E3D5EE" }}>
          <svg width="19" height="19" viewBox="0 0 24 24" fill="none" stroke="#8A4FBE" strokeWidth="1.9" style={{ flex: "none", marginTop: 1 }}>
            <rect x="4" y="11" width="16" height="10" rx="2" />
            <path d="M8 11V7a4 4 0 018 0v4" />
          </svg>
          <div>
            <div style={{ font: "700 13px var(--font)", color: "#6B3E96" }}>Identité verrouillée</div>
            <div style={{ font: "400 12.5px/1.6 var(--font)", color: "#7A6A88", marginTop: 3 }}>
              Le nom, le logo et le thème ont été publiés — ils figurent désormais sur vos QR codes
              et dans l&apos;app de vos clients. Pour les modifier,{" "}
              <a href="/admin/contact" style={{ color: "#8A4FBE", fontWeight: 700 }}>contactez l&apos;équipe Guesto</a>.
            </div>
          </div>
        </div>
      ) : (
        <div style={{ display: "flex", gap: 12, alignItems: "flex-start", margin: "18px 0 0", padding: "14px 16px", borderRadius: 14, background: "#FDF0E3", border: "1px solid #F1DDC2" }}>
          <svg width="19" height="19" viewBox="0 0 24 24" fill="none" stroke="#C7841E" strokeWidth="1.9" style={{ flex: "none", marginTop: 1 }}>
            <circle cx="12" cy="12" r="9" />
            <path d="M12 8v5M12 16.2h.01" />
          </svg>
          <div style={{ font: "400 12.5px/1.6 var(--font)", color: "#8A6A2A" }}>
            <b style={{ color: "#C7841E" }}>Configuration unique.</b> Prenez le temps de choisir : une fois publiée,
            cette identité est verrouillée et seule l&apos;équipe Guesto pourra la rouvrir.
          </div>
        </div>
      )}

      <div className="admin-stack-sm theme-grid" style={{ display: "grid", gridTemplateColumns: "1.15fr 1fr", gap: 28, marginTop: 24 }}>
        {/* controls */}
        <div style={{ display: "flex", flexDirection: "column", gap: 18 }}>
          <div style={card}>
            <div style={{ font: "700 15px var(--font)", color: "#1A1520", marginBottom: 14 }}>Restaurant</div>
            <label htmlFor="resto-name" style={{ display: "block", font: "600 12px var(--font)", color: "#5C5560", marginBottom: 7 }}>
              Nom affiché dans l&apos;app client et sur le menu
            </label>
            <input
              id="resto-name"
              name="name"
              required
              value={name}
              onChange={(e) => setName(e.target.value)}
              placeholder="Le Petit Tunis"
              disabled={locked}
              style={{ ...inputStyle, ...(locked ? lockedField : {}) }}
            />
          </div>

          <div style={card}>
            <div style={{ font: "700 15px var(--font)", color: "#1A1520", marginBottom: 16 }}>Couleurs</div>
            <div style={{ display: "flex", gap: 20, flexWrap: "wrap", justifyContent: "space-around" }}>
              <div style={{ display: "flex", flexDirection: "column", alignItems: "center", gap: 10 }}>
                <span style={{ font: "600 13px var(--font)", color: "#5C5560" }}>Couleur primaire</span>
                <ColorWheelPicker value={primary} onPick={setPrimary} disabled={locked} size={150} />
              </div>
              <div style={{ display: "flex", flexDirection: "column", alignItems: "center", gap: 10 }}>
                <span style={{ font: "600 13px var(--font)", color: "#5C5560" }}>Couleur secondaire</span>
                <ColorWheelPicker value={secondary} onPick={setSecondary} disabled={locked} size={150} />
              </div>
            </div>
          </div>

          <div style={card}>
            <div style={{ font: "700 15px var(--font)", color: "#1A1520", marginBottom: 14 }}>Logo</div>
            <div style={{ display: "flex", alignItems: "center", gap: 16 }}>
              <div style={{ width: 72, height: 72, borderRadius: 18, background: "#15100C", display: "flex", alignItems: "center", justifyContent: "center", overflow: "hidden" }}>
                {logoPreview ? (
                  /* eslint-disable-next-line @next/next/no-img-element */
                  <img src={logoPreview} alt="Logo" style={{ width: "100%", height: "100%", objectFit: "cover" }} />
                ) : (
                  <span style={{ font: "800 22px var(--font)", color: primary }}>{initialLetter}</span>
                )}
              </div>
              <label style={{ flex: 1, height: 72, border: "2px dashed #D8D1CB", borderRadius: 16, display: "flex", alignItems: "center", justifyContent: "center", gap: 9, cursor: locked ? "not-allowed" : "pointer", opacity: locked ? 0.5 : 1 }}>
                <input
                  type="file"
                  name="logoFile"
                  accept="image/*"
                  disabled={locked}
                  style={{ display: "none" }}
                  onChange={async (e) => {
                    // Logo réduit avant envoi (cf. lib/image-utils).
                    await compressFileInput(e.target, { maxSide: 512 });
                    const f = e.target.files?.[0];
                    if (f) setLogoPreview(URL.createObjectURL(f));
                  }}
                />
                <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="#9A9299" strokeWidth="1.9"><path d="M12 15V3M8 7l4-4 4 4" /><path d="M4 15v4a2 2 0 002 2h12a2 2 0 002-2v-4" /></svg>
                <span style={{ font: "600 13px var(--font)", color: "#9A9299" }}>Remplacer le logo</span>
              </label>
            </div>
          </div>

          <div style={card}>
            <div style={{ font: "700 15px var(--font)", color: "#1A1520", marginBottom: 6 }}>Arrière-plan de l&apos;accueil</div>
            <div style={{ font: "400 12px/1.5 var(--font)", color: "#9A9299", marginBottom: 14 }}>
              Photo affichée derrière les bulles de l&apos;écran «&nbsp;Bienvenue&nbsp;» de l&apos;app client
              (salle, ambiance, plat signature…).
            </div>
            <div style={{ display: "flex", alignItems: "center", gap: 16 }}>
              <div style={{ width: 110, height: 72, borderRadius: 14, background: "#15100C", overflow: "hidden", flex: "none" }}>
                {coverPreview ? (
                  /* eslint-disable-next-line @next/next/no-img-element */
                  <img src={coverPreview} alt="Arrière-plan" style={{ width: "100%", height: "100%", objectFit: "cover" }} />
                ) : (
                  <div style={{ width: "100%", height: "100%", display: "flex", alignItems: "center", justifyContent: "center", font: "600 10px var(--font)", color: "#9A9299" }}>
                    Par défaut
                  </div>
                )}
              </div>
              <label style={{ flex: 1, height: 72, border: "2px dashed #D8D1CB", borderRadius: 16, display: "flex", alignItems: "center", justifyContent: "center", gap: 9, cursor: locked ? "not-allowed" : "pointer", opacity: locked ? 0.5 : 1 }}>
                <input
                  type="file"
                  name="coverFile"
                  accept="image/*"
                  disabled={locked}
                  style={{ display: "none" }}
                  onChange={async (e) => {
                    // Plein écran téléphone : on garde plus de définition que le logo.
                    await compressFileInput(e.target, { maxSide: 1600 });
                    const f = e.target.files?.[0];
                    if (f) setCoverPreview(URL.createObjectURL(f));
                  }}
                />
                <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="#9A9299" strokeWidth="1.9"><path d="M12 15V3M8 7l4-4 4 4" /><path d="M4 15v4a2 2 0 002 2h12a2 2 0 002-2v-4" /></svg>
                <span style={{ font: "600 13px var(--font)", color: "#9A9299" }}>Choisir une photo</span>
              </label>
            </div>
          </div>

          <div style={card}>
            <div style={{ font: "700 15px var(--font)", color: "#1A1520", marginBottom: 14 }}>Police</div>
            <div style={{ display: "flex", gap: 11 }}>
              {FONTS.map((f) => {
                const active = f.name === font;
                return (
                  <button
                    key={f.name}
                    type="button"
                    onClick={() => setFont(f.name)}
                    disabled={locked}
                    style={{ flex: 1, padding: 14, borderRadius: 13, cursor: locked ? "not-allowed" : "pointer", textAlign: "left", border: active ? `2px solid ${primary}` : "1px solid #E4DFDA", background: active ? "#FCF6F2" : "#fff", opacity: locked && !active ? 0.5 : 1 }}
                  >
                    <div style={{ font: `700 18px ${f.css}`, color: "#1A1520" }}>{f.name}</div>
                    <div style={{ font: "500 11px var(--font)", color: "#9A9299", marginTop: 2 }}>{active ? "Sélectionnée" : f.hint}</div>
                  </button>
                );
              })}
            </div>
          </div>
        </div>

        {/* aperçu : maquette du menu client, mise à jour en direct */}
        <div className="theme-preview" style={{ background: "#EDE8E3", borderRadius: 22, padding: 26, display: "flex", flexDirection: "column", alignItems: "center" }}>
          <div style={{ display: "flex", alignItems: "center", justifyContent: "space-between", alignSelf: "stretch", marginBottom: 16 }}>
            <span style={{ font: "600 12px var(--font)", color: "#9A9299" }}>APERÇU · MENU CLIENT</span>
            <span style={{ display: "flex", alignItems: "center", gap: 6, padding: "6px 12px", borderRadius: 10, background: "#fff", color: "#5C5560", font: "600 11px var(--font)" }}>
              <span style={{ width: 7, height: 7, borderRadius: "50%", background: colors.success }} />
              En direct
            </span>
          </div>
          <div style={{ width: 254, height: 524, background: "#fff", borderRadius: 34, boxShadow: "0 20px 50px rgba(23,19,28,.22)", border: "7px solid #17131C", overflow: "hidden", position: "relative" }}>
            <iframe
              src={previewSrc}
              title="Aperçu du menu client"
              style={{ width: 390, height: 800, border: "none", transform: "scale(0.6155)", transformOrigin: "top left", background: "#fff" }}
            />
          </div>
          <div style={{ font: "400 11px/1.5 var(--font)", color: "#9A9299", marginTop: 14, textAlign: "center", maxWidth: 260 }}>
            L&apos;aperçu reflète vos réglages en direct — cliquez « Publier le thème » pour les appliquer à l&apos;app client
            {logoPreview ? "" : ` (logo actuel : lettre « ${initialLetter} »)`}.
          </div>
        </div>
      </div>
    </form>
  );
}
