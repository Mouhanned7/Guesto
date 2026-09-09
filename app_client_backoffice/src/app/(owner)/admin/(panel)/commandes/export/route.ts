import { getOwner } from "@/data/admin";
import { createClient } from "@/lib/supabase/server";

/**
 * EXPORT COMPTABLE — une ligne par ARTICLE, sur une plage de dates.
 *
 * ── Généré à la demande, jamais stocké ─────────────────────────────────────
 * Les commandes sont déjà en base : une archive de tickets en serait un
 * doublon. 200 commandes/jour × 4 articles × 1 an ≈ 35 Mo — qu'on ne garde
 * nulle part, puisqu'on sait les reproduire. Un PDF par ticket aurait pesé
 * 2 à 7 Go sur un disque que personne ne surveille.
 *
 * ── Une ligne par ARTICLE, pas par commande ────────────────────────────────
 * C'est ce que demandent les comptables : le détail permet de refaire
 * n'importe quel agrégat, l'inverse n'est pas vrai.
 *
 * ── Les deux détails qui font qu'Excel l'ouvre du premier coup ─────────────
 *   · séparateur POINT-VIRGULE — Excel en configuration française le reconnaît
 *     sans boîte de dialogue d'import, et les noms de produits contiennent des
 *     virgules (« Tomate, mozzarella, basilic ») ;
 *   · BOM UTF-8 — sans lui, « Crêpe » s'affiche « CrÃªpe ».
 *
 * Usage : /admin/commandes/export?du=2026-09-01&au=2026-09-30
 * Sans dates : le mois en cours.
 */

/** Colonnes monétaires : toujours trois décimales, le millime est la devise. */
const dt = (v: unknown) => (Number(v) || 0).toFixed(3);

type LigneExport = {
  created_at: string;
  order_number: number | null;
  status: string;
  payment_status: string;
  total_amount: number | string;
  remise_montant: number | string | null;
  tables: { label: string | null } | null;
  order_items: {
    product_name: string;
    qty: number;
    unit_price: number | string;
    remise_montant: number | string | null;
    offert: boolean | null;
    tva_taux: number | string | null;
    note: string | null;
    item_status?: string | null;
    products: { categories: { name: string | null } | null } | null;
  }[];
};

export async function GET(request: Request) {
  let owner;
  try {
    owner = await getOwner();
  } catch {
    return new Response("Non autorisé", { status: 401 });
  }

  const url = new URL(request.url);
  const aujourdhui = new Date();
  const defautDu = new Date(aujourdhui.getFullYear(), aujourdhui.getMonth(), 1);

  const du = url.searchParams.get("du") || defautDu.toISOString().slice(0, 10);
  const au = url.searchParams.get("au") || aujourdhui.toISOString().slice(0, 10);

  // Une date de fin s'entend INCLUSE : un comptable qui demande « au 30 »
  // attend le 30 en entier. On borne donc au lendemain, en strict.
  const lendemain = new Date(`${au}T00:00:00Z`);
  lendemain.setUTCDate(lendemain.getUTCDate() + 1);

  const supabase = await createClient();

  // ⚠️ Chaîne `select` écrite d'un seul tenant : concaténée, elle cesse d'être
  // une littérale et l'inférence de types de supabase-js décroche.
  const { data, error } = await supabase
    .from("orders")
    .select(
      "created_at, order_number, status, payment_status, total_amount, remise_montant, tables ( label ), order_items ( product_name, qty, unit_price, remise_montant, offert, tva_taux, note, item_status, products ( categories ( name ) ) )",
    )
    .eq("restaurant_id", owner.restaurantId)
    // Ni paniers abandonnés, ni annulées : ce fichier va à la comptabilité,
    // il ne doit contenir que des ventes.
    .not("status", "in", "(selection,cancelled)")
    .gte("created_at", `${du}T00:00:00Z`)
    .lt("created_at", lendemain.toISOString())
    .order("created_at", { ascending: true });

  if (error) return new Response(`Export impossible : ${error.message}`, { status: 500 });

  const header = [
    "Date",
    "Heure",
    "Commande",
    "Table",
    "Catégorie",
    "Produit",
    "Quantité",
    "Prix unitaire",
    "Remise ligne",
    "Offert",
    "Total ligne",
    "TVA %",
    "Consigne",
    "Statut commande",
    "Règlement",
    "Remise note",
    "Total note",
  ];

  const rows: string[][] = [];
  for (const o of (data ?? []) as unknown as LigneExport[]) {
    const d = new Date(o.created_at);
    // Format tunisien : jour/mois/année. Une date ISO dans Excel français est
    // lue comme du texte, et ne se trie plus.
    const date = d.toLocaleDateString("fr-FR");
    const heure = d.toLocaleTimeString("fr-FR", { hour: "2-digit", minute: "2-digit" });

    for (const i of o.order_items ?? []) {
      // Un ajout refusé par le serveur, ou une ligne annulée, n'est pas vendu.
      if ((i.item_status ?? "accepted") === "rejected") continue;

      const brut = (Number(i.unit_price) || 0) * (i.qty || 0);
      const remise = Number(i.remise_montant) || 0;
      const total = i.offert ? 0 : Math.max(brut - remise, 0);

      rows.push([
        date,
        heure,
        o.order_number ? `#${o.order_number}` : "",
        o.tables?.label ?? "",
        i.products?.categories?.name ?? "Sans catégorie",
        i.product_name,
        String(i.qty ?? 0),
        dt(i.unit_price),
        dt(remise),
        i.offert ? "Oui" : "",
        dt(total),
        i.tva_taux != null ? String(i.tva_taux) : "",
        i.note ?? "",
        o.status,
        o.payment_status,
        dt(o.remise_montant),
        dt(o.total_amount),
      ]);
    }
  }

  const esc = (v: string) => `"${v.replace(/"/g, '""')}"`;
  const csv =
    "\uFEFF" + [header, ...rows].map((r) => r.map((v) => esc(String(v))).join(";")).join("\r\n");

  const slug = owner.restaurantName
    .normalize("NFD")
    .replace(/[\u0300-\u036f]/g, "")
    .toLowerCase()
    .replace(/[^a-z0-9]+/g, "-")
    .replace(/(^-|-$)/g, "");

  return new Response(csv, {
    headers: {
      "Content-Type": "text/csv; charset=utf-8",
      "Content-Disposition": `attachment; filename="ventes-${slug || "guesto"}-${du}_${au}.csv"`,
    },
  });
}
