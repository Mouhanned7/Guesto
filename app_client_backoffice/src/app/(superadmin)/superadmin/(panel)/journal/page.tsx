import Link from "next/link";
import {
  getGlobalLog,
  getRestaurantOptions,
  isBackofficeSchemaReady,
  type GlobalLogEntry,
} from "@/data/superadmin";

const ACCENT = "#8A4FBE";

/** Pas de pagination serveur : on relit simplement `n` lignes (50, 100, 150…). */
const STEP = 50;

const TYPE_STYLE: Record<GlobalLogEntry["type"], { icon: string; bg: string }> = {
  order: { icon: "🧾", bg: "#FCEAE2" },
  payment: { icon: "💳", bg: "#E7F6EC" },
  rating: { icon: "⭐", bg: "#FFF6DF" },
};

/** « 12 juil. à 18:04 » — le journal remonte loin, la date complète s'impose. */
function formatWhen(iso: string): string {
  const d = new Date(iso);
  return (
    d.toLocaleDateString("fr-FR", { day: "2-digit", month: "short" }) +
    " à " +
    d.toLocaleTimeString("fr-FR", { hour: "2-digit", minute: "2-digit" })
  );
}

/**
 * Journal global de la plateforme : commandes, paiements et avis de TOUS les
 * restaurants, du plus récent au plus ancien — filtrable par restaurant,
 * période (aujourd'hui / 7 j / 30 j) et jour précis. Composant serveur :
 * chaque filtre et « Afficher plus » sont de simples liens/formulaires GET.
 */
export default async function SuperJournalPage({
  searchParams,
}: {
  searchParams: Promise<{ [key: string]: string | string[] | undefined }>;
}) {
  const params = await searchParams;
  const raw = typeof params.n === "string" ? parseInt(params.n, 10) : NaN;
  // 50 par défaut ; borné pour qu'un `?n=` fantaisiste ne charge pas la base.
  const limit = Number.isFinite(raw) ? Math.min(Math.max(raw, STEP), 1000) : STEP;

  const resto = typeof params.resto === "string" ? params.resto : "";
  const date = typeof params.date === "string" ? params.date : "";
  // Période glissante — le jour précis prime.
  const period = date ? "" : typeof params.p === "string" ? params.p : "";

  // Patch SQL absent : le layout affiche l'écran d'installation.
  if (!(await isBackofficeSchemaReady())) return null;

  const todayIso = new Date().toLocaleDateString("sv-SE");
  const [{ entries, hasMore }, restaurants] = await Promise.all([
    getGlobalLog(limit, {
      restaurantId: resto || undefined,
      day: date || (period === "jour" ? todayIso : undefined),
      days: period === "7" ? 7 : period === "30" ? 30 : undefined,
    }),
    getRestaurantOptions(),
  ]);

  // Liens des filtres : changer un filtre remet la pagination à 50.
  const jHref = (patch: { resto?: string; p?: string; date?: string; n?: number }) => {
    const next = { resto, p: period, date, ...patch };
    const q = new URLSearchParams();
    if (next.resto) q.set("resto", next.resto);
    if (next.date) q.set("date", next.date);
    else if (next.p) q.set("p", next.p);
    if (patch.n) q.set("n", String(patch.n));
    const s = q.toString();
    return `/superadmin/journal${s ? `?${s}` : ""}`;
  };

  const chip = (active: boolean): React.CSSProperties => ({
    display: "inline-flex",
    alignItems: "center",
    padding: "0 13px",
    height: 34,
    borderRadius: 10,
    background: active ? ACCENT : "#fff",
    color: active ? "#fff" : "#5C5560",
    font: "600 12px var(--font)",
    whiteSpace: "nowrap",
    border: active ? "none" : "1px solid #E4DFDA",
  });

  const selectedName = resto ? restaurants.find((r) => r.id === resto)?.name : "";

  return (
    <div>
      <div style={{ font: "700 24px var(--font)", color: "#1A1520" }}>Journal d&apos;activité</div>
      <div style={{ font: "500 13px var(--font)", color: "#9A9299", marginTop: 3 }}>
        Commandes, paiements et avis
        {selectedName ? ` · ${selectedName}` : " de tous les restaurants"}
        {" · "}
        {entries.length}
        {hasMore ? "+" : ""} événement{entries.length > 1 ? "s" : ""}
      </div>

      {/* ---- Filtres : période, jour précis, restaurant --------------------- */}
      <div style={{ display: "flex", gap: 8, flexWrap: "wrap", alignItems: "center", marginTop: 16 }}>
        {([["", "Tout"], ["jour", "Aujourd'hui"], ["7", "7 j"], ["30", "30 j"]] as const).map(([value, label]) => (
          <Link key={value || "all"} href={jHref({ p: value, date: "" })} style={chip(!date && period === value)}>
            {label}
          </Link>
        ))}
        {/* Formulaire GET unique : restaurant + jour précis. La page reste un
            composant serveur — aucun état client. */}
        <form method="get" action="/superadmin/journal" style={{ display: "flex", gap: 8, flexWrap: "wrap", alignItems: "center" }}>
          {period && <input type="hidden" name="p" value={period} />}
          <select
            name="resto"
            defaultValue={resto}
            aria-label="Filtrer par restaurant"
            style={{ height: 34, maxWidth: 220, borderRadius: 10, border: "1px solid #E4DFDA", background: resto ? "#F5EEF9" : "#fff", color: "#1A1520", font: "600 12px var(--font)", padding: "0 8px" }}
          >
            <option value="">Tous les restaurants</option>
            {restaurants.map((r) => (
              <option key={r.id} value={r.id}>
                {r.name}
              </option>
            ))}
          </select>
          <input
            type="date"
            name="date"
            defaultValue={date}
            max={todayIso}
            aria-label="Choisir un jour précis"
            style={{ height: 34, borderRadius: 10, border: "1px solid #E4DFDA", background: date ? "#F5EEF9" : "#fff", color: "#5C5560", font: "600 12px var(--font)", padding: "0 8px" }}
          />
          <button type="submit" style={{ ...chip(true), border: "none", cursor: "pointer" }}>
            Appliquer
          </button>
        </form>
      </div>

      <div style={{ display: "flex", flexDirection: "column", gap: 8, marginTop: 18 }}>
        {entries.map((e, i) => (
          <div
            key={i}
            style={{ display: "flex", alignItems: "center", gap: 12, background: "#fff", borderRadius: 13, padding: "11px 14px", boxShadow: "0 4px 12px rgba(23,19,28,.04)" }}
          >
            <span style={{ width: 32, height: 32, borderRadius: 10, background: TYPE_STYLE[e.type].bg, display: "flex", alignItems: "center", justifyContent: "center", flex: "none", fontSize: 15 }}>
              {TYPE_STYLE[e.type].icon}
            </span>
            <span style={{ flex: 1, minWidth: 0 }}>
              <span style={{ display: "block", font: "600 11px var(--font)", color: ACCENT, letterSpacing: ".03em" }}>
                {e.restaurant}
              </span>
              <span style={{ display: "block", font: "500 12.5px var(--font)", color: "#1A1520", marginTop: 2 }}>
                {e.label}
              </span>
            </span>
            <span style={{ flex: "none", font: "500 11px var(--font)", color: "#9A9299" }}>{formatWhen(e.at)}</span>
          </div>
        ))}

        {entries.length === 0 && (
          <div style={{ padding: "28px 20px", borderRadius: 15, background: "#fff", font: "500 13px var(--font)", color: "#9A9299", textAlign: "center" }}>
            Aucune activité pour ces filtres.
          </div>
        )}
      </div>

      {/* Rendu SEULEMENT s'il reste des lignes (lecture de limit + 1 en amont).
          Les filtres posés sont conservés. */}
      {hasMore && (
        <div style={{ display: "flex", justifyContent: "center", marginTop: 18 }}>
          <Link
            href={jHref({ n: limit + STEP })}
            style={{ padding: "10px 22px", borderRadius: 12, background: "#fff", color: ACCENT, font: "600 13px var(--font)", boxShadow: "0 4px 12px rgba(23,19,28,.05)", border: "1px solid #E4DFDA" }}
          >
            Afficher plus ({STEP} de plus)
          </Link>
        </div>
      )}
    </div>
  );
}
