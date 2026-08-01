"use client";

import { useState } from "react";
import { colors } from "@/lib/theme";
import SubmitButton from "@/components/ui/SubmitButton";
import { deleteCategory, moveCategory } from "@/lib/admin-actions";
import type { AdminCategory } from "@/data/admin";
import CategoryForm from "@/components/admin/CategoryForm";

/**
 * Gestion complète des catégories du menu, en un seul écran.
 *
 * Avant, modifier une catégorie supposait de la sélectionner dans le rail, puis
 * de viser deux icônes de 22 px apparues à son coin — et la suppression était
 * refusée dès qu'elle contenait un produit. Tout est regroupé ici : créer,
 * renommer, réordonner, supprimer.
 *
 * L'ordre compte : c'est celui que le client voit sur son téléphone.
 */
export default function CategoryManager({ categories }: { categories: AdminCategory[] }) {
  const [open, setOpen] = useState(false);
  const [confirming, setConfirming] = useState<string | null>(null);

  return (
    <>
      <button
        type="button"
        onClick={() => setOpen(true)}
        style={{ display: "flex", alignItems: "center", gap: 8, padding: "0 16px", height: 44, border: "1px solid #E4DFDA", borderRadius: 13, cursor: "pointer", background: "#fff", color: "#5C5560", font: "600 13px var(--font)" }}
      >
        <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2">
          <path d="M4 6h16M4 12h16M4 18h10" />
        </svg>
        Catégories
        <span style={{ font: "600 11px var(--font)", color: "#9A9299" }}>{categories.length}</span>
      </button>

      {!open ? null : (
        <div
          onClick={() => setOpen(false)}
          style={{ position: "fixed", inset: 0, background: "rgba(23,19,28,.32)", display: "flex", alignItems: "center", justifyContent: "center", zIndex: 70, padding: 16 }}
        >
          <div
            onClick={(e) => e.stopPropagation()}
            className="noscroll"
            style={{ width: 520, maxWidth: "100%", maxHeight: "88dvh", overflowY: "auto", background: "#fff", borderRadius: 22, boxShadow: "0 30px 70px rgba(23,19,28,.3)", padding: 26, fontFamily: "var(--font)" }}
          >
            <div style={{ display: "flex", alignItems: "center", justifyContent: "space-between", gap: 12 }}>
              <div>
                <div style={{ font: "700 19px var(--font)", color: "#1A1520" }}>Catégories du menu</div>
                <div style={{ font: "500 12px var(--font)", color: "#9A9299", marginTop: 3 }}>
                  L&apos;ordre ci-dessous est celui vu par vos clients.
                </div>
              </div>
              <button
                onClick={() => setOpen(false)}
                aria-label="Fermer"
                style={{ width: 32, height: 32, borderRadius: 10, border: "none", cursor: "pointer", background: "#F5F3F1", display: "flex", alignItems: "center", justifyContent: "center", flex: "none" }}
              >
                <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="#5C5560" strokeWidth="2.2"><path d="M6 6l12 12M18 6L6 18" /></svg>
              </button>
            </div>

            <div style={{ marginTop: 18, display: "flex", flexDirection: "column", gap: 8 }}>
              {categories.length === 0 && (
                <div style={{ padding: "26px 16px", borderRadius: 14, background: "#FAF8F6", font: "500 13px var(--font)", color: "#9A9299", textAlign: "center" }}>
                  Aucune catégorie — créez-en une pour organiser votre menu.
                </div>
              )}

              {categories.map((c, i) => (
                <div
                  key={c.id}
                  style={{ display: "flex", alignItems: "center", gap: 11, padding: "10px 12px", borderRadius: 14, background: "#FAF8F6", flexWrap: "wrap" }}
                >
                  {/* réordonnancement */}
                  <div style={{ display: "flex", flexDirection: "column", gap: 3, flex: "none" }}>
                    <MoveButton id={c.id} direction="up" disabled={i === 0} />
                    <MoveButton id={c.id} direction="down" disabled={i === categories.length - 1} />
                  </div>

                  {c.imageUrl ? (
                    /* eslint-disable-next-line @next/next/no-img-element */
                    <img src={c.imageUrl} alt="" style={{ width: 38, height: 38, borderRadius: 11, objectFit: "cover", flex: "none" }} />
                  ) : (
                    <span style={{ width: 38, height: 38, borderRadius: 11, background: "#EDE8E3", display: "flex", alignItems: "center", justifyContent: "center", fontSize: 17, flex: "none" }}>
                      {c.emoji || "🍽️"}
                    </span>
                  )}

                  <div style={{ flex: "1 1 130px", minWidth: 0 }}>
                    <div style={{ font: "600 14px var(--font)", color: "#1A1520", overflow: "hidden", textOverflow: "ellipsis", whiteSpace: "nowrap" }}>
                      {c.name}
                    </div>
                    <div style={{ font: "500 11px var(--font)", color: "#9A9299", marginTop: 1 }}>
                      {c.count} produit{c.count > 1 ? "s" : ""}
                    </div>
                  </div>

                  <div style={{ display: "flex", alignItems: "center", gap: 7, flex: "none" }}>
                    <CategoryForm category={c} />
                    <button
                      type="button"
                      onClick={() => setConfirming(confirming === c.id ? null : c.id)}
                      title={`Supprimer « ${c.name} »`}
                      aria-label={`Supprimer ${c.name}`}
                      style={{ width: 26, height: 26, borderRadius: 9, border: "none", cursor: "pointer", background: "#FDECEC", color: colors.danger, display: "flex", alignItems: "center", justifyContent: "center" }}
                    >
                      <svg width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2.2">
                        <path d="M4 7h16M9 7V5h6v2M7 7l1 13h8l1-13" />
                      </svg>
                    </button>
                  </div>

                  {confirming === c.id && (
                    <div style={{ flexBasis: "100%", padding: "11px 13px", borderRadius: 12, background: "#FDECEC", marginTop: 2 }}>
                      <div style={{ font: "500 12px/1.5 var(--font)", color: "#8C2F2B" }}>
                        {/* Un owner qui supprime « Desserts » redoute de perdre
                            ses 12 desserts : on dit explicitement ce qui arrive. */}
                        Supprimer « {c.name} » ?{" "}
                        {c.count > 0
                          ? `Ses ${c.count} produit${c.count > 1 ? "s" : ""} ${c.count > 1 ? "sont conservés" : "est conservé"} et ${c.count > 1 ? "passent" : "passe"} en « sans catégorie ».`
                          : "Elle est vide, rien d'autre ne change."}
                      </div>
                      <div style={{ display: "flex", gap: 8, marginTop: 10 }}>
                        <form action={deleteCategory}>
                          <input type="hidden" name="id" value={c.id} />
                          {/* Confirmation déjà posée par ce bandeau : le bouton
                              n'ajoute que l'état de chargement. */}
                          <SubmitButton
                            pendingLabel="Suppression…"
                            style={{ height: 34, padding: "0 14px", borderRadius: 10, border: "none", background: colors.danger, color: "#fff", font: "700 12px var(--font)" }}
                          >
                            Supprimer
                          </SubmitButton>
                        </form>
                        <button
                          type="button"
                          onClick={() => setConfirming(null)}
                          style={{ height: 34, padding: "0 14px", borderRadius: 10, border: "1px solid #E4DFDA", cursor: "pointer", background: "#fff", color: "#5C5560", font: "600 12px var(--font)" }}
                        >
                          Annuler
                        </button>
                      </div>
                    </div>
                  )}
                </div>
              ))}
            </div>

            <div style={{ marginTop: 16, paddingTop: 16, borderTop: "1px solid #ECE8E4" }}>
              <CategoryForm />
            </div>
          </div>
        </div>
      )}
    </>
  );
}

/** Flèche de réordonnancement — un cran par clic, désactivée aux extrémités. */
function MoveButton({ id, direction, disabled }: { id: string; direction: "up" | "down"; disabled: boolean }) {
  return (
    <form action={moveCategory}>
      <input type="hidden" name="id" value={id} />
      <input type="hidden" name="direction" value={direction} />
      <button
        type="submit"
        disabled={disabled}
        aria-label={direction === "up" ? "Monter" : "Descendre"}
        title={direction === "up" ? "Monter" : "Descendre"}
        style={{
          width: 22,
          height: 17,
          borderRadius: 6,
          border: "none",
          cursor: disabled ? "default" : "pointer",
          background: disabled ? "transparent" : "#EDE8E3",
          color: disabled ? "#DCD5CE" : "#5C5560",
          display: "flex",
          alignItems: "center",
          justifyContent: "center",
          padding: 0,
        }}
      >
        <svg width="11" height="11" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="3">
          {direction === "up" ? <path d="M6 15l6-6 6 6" /> : <path d="M6 9l6 6 6-6" />}
        </svg>
      </button>
    </form>
  );
}
