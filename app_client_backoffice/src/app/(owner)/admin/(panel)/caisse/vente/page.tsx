import Link from "next/link";
import EcranVente from "@/components/admin/EcranVente";
import { getAdminMenu, getAdminTables, getOrderDetail } from "@/data/admin";
import { ouvrirVenteCaisse } from "@/lib/admin-actions";
import SubmitButton from "@/components/ui/SubmitButton";
import IdentitePin from "@/components/admin/IdentitePin";

/**
 * L'ÉCRAN DE VENTE de la caisse.
 *
 * ── Ce qui manquait vraiment ──────────────────────────────────────────────
 * Guesto savait tout faire SUR une commande existante — ajouter, remiser,
 * encaisser, imprimer. Mais il ne savait pas en OUVRIR une depuis la caisse.
 * Un client qui prend un café au comptoir n'a scanné aucun QR et n'a pas de
 * serveur en salle : personne ne pouvait créer sa vente. C'est précisément ce
 * qui distingue un système de prise de commande d'une caisse.
 *
 * Deux états, et deux seulement :
 *   · sans `?commande=` → **où encaisse-t-on ?** Une grille de tables, en
 *     grand. C'est le premier geste, il doit tenir en un doigt ;
 *   · avec `?commande=` → l'écran de vente lui-même.
 */
export default async function VentePage({
  searchParams,
}: {
  searchParams: Promise<{ [key: string]: string | string[] | undefined }>;
}) {
  const params = await searchParams;
  const orderId = typeof params.commande === "string" ? params.commande : "";
  const erreur = params.erreur === "1";

  // Sans vente ouverte, inutile de charger la carte entière.
  const [tables, detail, menu] = await Promise.all([
    getAdminTables(),
    orderId ? getOrderDetail(orderId) : Promise.resolve(null),
    orderId ? getAdminMenu() : Promise.resolve({ categories: [], products: [] }),
  ]);

  if (orderId && detail) {
    return (
      <EcranVente
        orderId={detail.id}
        numero={detail.number}
        tableLabel={detail.table}
        total={detail.total}
        restant={detail.restant}
        encaissable={!["paid", "cancelled"].includes(detail.statusRaw)}
        lignes={detail.items.map((it) => ({
          id: it.id,
          nom: it.name,
          qty: it.qty,
          prixUnitaire: it.unitPrice,
          total: it.total,
          remise: it.remise,
          offert: it.offert,
          annule: it.itemStatus === "rejected",
          note: it.note,
        }))}
        categories={menu.categories
          .filter((c) => c.active !== false)
          .map((c) => ({ id: c.id, nom: c.name }))}
        produits={menu.products
          .filter((p) => p.available)
          .map((p) => ({
            id: p.id,
            nom: p.name,
            // Prix INDICATIF : celui qui sera facturé est relu en base par
            // `caisse_ajouter_article`, avec la règle d'offre et le happy
            // hour. Les deux peuvent différer d'une seconde — c'est la base
            // qui a raison.
            prix: p.promoPrice !== null && p.promoPrice < p.price ? p.promoPrice : p.price,
            categorieId: p.categoryId,
          }))}
      />
    );
  }

  // ---- OÙ ENCAISSE-T-ON ? -------------------------------------------------
  return (
    <div style={{ maxWidth: 1000 }}>
      <div style={{ display: "flex", alignItems: "flex-start", justifyContent: "space-between", gap: 16, flexWrap: "wrap" }}>
        <div>
          <h1 style={{ margin: 0, font: "700 22px var(--font)", color: "#1A1520" }}>
            Nouvelle vente
          </h1>
          <p style={{ margin: "6px 0 0", font: "500 13px/1.7 var(--font)", color: "#5C5560", maxWidth: 620 }}>
            Choisissez où encaisser. La vente part <b>directement en cuisine</b> —
            vous avez le client devant vous, il n&apos;y a rien à confirmer
            ensuite.
          </p>
        </div>
        {/* Qui encaisse : sans PIN, tous les gestes de cette vente seront
            attribués au compte du restaurant, c'est-à-dire au patron. */}
        <IdentitePin />
      </div>

      {erreur && (
        <div style={{ marginTop: 18, padding: "14px 16px", borderRadius: 14, background: "#FDECEC", font: "600 13px/1.6 var(--font)", color: "#B23B3B" }}>
          La vente n&apos;a pas pu être ouverte. Si c&apos;est la première fois,
          exécutez <b>supabase/caisse-vente.sql</b> dans le SQL Editor de
          Supabase.
        </div>
      )}

      <div
        style={{ marginTop: 22, display: "grid", gridTemplateColumns: "repeat(auto-fill, minmax(150px, 1fr))", gap: 12 }}
      >
        {tables.map((t) => (
          <form key={t.id} action={ouvrirVenteCaisse}>
            <input type="hidden" name="tableId" value={t.id} />
            <input type="hidden" name="couverts" value="1" />
            <SubmitButton
              pendingLabel="Ouverture…"
              style={{
                width: "100%",
                // 92 px : on vise cette carte du doigt, debout, sans
                // regarder. La recommandation tactile de 44 px vaut pour un
                // téléphone tenu en main, pas pour un comptoir.
                minHeight: 92,
                borderRadius: 16,
                border: "none",
                background: "#fff",
                boxShadow: "0 8px 24px rgba(23,19,28,.06)",
                color: "#1A1520",
                font: "800 19px var(--font)",
                cursor: "pointer",
                display: "flex",
                flexDirection: "column",
                alignItems: "center",
                justifyContent: "center",
                gap: 5,
              }}
            >
              {t.label}
            </SubmitButton>
          </form>
        ))}
      </div>

      {tables.length === 0 && (
        <div style={{ marginTop: 22, padding: "18px 20px", borderRadius: 16, background: "#fff", font: "500 13px/1.7 var(--font)", color: "#5C5560", boxShadow: "0 8px 24px rgba(23,19,28,.05)" }}>
          Aucune table. Créez-en depuis <Link href="/admin/tables" style={{ color: "#F4682E", fontWeight: 700 }}>Tables</Link> —
          la table « En ligne » sert aussi de comptoir.
        </div>
      )}
    </div>
  );
}
