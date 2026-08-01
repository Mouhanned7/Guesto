"use client";

import { useState, useTransition } from "react";
import { getRestaurantLog, type RestaurantLogEntry } from "@/lib/superadmin-actions";

const ACCENT = "#8A4FBE";

const TYPE_STYLE: Record<RestaurantLogEntry["type"], { icon: string; bg: string }> = {
  order: { icon: "🧾", bg: "#FCEAE2" },
  payment: { icon: "💳", bg: "#E7F6EC" },
  rating: { icon: "⭐", bg: "#FFF6DF" },
};

/** « il y a 2 h » / « 12/07 à 18:04 » selon l'ancienneté. */
function formatWhen(iso: string): string {
  const d = new Date(iso);
  const mins = Math.floor((Date.now() - d.getTime()) / 60000);
  if (mins < 1) return "à l'instant";
  if (mins < 60) return `il y a ${mins} min`;
  if (mins < 24 * 60) return `il y a ${Math.floor(mins / 60)} h`;
  return d.toLocaleDateString("fr-FR", { day: "2-digit", month: "2-digit" }) +
    " à " + d.toLocaleTimeString("fr-FR", { hour: "2-digit", minute: "2-digit" });
}

/**
 * Journal d'activité d'un restaurant (fiche superadmin) : commandes,
 * paiements et avis récents, agrégés à la demande — chargé au premier clic,
 * bouton « Actualiser » ensuite.
 */
export default function RestaurantLog({ id }: { id: string }) {
  const [open, setOpen] = useState(false);
  const [entries, setEntries] = useState<RestaurantLogEntry[] | null>(null);
  const [error, setError] = useState<string | null>(null);
  const [loading, startLoading] = useTransition();

  const load = () => {
    setError(null);
    startLoading(async () => {
      const res = await getRestaurantLog(id);
      if (res.error) setError(res.error);
      else setEntries(res.entries ?? []);
    });
  };

  const toggle = () => {
    const next = !open;
    setOpen(next);
    if (next && entries === null && !loading) load();
  };

  return (
    <div style={{ marginTop: 10 }}>
      <button
        type="button"
        onClick={toggle}
        style={{ display: "inline-flex", alignItems: "center", gap: 7, padding: "6px 12px", borderRadius: 10, border: "1px solid #E4DFDA", cursor: "pointer", background: "#fff", color: ACCENT, font: "600 11.5px var(--font)" }}
      >
        {open ? "Masquer le journal ▲" : "📜 Journal d'activité ▾"}
      </button>

      {open && (
        <div style={{ marginTop: 12, padding: 16, borderRadius: 14, background: "#F7F4FA" }}>
          <div style={{ display: "flex", alignItems: "center", justifyContent: "space-between", marginBottom: 12 }}>
            <span style={{ font: "600 11px var(--font)", color: "#9A9299", letterSpacing: ".05em" }}>
              50 DERNIERS ÉVÉNEMENTS · COMMANDES, PAIEMENTS, AVIS
            </span>
            <button
              type="button"
              onClick={load}
              disabled={loading}
              style={{ padding: "5px 11px", borderRadius: 9, border: "1px solid #E4DFDA", cursor: loading ? "default" : "pointer", background: "#fff", color: "#5C5560", font: "600 11px var(--font)", opacity: loading ? 0.6 : 1 }}
            >
              {loading ? "Chargement…" : "Actualiser"}
            </button>
          </div>

          {error && <div style={{ font: "500 12px var(--font)", color: "#D64545" }}>{error}</div>}

          {!error && entries !== null && entries.length === 0 && (
            <div style={{ font: "500 12.5px var(--font)", color: "#9A9299", padding: "10px 0" }}>
              Aucune activité pour ce restaurant pour le moment.
            </div>
          )}

          {!error && entries === null && loading && (
            <div style={{ font: "500 12.5px var(--font)", color: "#9A9299", padding: "10px 0" }}>Chargement du journal…</div>
          )}

          {!error && entries !== null && entries.length > 0 && (
            <div className="noscroll" style={{ display: "flex", flexDirection: "column", gap: 8, maxHeight: 320, overflowY: "auto" }}>
              {entries.map((e, i) => (
                <div key={i} style={{ display: "flex", alignItems: "center", gap: 10, background: "#fff", borderRadius: 11, padding: "9px 12px" }}>
                  <span style={{ width: 30, height: 30, borderRadius: 9, background: TYPE_STYLE[e.type].bg, display: "flex", alignItems: "center", justifyContent: "center", flex: "none", fontSize: 14 }}>
                    {TYPE_STYLE[e.type].icon}
                  </span>
                  <span style={{ flex: 1, minWidth: 0, font: "500 12.5px var(--font)", color: "#1A1520" }}>{e.label}</span>
                  <span style={{ flex: "none", font: "500 11px var(--font)", color: "#9A9299" }}>{formatWhen(e.at)}</span>
                </div>
              ))}
            </div>
          )}
        </div>
      )}
    </div>
  );
}
