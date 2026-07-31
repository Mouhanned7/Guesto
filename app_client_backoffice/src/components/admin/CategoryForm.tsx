"use client";

import { useActionState, useEffect, useState } from "react";
import { colors } from "@/lib/theme";
import { compressFileInput } from "@/lib/image-utils";
import { createCategory, updateCategory, type ActionState } from "@/lib/admin-actions";
import type { AdminCategory } from "@/data/admin";

const input: React.CSSProperties = {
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
const label: React.CSSProperties = {
  display: "block",
  font: "600 12px var(--font)",
  color: "#1A1520",
  margin: "14px 0 7px",
};

/**
 * Création / édition d'une catégorie de menu : nom, emoji, photo (URL ou
 * fichier uploadé vers Storage — visible sur les tuiles de l'app client).
 * Sans `category` : bouton « Ajouter une catégorie ». Avec : crayon d'édition.
 */
export default function CategoryForm({ category }: { category?: AdminCategory }) {
  const [open, setOpen] = useState(false);
  const [photoPreview, setPhotoPreview] = useState<string>(category?.imageUrl ?? "");
  const action = category ? updateCategory : createCategory;
  const [state, formAction, pending] = useActionState<ActionState, FormData>(action, {});

  useEffect(() => {
    if (state.success) setOpen(false);
  }, [state.success]);

  const trigger = category ? (
    <button
      onClick={() => setOpen(true)}
      title={`Modifier « ${category.name} »`}
      aria-label={`Modifier ${category.name}`}
      style={{ width: 26, height: 26, borderRadius: 9, border: "none", cursor: "pointer", background: "#FCEAE2", display: "flex", alignItems: "center", justifyContent: "center" }}
    >
      <svg width="13" height="13" viewBox="0 0 24 24" fill="none" style={{ stroke: colors.brand }} strokeWidth="2.4">
        <path d="M17 3l4 4L8 20H4v-4z" />
      </svg>
    </button>
  ) : (
    <button
      onClick={() => setOpen(true)}
      style={{ padding: "0 16px", height: 44, border: "1px solid #E4DFDA", borderRadius: 13, cursor: "pointer", background: "#fff", color: "#5C5560", font: "600 13px var(--font)" }}
    >
      Ajouter une catégorie
    </button>
  );

  return (
    <>
      {trigger}

      {open && (
        <div style={{ position: "fixed", inset: 0, background: "rgba(23,19,28,.32)", display: "flex", alignItems: "center", justifyContent: "center", zIndex: 70 }}>
          <div className="noscroll" style={{ width: 380, maxWidth: "92vw", maxHeight: "92dvh", overflowY: "auto", background: "#fff", borderRadius: 22, boxShadow: "0 30px 70px rgba(23,19,28,.3)", padding: 28, fontFamily: "var(--font)" }}>
            <div style={{ display: "flex", alignItems: "center", justifyContent: "space-between" }}>
              <div style={{ font: "700 19px var(--font)", color: "#1A1520" }}>
                {category ? `Modifier « ${category.name} »` : "Nouvelle catégorie"}
              </div>
              <button onClick={() => setOpen(false)} aria-label="Fermer" style={{ width: 32, height: 32, borderRadius: 10, border: "none", cursor: "pointer", background: "#F5F3F1", display: "flex", alignItems: "center", justifyContent: "center" }}>
                <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="#5C5560" strokeWidth="2.2"><path d="M6 6l12 12M18 6L6 18" /></svg>
              </button>
            </div>

            <form action={formAction} style={{ marginTop: 18 }}>
              {category && <input type="hidden" name="id" value={category.id} />}

              <label htmlFor="cat-name" style={{ ...label, margin: "0 0 7px" }}>Nom</label>
              <input id="cat-name" name="name" required defaultValue={category?.name ?? ""} placeholder="Desserts" style={input} />

              <label htmlFor="cat-emoji" style={label}>Emoji (optionnel)</label>
              <input id="cat-emoji" name="emoji" defaultValue={category?.emoji ?? ""} placeholder="🍰" maxLength={4} style={input} />

              <label htmlFor="cat-image" style={label}>Photo — URL</label>
              <input
                id="cat-image"
                name="imageUrl"
                defaultValue={category?.imageUrl ?? ""}
                placeholder="https://…"
                style={input}
                onChange={(e) => setPhotoPreview(e.target.value.trim())}
              />

              <label htmlFor="cat-file" style={label}>…ou importer une photo (remplace l&apos;URL)</label>
              <input
                id="cat-file"
                name="imageFile"
                type="file"
                accept="image/*"
                style={{ ...input, padding: "11px 14px", height: "auto" }}
                onChange={async (e) => {
                  // Réduction avant envoi : évite de buter sur la taille de requête.
                  await compressFileInput(e.target);
                  const f = e.target.files?.[0];
                  if (f) setPhotoPreview(URL.createObjectURL(f));
                }}
              />

              {photoPreview && (
                <div style={{ marginTop: 12, height: 110, borderRadius: 14, overflow: "hidden", background: "#F5F3F1" }}>
                  {/* eslint-disable-next-line @next/next/no-img-element */}
                  <img src={photoPreview} alt="Aperçu de la catégorie" style={{ width: "100%", height: "100%", objectFit: "cover" }} />
                </div>
              )}

              {state.error && (
                <div role="alert" style={{ marginTop: 14, padding: "10px 13px", borderRadius: 11, background: "#FDECEC", font: "500 12px var(--font)", color: colors.danger }}>
                  {state.error}
                </div>
              )}

              <button
                type="submit"
                disabled={pending}
                style={{ width: "100%", height: 48, marginTop: 18, borderRadius: 13, border: "none", cursor: pending ? "default" : "pointer", background: colors.brand, color: "#fff", font: "700 14px var(--font)", boxShadow: "0 10px 22px rgba(244,104,46,.3)", opacity: pending ? 0.75 : 1 }}
              >
                {pending ? "Enregistrement…" : category ? "Enregistrer" : "Créer la catégorie"}
              </button>
            </form>
          </div>
        </div>
      )}
    </>
  );
}
