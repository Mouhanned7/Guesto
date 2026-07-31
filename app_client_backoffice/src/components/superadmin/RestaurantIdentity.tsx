"use client";

import { useActionState, useState } from "react";
import { createClient } from "@/lib/supabase/client";
import { compressFileInput } from "@/lib/image-utils";
import { updateRestaurantIdentity, type AccountState } from "@/lib/superadmin-actions";

const ACCENT = "#8A4FBE";
const EMPTY: AccountState = {};

const PRIMARY = ["#F4682E", "#2A6FDB", "#1F8A5B", "#8A4FBE", "#C4392B", "#1F8A7E"];
const SECONDARY = ["#F8964F", "#15100C", "#FBC02D", "#E7DFD9", "#7048E8", "#1098AD"];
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
  googleMapsUrl = "",
  instagramUrl = "",
}: {
  id: string;
  name: string;
  primary: string;
  secondary: string;
  font: string;
  logoUrl: string;
  googleMapsUrl?: string;
  instagramUrl?: string;
}) {
  const [open, setOpen] = useState(false);
  const [state, action, pending] = useActionState(updateRestaurantIdentity, EMPTY);

  const [p, setP] = useState(primary);
  const [s, setS] = useState(secondary);
  const [f, setF] = useState(font);
  const [logo, setLogo] = useState(logoUrl);
  const [uploading, setUploading] = useState(false);
  const [uploadError, setUploadError] = useState<string | null>(null);

  const uploadLogo = async (e: React.ChangeEvent<HTMLInputElement>) => {
    const target = e.target;
    setUploadError(null);
    await compressFileInput(target, { maxSide: 512 });
    const file = target.files?.[0];
    if (!file) return;

    setUploading(true);
    const supabase = createClient();
    const ext = (file.name.split(".").pop() || "png").toLowerCase();
    const path = `${id}/logo-${Date.now()}.${ext}`;
    const { error } = await supabase.storage
      .from("restaurant-media")
      .upload(path, file, { contentType: file.type || "image/png" });
    setUploading(false);

    if (error) {
      setUploadError(`Envoi du logo impossible : ${error.message}`);
      return;
    }
    setLogo(supabase.storage.from("restaurant-media").getPublicUrl(path).data.publicUrl);
    target.value = "";
  };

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
        <form action={action} style={{ marginTop: 12, padding: 16, borderRadius: 14, background: "#F7F4FA", display: "flex", flexDirection: "column", gap: 12 }}>
          <input type="hidden" name="id" value={id} />
          <input type="hidden" name="primary" value={p} />
          <input type="hidden" name="secondary" value={s} />
          <input type="hidden" name="font" value={f} />
          <input type="hidden" name="logoUrl" value={logo} />

          <div>
            <span style={{ display: "block", font: "600 11px var(--font)", color: "#9A9299", marginBottom: 6 }}>NOM DU RESTAURANT</span>
            <input style={input} name="name" defaultValue={name} required />
          </div>

          <div style={{ display: "flex", gap: 18, flexWrap: "wrap" }}>
            <div>
              <span style={{ display: "block", font: "600 11px var(--font)", color: "#9A9299", marginBottom: 6 }}>COULEUR PRIMAIRE</span>
              <Swatches list={PRIMARY} value={p} onPick={setP} />
            </div>
            <div>
              <span style={{ display: "block", font: "600 11px var(--font)", color: "#9A9299", marginBottom: 6 }}>SECONDAIRE</span>
              <Swatches list={SECONDARY} value={s} onPick={setS} />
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
            {uploading && <div style={{ font: "600 11.5px var(--font)", color: ACCENT, marginTop: 6 }}>Envoi du logo…</div>}
            {uploadError && <div style={{ font: "500 11.5px var(--font)", color: "#D64545", marginTop: 6 }}>{uploadError}</div>}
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
              style={input}
              name="instagramUrl"
              type="url"
              defaultValue={instagramUrl}
              placeholder="Instagram — https://instagram.com/…"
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
        </form>
      )}
    </div>
  );
}

function Swatches({ list, value, onPick }: { list: string[]; value: string; onPick: (c: string) => void }) {
  return (
    <div style={{ display: "flex", gap: 7, flexWrap: "wrap" }}>
      {list.map((c) => (
        <button
          key={c}
          type="button"
          onClick={() => onPick(c)}
          aria-label={`Choisir ${c}`}
          style={{ width: 28, height: 28, borderRadius: 8, border: "none", cursor: "pointer", background: c, boxShadow: value.toUpperCase() === c.toUpperCase() ? `0 0 0 2px #fff, 0 0 0 4px ${c}` : "none" }}
        />
      ))}
    </div>
  );
}
