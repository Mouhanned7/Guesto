"use client";

import { useActionState, useEffect, useState } from "react";
import { createClient } from "@/lib/supabase/client";
import { compressFileInput } from "@/lib/image-utils";
import { updateRestaurantIdentity, type AccountState } from "@/lib/superadmin-actions";
import ColorWheelPicker from "@/components/ui/ColorWheelPicker";

const ACCENT = "#8A4FBE";
const EMPTY: AccountState = {};

const FONTS = ["Poppins", "Playfair", "Mono"];

const input: React.CSSProperties = {
  width: "100%",
  height: 40,
  borderRadius: 10,
  border: "1px solid #E4DFDA",
  padding: "0 12px",
  font: "500 13px var(--font)",
  background: "#fff",
  color: "#1A1520",
};

/**
 * Édition de l'identité d'un restaurant PAR L'ÉQUIPE GUESTO.
 *
 * L'owner configure nom / logo / thème une seule fois, puis l'écran se
 * verrouille. Les demandes de changement remontent ici : le superadmin
 * applique la modification sans jamais rendre la main à l'owner — le verrou
 * reste en place.
 *
 * Le logo est téléversé DIRECTEMENT vers le Storage depuis le navigateur :
 * seule l'URL obtenue part avec le formulaire.
 */
export default function RestaurantIdentity({
  id,
  name,
  primary,
  secondary,
  font,
  logoUrl,
  coverUrl = "",
  googleMapsUrl = "",
  instagramUrl = "",
  facebookUrl = "",
}: {
  id: string;
  name: string;
  primary: string;
  secondary: string;
  font: string;
  logoUrl: string;
  coverUrl?: string;
  googleMapsUrl?: string;
  instagramUrl?: string;
  facebookUrl?: string;
}) {
  const [open, setOpen] = useState(false);
  const [state, action, pending] = useActionState(updateRestaurantIdentity, EMPTY);

  const [p, setP] = useState(primary);
  const [s, setS] = useState(secondary);
  const [f, setF] = useState(font);
  const [logo, setLogo] = useState(logoUrl);
  const [cover, setCover] = useState(coverUrl);
  const [n, setN] = useState(name);
  const [uploading, setUploading] = useState(false);
  const [uploadError, setUploadError] = useState<string | null>(null);

  // Aperçu téléphone EN DIRECT — même maquette statique que le back-office
  // owner (/admin/theme-preview, hors garde d'authentification). Le nom est
  // débouncé pour ne pas recharger l'iframe à chaque frappe.
  const [previewName, setPreviewName] = useState(name);
  useEffect(() => {
    const timer = setTimeout(() => setPreviewName(n), 400);
    return () => clearTimeout(timer);
  }, [n]);
  const previewSrc =
    "/admin/theme-preview?" +
    new URLSearchParams({ primary: p, secondary: s, font: f, name: previewName, logo }).toString();

  /** Téléversement direct vers le Storage — seule l'URL part avec le formulaire. */
  const uploadMedia = async (
    e: React.ChangeEvent<HTMLInputElement>,
    kind: "logo" | "cover",
    apply: (url: string) => void,
  ) => {
    const target = e.target;
    setUploadError(null);
    // L'arrière-plan s'affiche plein écran : on lui garde plus de définition.
    await compressFileInput(target, { maxSide: kind === "logo" ? 512 : 1600 });
    const file = target.files?.[0];
    if (!file) return;

    setUploading(true);
    const supabase = createClient();
    const ext = (file.name.split(".").pop() || "png").toLowerCase();
    const path = `${id}/${kind}-${Date.now()}.${ext}`;
    const { error } = await supabase.storage
      .from("restaurant-media")
      .upload(path, file, { contentType: file.type || "image/png" });
    setUploading(false);

    if (error) {
      setUploadError(`Envoi de l'image impossible : ${error.message}`);
      return;
    }
    apply(supabase.storage.from("restaurant-media").getPublicUrl(path).data.publicUrl);
    target.value = "";
  };
  const uploadLogo = (e: React.ChangeEvent<HTMLInputElement>) => uploadMedia(e, "logo", setLogo);
  const uploadCover = (e: React.ChangeEvent<HTMLInputElement>) => uploadMedia(e, "cover", setCover);

  return (
    <div style={{ marginTop: 10 }}>
      <button
        type="button"
        onClick={() => setOpen((o) => !o)}
        style={{ display: "inline-flex", alignItems: "center", gap: 7, padding: "6px 12px", borderRadius: 10, border: "1px solid #E4DFDA", cursor: "pointer", background: "#fff", color: ACCENT, font: "600 11.5px var(--font)" }}
      >
        {open ? "Masquer l'identité ▲" : "🎨 Modifier l'identité (nom, logo, thème) ▾"}
      </button>

      {open && (
        <form action={action} style={{ marginTop: 12, padding: 16, borderRadius: 14, background: "#F7F4FA", display: "flex", gap: 18, flexWrap: "wrap", alignItems: "flex-start" }}>
          <input type="hidden" name="id" value={id} />
          <input type="hidden" name="primary" value={p} />
          <input type="hidden" name="secondary" value={s} />
          <input type="hidden" name="font" value={f} />
          <input type="hidden" name="logoUrl" value={logo} />
          <input type="hidden" name="coverUrl" value={cover} />

          {/* colonne réglages */}
          <div style={{ flex: "1 1 320px", minWidth: 0, display: "flex", flexDirection: "column", gap: 12 }}>
          <div>
            <span style={{ display: "block", font: "600 11px var(--font)", color: "#9A9299", marginBottom: 6 }}>NOM DU RESTAURANT</span>
            <input style={input} name="name" value={n} onChange={(e) => setN(e.target.value)} required />
          </div>

          <div style={{ display: "flex", gap: 18, flexWrap: "wrap" }}>
            <div>
              <span style={{ display: "block", font: "600 11px var(--font)", color: "#9A9299", marginBottom: 6, textAlign: "center" }}>COULEUR PRIMAIRE</span>
              <ColorWheelPicker value={p} onPick={setP} size={132} />
            </div>
            <div>
              <span style={{ display: "block", font: "600 11px var(--font)", color: "#9A9299", marginBottom: 6, textAlign: "center" }}>SECONDAIRE</span>
              <ColorWheelPicker value={s} onPick={setS} size={132} />
            </div>
          </div>

          <div>
            <span style={{ display: "block", font: "600 11px var(--font)", color: "#9A9299", marginBottom: 6 }}>POLICE</span>
            <div style={{ display: "flex", gap: 8, flexWrap: "wrap" }}>
              {FONTS.map((name) => {
                const active = name === f;
                return (
                  <button
                    key={name}
                    type="button"
                    onClick={() => setF(name)}
                    style={{ padding: "7px 14px", borderRadius: 10, cursor: "pointer", border: active ? `2px solid ${ACCENT}` : "1px solid #E4DFDA", background: active ? "#F0E6F8" : "#fff", color: active ? ACCENT : "#5C5560", font: "600 12px var(--font)" }}
                  >
                    {name}
                  </button>
                );
              })}
            </div>
          </div>

          <div>
            <span style={{ display: "block", font: "600 11px var(--font)", color: "#9A9299", marginBottom: 6 }}>LOGO</span>
            <div style={{ display: "flex", alignItems: "center", gap: 12, flexWrap: "wrap" }}>
              <div style={{ width: 52, height: 52, borderRadius: 14, background: "#15100C", overflow: "hidden", flex: "none", display: "flex", alignItems: "center", justifyContent: "center" }}>
                {logo ? (
                  /* eslint-disable-next-line @next/next/no-img-element */
                  <img src={logo} alt="Logo" style={{ width: "100%", height: "100%", objectFit: "cover" }} />
                ) : (
                  <span style={{ font: "800 18px var(--font)", color: p }}>{(name || "G").charAt(0).toUpperCase()}</span>
                )}
              </div>
              <input type="file" accept="image/*" onChange={uploadLogo} disabled={uploading} style={{ flex: 1, minWidth: 180, font: "500 12px var(--font)" }} />
            </div>
            {uploading && <div style={{ font: "600 11.5px var(--font)", color: ACCENT, marginTop: 6 }}>Envoi de l&apos;image…</div>}
            {uploadError && <div style={{ font: "500 11.5px var(--font)", color: "#D64545", marginTop: 6 }}>{uploadError}</div>}
          </div>

          {/* Arrière-plan de l'écran « Bienvenue » de l'app client. */}
          <div>
            <span style={{ display: "block", font: "600 11px var(--font)", color: "#9A9299", marginBottom: 6 }}>
              ARRIÈRE-PLAN DE L&apos;ACCUEIL (écran Bienvenue)
            </span>
            <div style={{ display: "flex", alignItems: "center", gap: 12, flexWrap: "wrap" }}>
              <div style={{ width: 86, height: 52, borderRadius: 12, background: "#15100C", overflow: "hidden", flex: "none", display: "flex", alignItems: "center", justifyContent: "center" }}>
                {cover ? (
                  /* eslint-disable-next-line @next/next/no-img-element */
                  <img src={cover} alt="Arrière-plan" style={{ width: "100%", height: "100%", objectFit: "cover" }} />
                ) : (
                  <span style={{ font: "600 9px var(--font)", color: "#9A9299" }}>Par défaut</span>
                )}
              </div>
              <input type="file" accept="image/*" onChange={uploadCover} disabled={uploading} style={{ flex: 1, minWidth: 180, font: "500 12px var(--font)" }} />
            </div>
          </div>

          {/* Proposés au client sur l'écran de notation, juste après le
              paiement — le seul moment où il accepte de laisser un avis
              public. Laisser vide masque simplement le bouton. */}
          <div>
            <span style={{ display: "block", font: "600 11px var(--font)", color: "#9A9299", marginBottom: 6 }}>
              LIENS PUBLICS (proposés au client après paiement)
            </span>
            <input
              style={{ ...input, marginBottom: 8 }}
              name="googleMapsUrl"
              type="url"
              defaultValue={googleMapsUrl}
              placeholder="Fiche Google Maps — https://maps.app.goo.gl/…"
            />
            <input
              style={{ ...input, marginBottom: 8 }}
              name="instagramUrl"
              type="url"
              defaultValue={instagramUrl}
              placeholder="Instagram — https://instagram.com/…"
            />
            <input
              style={input}
              name="facebookUrl"
              type="url"
              defaultValue={facebookUrl}
              placeholder="Facebook — https://facebook.com/…"
            />
          </div>

          <button
            type="submit"
            disabled={pending || uploading}
            style={{ height: 42, borderRadius: 11, border: "none", cursor: "pointer", background: ACCENT, color: "#fff", font: "700 13px var(--font)", opacity: pending || uploading ? 0.6 : 1 }}
          >
            {pending ? "Enregistrement…" : "Appliquer l'identité"}
          </button>

          {state.error && <div style={{ font: "500 12px var(--font)", color: "#D64545" }}>{state.error}</div>}
          {state.ok && <div style={{ font: "600 12px var(--font)", color: "#1F9D5B" }}>{state.ok}</div>}
          </div>

          {/* colonne aperçu — maquette du menu client, mise à jour en direct
              à chaque réglage (mêmes params que l'aperçu du back-office). */}
          <div style={{ flex: "0 1 280px", display: "flex", flexDirection: "column", alignItems: "center", gap: 10 }}>
            <span style={{ display: "flex", alignItems: "center", gap: 6, font: "600 11px var(--font)", color: "#9A9299", letterSpacing: ".04em" }}>
              <span style={{ width: 7, height: 7, borderRadius: "50%", background: "#1F9D5B" }} />
              APERÇU · APP CLIENT
            </span>
            <div style={{ width: 234, height: 484, background: "#fff", borderRadius: 30, boxShadow: "0 16px 40px rgba(23,19,28,.2)", border: "6px solid #17131C", overflow: "hidden", position: "relative" }}>
              <iframe
                src={previewSrc}
                title="Aperçu du menu client"
                style={{ width: 390, height: 800, border: "none", transform: "scale(0.569)", transformOrigin: "top left", background: "#fff" }}
              />
            </div>
          </div>
        </form>
      )}
    </div>
  );
}
