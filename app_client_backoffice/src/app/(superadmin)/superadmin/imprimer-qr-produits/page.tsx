import Link from "next/link";
import QrCode from "@/components/admin/QrCode";
import PrintButton from "@/components/admin/PrintButton";
import { createClient } from "@/lib/supabase/server";
import { getAdminSession } from "@/lib/session";
import { REMOTE_TABLE_LABEL, productQrUrl } from "@/lib/qr-config";

/**
 * Une étiquette QR PAR PRODUIT — chevalet de table, vitrine, flyer.
 *
 * Scanné, chaque QR pose le contexte du restaurant (via la table « En ligne »)
 * puis ouvre directement la fiche du plat : photo, description, ingrédients.
 * C'est le passage par `/t/<jeton>?next=/produit/<slug>` qui rend cela
 * possible — un lien direct vers `/produit/<slug>` n'aurait aucun contexte et
 * retomberait sur le restaurant de repli.
 *
 * Hors du groupe (panel) : pas de sidebar, la page est le document.
 */
export default async function PrintProductQrPage({
  searchParams,
}: {
  searchParams: Promise<{ [key: string]: string | string[] | undefined }>;
}) {
  // Le layout (panel) ne couvre pas cette page : la garde est explicite.
  const session = await getAdminSession();
  if (!session) {
    return (
      <div style={{ padding: 40, fontFamily: "var(--font)", font: "600 14px var(--font)" }}>
        Accès réservé à l&apos;équipe Guesto.{" "}
        <Link href="/superadmin/login" style={{ color: "#8A4FBE" }}>Se connecter</Link>
      </div>
    );
  }

  const params = await searchParams;
  const restaurantId = typeof params.restaurant === "string" ? params.restaurant : "";
  const supabase = await createClient();

  const [{ data: resto }, { data: table }, { data: produits }] = await Promise.all([
    supabase
      .from("restaurants")
      .select("id, name, logo_url, accent_color, theme")
      .eq("id", restaurantId)
      .maybeSingle(),
    supabase
      .from("tables")
      .select("qr_token")
      .eq("restaurant_id", restaurantId)
      .eq("label", REMOTE_TABLE_LABEL)
      .maybeSingle(),
    supabase
      .from("products")
      .select("id, slug, name, is_available, categories ( name )")
      .eq("restaurant_id", restaurantId)
      .eq("is_available", true)
      .order("sort_order"),
  ]);

  if (!resto) {
    return (
      <div style={{ padding: 40, fontFamily: "var(--font)", font: "600 14px var(--font)" }}>
        Restaurant introuvable.
      </div>
    );
  }

  const token = table?.qr_token as string | undefined;
  const theme = (resto.theme ?? {}) as { primary?: string };
  const couleur = theme.primary ?? (resto.accent_color as string) ?? "#F4682E";
  type Prod = { id: string; slug: string; name: string; categories: { name: string } | null };
  const liste = (produits ?? []) as unknown as Prod[];

  return (
    <div style={{ minHeight: "100dvh", background: "#F5F3F1", fontFamily: "var(--font)" }}>
      <style>{`
        @media print {
          .no-print { display: none !important; }
          body { background: #fff !important; }

          /* LE FOND COLORÉ DOIT SORTIR. Par défaut, les navigateurs retirent
             les aplats et les images de fond à l'impression (économie d'encre)
             — nos étiquettes sortaient blanches, sans la couleur du
             restaurant. La propriete print-color-adjust: exact le leur
             interdit. La case
             « Graphiques d'arrière-plan » de Chrome fait la même chose ; on ne
             compte pas dessus, personne ne la coche. */
          .qr-page, .qr-page * {
            -webkit-print-color-adjust: exact !important;
            print-color-adjust: exact !important;
          }

          /* Une étiquette ne se coupe JAMAIS en deux entre deux pages : une
             moitié de QR ne se scanne pas. */
          .qr-sheet { break-inside: avoid; page-break-inside: avoid; }
        }

        /* A4 portrait. Deux étiquettes par ligne : au format paysage 1050×600,
           une carte fait ~92 mm de large dans une page utile de 186 mm — deux
           tiennent côte à côte, et la planche passe de 40 pages à 20. */
        @page { size: A4 portrait; margin: 10mm; }
        .qr-grid {
          display: grid;
          grid-template-columns: repeat(2, 1fr);
          gap: 10mm 8mm;
        }
        @media (max-width: 700px) {
          /* À l'écran sur un téléphone, deux colonnes rendraient les QR
             illisibles — l'aperçu repasse sur une seule. L'impression, elle,
             garde ses deux colonnes : la règle @page ne dépend pas de la
             fenêtre. */
          .qr-grid { grid-template-columns: 1fr; }
        }
      `}</style>

      <div className="no-print" style={{ display: "flex", alignItems: "center", justifyContent: "space-between", gap: 14, maxWidth: 820, margin: "0 auto", padding: "22px 20px 0", flexWrap: "wrap" }}>
        <Link href="/superadmin/restaurants" style={{ display: "flex", alignItems: "center", gap: 8, font: "600 13px var(--font)", color: "#5C5560" }}>
          <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2.2"><path d="M15 6l-6 6 6 6" /></svg>
          Retour aux restaurants
        </Link>
        {token && <PrintButton />}
      </div>

      <div className="no-print" style={{ maxWidth: 820, margin: "16px auto 0", padding: "0 20px" }}>
        <div style={{ font: "700 20px var(--font)", color: "#1A1520" }}>
          {resto.name as string} — {liste.length} produit{liste.length > 1 ? "s" : ""}
        </div>
        <div style={{ font: "500 12.5px/1.6 var(--font)", color: "#9A9299", marginTop: 4 }}>
          Chaque QR ouvre la fiche du plat, contexte du restaurant déjà posé.
          Format <b>A4, deux par ligne</b>, fond coloré compris. Dans la fenêtre
          d&apos;impression, choisissez <b>Destination → Enregistrer au format
          PDF</b>.
        </div>
      </div>

      <div className="qr-page" style={{ maxWidth: 820, margin: "18px auto 40px", padding: "0 20px 20px" }}>
        {!token ? (
          <div className="no-print" style={{ padding: "26px 20px", borderRadius: 16, background: "#FDF0E3", font: "500 13px/1.6 var(--font)", color: "#8A5A1F" }}>
            Ce restaurant n&apos;a pas encore de table « En ligne ». Les QR par
            produit passent par elle — créez-la depuis sa fiche
            (« 🍔 Type &amp; QR en ligne »), puis revenez.
          </div>
        ) : liste.length === 0 ? (
          <div className="no-print" style={{ padding: "26px 20px", borderRadius: 16, background: "#fff", font: "500 13px var(--font)", color: "#9A9299", textAlign: "center" }}>
            Aucun produit disponible dans la carte de cet établissement.
          </div>
        ) : (
          <div className="qr-grid">
            {liste.map((p) => (
              <div key={p.id} className="qr-sheet">
                <div className="no-print" style={{ font: "600 12px var(--font)", color: "#9A9299", marginBottom: 6 }}>
                  {p.name}
                  {p.categories?.name ? ` · ${p.categories.name}` : ""}
                </div>
                <QrCode
                  variant="card"
                  value={productQrUrl(token, p.slug)}
                  title={resto.name as string}
                  subtitle={p.name}
                  restaurantLogo={(resto.logo_url as string) ?? ""}
                  restaurantColor={couleur}
                />
                {/* Trait de coupe : il dit où passer les ciseaux sans entamer
                    l'étiquette voisine. */}
                <div style={{ borderBottom: "1px dashed #CFC7C0", marginTop: 10 }} />
              </div>
            ))}
          </div>
        )}
      </div>
    </div>
  );
}
