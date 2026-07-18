"use client";

import { useActionState, useEffect } from "react";
import { useRouter } from "next/navigation";
import Link from "next/link";
import { colors } from "@/lib/theme";
import { saveProduct, deleteProduct, type ActionState } from "@/lib/admin-actions";
import type { AdminCategory, AdminProduct } from "@/data/admin";

const input: React.CSSProperties = {
  width: "100%",
  height: 46,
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
 * Création / édition d'un produit. Règle Guesto : pas de produit sans photo
 * (URL ou fichier uploadé vers Storage) — vérifiée aussi côté action.
 * Ouvert via /admin/menu?produit=nouveau|<id> ; fermé par navigation.
 */
export default function ProductForm({
  product,
  categories,
  defaultCategoryId,
}: {
  product: AdminProduct | null;
  categories: AdminCategory[];
  defaultCategoryId?: string;
}) {
  const router = useRouter();
  const [state, formAction, pending] = useActionState<ActionState, FormData>(saveProduct, {});

  useEffect(() => {
    if (state.success) router.push("/admin/menu");
  }, [state.success, router]);

  return (
    <div style={{ position: "fixed", inset: 0, zIndex: 70, display: "flex", justifyContent: "center", alignItems: "center" }}>
      <Link href="/admin/menu" aria-label="Fermer" style={{ position: "absolute", inset: 0, background: "rgba(23,19,28,.32)" }} />
      <div className="noscroll" style={{ position: "relative", width: 480, maxWidth: "94vw", maxHeight: "92dvh", overflowY: "auto", background: "#fff", borderRadius: 22, boxShadow: "0 30px 70px rgba(23,19,28,.3)", padding: 28, fontFamily: "var(--font)" }}>
        <div style={{ display: "flex", alignItems: "center", justifyContent: "space-between" }}>
          <div style={{ font: "700 19px var(--font)", color: "#1A1520" }}>
            {product ? `Modifier « ${product.name} »` : "Nouveau produit"}
          </div>
          <Link href="/admin/menu" aria-label="Fermer" style={{ width: 32, height: 32, borderRadius: 10, background: "#F5F3F1", display: "flex", alignItems: "center", justifyContent: "center" }}>
            <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="#5C5560" strokeWidth="2.2"><path d="M6 6l12 12M18 6L6 18" /></svg>
          </Link>
        </div>

        <form action={formAction} style={{ marginTop: 12 }}>
          {product && <input type="hidden" name="id" value={product.id} />}

          <label htmlFor="p-name" style={label}>Nom du produit</label>
          <input id="p-name" name="name" required defaultValue={product?.name ?? ""} placeholder="Couscous à l'agneau" style={input} />

          <div style={{ display: "flex", gap: 12 }}>
            <div style={{ flex: 1 }}>
              <label htmlFor="p-price" style={label}>Prix (DT)</label>
              <input id="p-price" name="price" required inputMode="decimal" defaultValue={product ? String(product.price) : ""} placeholder="18,500" style={input} />
            </div>
            <div style={{ flex: 1.4 }}>
              <label htmlFor="p-cat" style={label}>Catégorie</label>
              <select id="p-cat" name="categoryId" defaultValue={product?.categoryId ?? defaultCategoryId ?? ""} style={{ ...input, appearance: "none" }}>
                <option value="">Sans catégorie</option>
                {categories.map((c) => (
                  <option key={c.id} value={c.id}>{c.name}</option>
                ))}
              </select>
            </div>
          </div>

          <label htmlFor="p-promo" style={label}>Prix promo (DT, optionnel — place le produit dans « Offres »)</label>
          <input id="p-promo" name="promoPrice" inputMode="decimal" defaultValue={product?.promoPrice != null ? String(product.promoPrice) : ""} placeholder="14,900" style={input} />

          <label htmlFor="p-tagline" style={label}>Accroche (optionnel)</label>
          <input id="p-tagline" name="tagline" defaultValue={product?.tagline ?? ""} placeholder="Le classique du dimanche" style={input} />

          <label htmlFor="p-desc" style={label}>Description</label>
          <textarea id="p-desc" name="description" rows={3} defaultValue={product?.description ?? ""} placeholder="Préparation, accompagnements…" style={{ ...input, height: "auto", padding: "12px 14px", resize: "vertical", fontFamily: "var(--font)" }} />

          {/* section ingrédients */}
          <div style={{ margin: "18px 0 0", padding: "14px", borderRadius: 14, background: "#F9F7F5" }}>
            <div style={{ font: "700 12px var(--font)", color: "#1A1520", letterSpacing: ".04em" }}>INGRÉDIENTS</div>
            <label htmlFor="p-ingredients" style={{ ...label, margin: "10px 0 7px", color: "#5C5560", fontWeight: 500 }}>
              Séparés par des virgules — affichés sur la fiche produit de l&apos;app client.
            </label>
            <input
              id="p-ingredients"
              name="ingredients"
              defaultValue={product?.ingredients.join(", ") ?? ""}
              placeholder="Semoule, agneau, pois chiches, harissa"
              style={input}
            />
          </div>

          <label htmlFor="p-image" style={label}>Photo — obligatoire (URL)</label>
          <input id="p-image" name="imageUrl" defaultValue={product?.imageUrl ?? ""} placeholder="https://…" style={input} />

          <label htmlFor="p-file" style={label}>…ou téléverser une photo (remplace l&apos;URL)</label>
          <input id="p-file" name="imageFile" type="file" accept="image/*" style={{ ...input, padding: "11px 14px", height: "auto" }} />

          <label htmlFor="p-video" style={label}>Vidéo (URL, recommandé)</label>
          <input id="p-video" name="videoUrl" defaultValue={product?.videoUrl ?? ""} placeholder="https://…" style={input} />

          <label htmlFor="p-badge" style={label}>Badge promo (optionnel — met le plat « À la une »)</label>
          <input id="p-badge" name="badge" defaultValue={product?.badge ?? ""} placeholder="-30%, Nouveau, Menu du jour…" style={input} />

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
            {pending ? "Enregistrement…" : product ? "Enregistrer les modifications" : "Ajouter au menu"}
          </button>
        </form>

        {product && (
          <form action={deleteProduct} style={{ marginTop: 10 }}>
            <input type="hidden" name="id" value={product.id} />
            <button type="submit" style={{ width: "100%", height: 44, borderRadius: 13, border: `1px solid ${colors.danger}44`, cursor: "pointer", background: "#fff", color: colors.danger, font: "600 13px var(--font)" }}>
              Supprimer définitivement
            </button>
            <div style={{ font: "400 11px/1.5 var(--font)", color: "#B0A8AE", textAlign: "center", marginTop: 8 }}>
              Pour retirer le plat du menu sans le perdre, utilisez plutôt l&apos;interrupteur « Actif » — il rejoindra la section Inactifs.
            </div>
          </form>
        )}
      </div>
    </div>
  );
}
