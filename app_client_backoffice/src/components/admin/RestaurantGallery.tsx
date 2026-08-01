"use client";

import { useActionState, useState } from "react";
import { colors } from "@/lib/theme";
import { compressFileInput } from "@/lib/image-utils";
import { saveRestaurantGallery, type ActionState } from "@/lib/admin-actions";

const card: React.CSSProperties = { background: "#fff", borderRadius: 18, padding: 22, boxShadow: "0 8px 24px rgba(23,19,28,.05)" };

/**
 * Photos du PROFIL restaurant — la galerie que voit le client en touchant le
 * logo (App Client → /restaurant). Indépendante des photos de produits ET du
 * verrou d'identité : modifiable à tout moment, 12 photos maximum.
 */
export default function RestaurantGallery({ initial }: { initial: string[] }) {
  // Photos déjà publiées et conservées (retirer une photo = l'exclure d'ici).
  const [kept, setKept] = useState<string[]>(initial);
  // Aperçus locaux des fichiers en attente de publication.
  const [previews, setPreviews] = useState<string[]>([]);
  const [state, formAction, pending] = useActionState<ActionState, FormData>(
    saveRestaurantGallery,
    {},
  );

  const total = kept.length + previews.length;

  return (
    <form action={formAction} style={{ ...card, marginTop: 18 }}>
      <div style={{ display: "flex", alignItems: "flex-start", justifyContent: "space-between", gap: 12, flexWrap: "wrap" }}>
        <div>
          <div style={{ font: "700 15px var(--font)", color: "#1A1520" }}>Photos du restaurant</div>
          <div style={{ font: "400 12px/1.5 var(--font)", color: "#9A9299", marginTop: 4, maxWidth: 460 }}>
            Galerie du profil public (le client la voit en touchant votre logo) : salle,
            ambiance, plats signature… Indépendante des photos de vos produits, modifiable
            à tout moment — {total}/12 photos.
          </div>
        </div>
        <button
          type="submit"
          disabled={pending}
          style={{ padding: "0 18px", height: 40, borderRadius: 12, border: "none", cursor: pending ? "default" : "pointer", background: colors.brand, color: "#fff", font: "700 13px var(--font)", opacity: pending ? 0.7 : 1 }}
        >
          {pending ? "Publication…" : "Publier les photos"}
        </button>
      </div>

      {state.success && <div style={{ font: "600 12px var(--font)", color: colors.success, marginTop: 10 }}>{state.success}</div>}
      {state.error && <div role="alert" style={{ font: "500 12px var(--font)", color: colors.danger, marginTop: 10 }}>{state.error}</div>}

      <div style={{ display: "flex", gap: 12, flexWrap: "wrap", marginTop: 16 }}>
        {kept.map((url) => (
          <div key={url} style={{ position: "relative", width: 108, height: 82, borderRadius: 13, overflow: "hidden", background: "#F5F3F1" }}>
            <input type="hidden" name="keepUrl" value={url} />
            {/* eslint-disable-next-line @next/next/no-img-element */}
            <img src={url} alt="" style={{ width: "100%", height: "100%", objectFit: "cover" }} />
            <button
              type="button"
              onClick={() => setKept((ks) => ks.filter((k) => k !== url))}
              aria-label="Retirer cette photo"
              title="Retirer (effectif après publication)"
              style={{ position: "absolute", top: 5, right: 5, width: 24, height: 24, borderRadius: "50%", border: "none", cursor: "pointer", background: "rgba(20,15,12,.62)", color: "#fff", font: "700 12px var(--font)", lineHeight: 0 }}
            >
              ✕
            </button>
          </div>
        ))}

        {previews.map((src, i) => (
          <div key={src} style={{ position: "relative", width: 108, height: 82, borderRadius: 13, overflow: "hidden", background: "#F5F3F1", outline: `2px dashed ${colors.brand}`, outlineOffset: -2 }}>
            {/* eslint-disable-next-line @next/next/no-img-element */}
            <img src={src} alt={`Nouvelle photo ${i + 1}`} style={{ width: "100%", height: "100%", objectFit: "cover", opacity: 0.9 }} />
            <span style={{ position: "absolute", left: 5, bottom: 5, padding: "2px 7px", borderRadius: 7, background: "rgba(20,15,12,.62)", color: "#fff", font: "600 9.5px var(--font)" }}>
              À publier
            </span>
          </div>
        ))}

        {total < 12 && (
          <label style={{ width: 108, height: 82, border: "2px dashed #D8D1CB", borderRadius: 13, display: "flex", flexDirection: "column", alignItems: "center", justifyContent: "center", gap: 4, cursor: "pointer" }}>
            <input
              type="file"
              name="photoFiles"
              accept="image/*"
              multiple
              style={{ display: "none" }}
              onChange={async (e) => {
                // Compression avant envoi (plein écran téléphone → 1600 px).
                await compressFileInput(e.target, { maxSide: 1600 });
                const files = Array.from(e.target.files ?? []);
                setPreviews(files.map((f) => URL.createObjectURL(f)));
              }}
            />
            <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="#9A9299" strokeWidth="1.9"><path d="M12 15V3M8 7l4-4 4 4" /><path d="M4 15v4a2 2 0 002 2h12a2 2 0 002-2v-4" /></svg>
            <span style={{ font: "600 11px var(--font)", color: "#9A9299" }}>Ajouter</span>
          </label>
        )}
      </div>
    </form>
  );
}
