"use client";

import { useMemo, useState } from "react";
import type { Product } from "@/lib/types";
import { colors } from "@/lib/theme";
import Icon from "@/components/ui/Icon";
import DishCard from "@/components/menu/DishCard";

/** Filtres rapides — cohérents avec les plats (piquant, végé, mis en avant). */
const FILTERS = ["Tout", "Épicé", "Végé", "Top"] as const;
type Filter = (typeof FILTERS)[number];

/** Options de tri applicables à n'importe quelle catégorie. */
const SORTS = [
  { key: "popular", label: "Populaires" },
  { key: "price-asc", label: "Prix croissant" },
  { key: "price-desc", label: "Prix décroissant" },
  { key: "rating", label: "Mieux notés" },
  { key: "name", label: "Nom (A–Z)" },
] as const;
type SortKey = (typeof SORTS)[number]["key"];

// Mots-clés pour classer un plat à partir de ses ingrédients / description.
const SPICY = ["harissa", "piment", "épic", "epic", "spicy", "pimen", "chili", "merguez", "arrabiata"];
const MEAT = [
  "viande", "poulet", "boeuf", "bœuf", "agneau", "mouton", "merguez", "jambon", "charcut",
  "kefta", "steak", "escalope", "saucisse", "dinde", "canard", "veau", "lard", "bacon",
  "thon", "poisson", "crevette", "calmar", "calamar", "poulpe", "seiche", "fruits de mer",
  "saumon", "sardine", "anchois", "gambas", "moule", "huître", "huitre",
];

function haystack(p: Product): string {
  return [
    p.name, p.tagline ?? "", p.description ?? "", p.badge ?? "",
    ...(p.ingredients ?? []), ...(p.allergens ?? []),
  ].join(" ").toLowerCase();
}

function matchFilter(p: Product, f: Filter): boolean {
  if (f === "Tout") return true;
  const h = haystack(p);
  if (f === "Épicé") return SPICY.some((k) => h.includes(k));
  if (f === "Végé") return !MEAT.some((k) => h.includes(k));
  if (f === "Top") return Boolean(p.popular) || p.rating >= 4.5;
  return true;
}

function sortDishes(list: Product[], key: SortKey): Product[] {
  const arr = [...list];
  switch (key) {
    case "price-asc":
      return arr.sort((a, b) => a.price - b.price);
    case "price-desc":
      return arr.sort((a, b) => b.price - a.price);
    case "rating":
      return arr.sort((a, b) => b.rating - a.rating || b.reviewCount - a.reviewCount);
    case "name":
      return arr.sort((a, b) => a.name.localeCompare(b.name, "fr"));
    case "popular":
    default:
      return arr.sort(
        (a, b) => Number(Boolean(b.popular)) - Number(Boolean(a.popular)) || b.rating - a.rating,
      );
  }
}

export default function CategoryDishes({
  dishes,
  favoriteIds,
}: {
  dishes: Product[];
  favoriteIds: string[];
}) {
  const [filter, setFilter] = useState<Filter>("Tout");
  const [sort, setSort] = useState<SortKey>("popular");
  const [sortOpen, setSortOpen] = useState(false);

  const favSet = useMemo(() => new Set(favoriteIds), [favoriteIds]);
  const visible = useMemo(
    () => sortDishes(dishes.filter((p) => matchFilter(p, filter)), sort),
    [dishes, filter, sort],
  );
  const sortLabel = SORTS.find((s) => s.key === sort)!.label;

  return (
    <>
      {/* filter chips */}
      <div style={{ display: "flex", gap: 10, padding: "18px 24px 0", overflowX: "auto" }} className="noscroll">
        {FILTERS.map((f) => {
          const on = f === filter;
          return (
            <button
              key={f}
              onClick={() => setFilter(f)}
              style={{
                flex: "none",
                height: 34,
                padding: "0 16px",
                display: "flex",
                alignItems: "center",
                borderRadius: 18,
                border: "none",
                cursor: "pointer",
                background: on ? colors.brand : "#fff",
                color: on ? "#fff" : "#7a7a7a",
                font: "600 13px var(--font)",
                boxShadow: on ? "0 6px 14px rgba(244,104,46,.3)" : "0 4px 12px rgba(0,0,0,.05)",
              }}
            >
              {f}
            </button>
          );
        })}
      </div>

      {/* count + sort */}
      <div style={{ position: "relative", display: "flex", alignItems: "center", justifyContent: "space-between", padding: "18px 24px 0" }}>
        <span style={{ font: "700 16px var(--font)", color: colors.ink }}>
          {visible.length} plat{visible.length > 1 ? "s" : ""}
        </span>

        <button
          onClick={() => setSortOpen((o) => !o)}
          style={{ display: "flex", alignItems: "center", gap: 5, background: "none", border: "none", cursor: "pointer", font: "600 13px var(--font)", color: sortOpen ? colors.brand : colors.inkMute }}
        >
          {sortLabel}
          <Icon name="chevronRight" size={15} color={sortOpen ? colors.brand : colors.inkMute} strokeWidth={2} style={{ transform: sortOpen ? "rotate(-90deg)" : "rotate(90deg)", transition: "transform .15s ease" }} />
        </button>

        {sortOpen && (
          <>
            {/* backdrop pour fermer au clic extérieur */}
            <div onClick={() => setSortOpen(false)} style={{ position: "fixed", inset: 0, zIndex: 20 }} />
            <div style={{ position: "absolute", top: 44, right: 24, zIndex: 21, width: 200, background: "#fff", borderRadius: 16, boxShadow: "0 14px 34px rgba(0,0,0,.16)", overflow: "hidden", padding: 6 }}>
              {SORTS.map((s) => {
                const on = s.key === sort;
                return (
                  <button
                    key={s.key}
                    onClick={() => { setSort(s.key); setSortOpen(false); }}
                    style={{
                      width: "100%",
                      textAlign: "left",
                      display: "flex",
                      alignItems: "center",
                      justifyContent: "space-between",
                      gap: 8,
                      height: 40,
                      padding: "0 12px",
                      borderRadius: 11,
                      border: "none",
                      cursor: "pointer",
                      background: on ? "#FFF1EA" : "transparent",
                      color: on ? colors.brand : colors.ink,
                      font: `${on ? 700 : 500} 13px var(--font)`,
                    }}
                  >
                    {s.label}
                    {on && <Icon name="check" size={16} color={colors.brand} strokeWidth={2.4} />}
                  </button>
                );
              })}
            </div>
          </>
        )}
      </div>

      {/* product grid */}
      <div className="noscroll" style={{ flex: 1, overflowY: "auto", padding: "16px 24px 100px" }}>
        {visible.length === 0 ? (
          <div style={{ textAlign: "center", padding: "40px 20px", font: "500 13px var(--font)", color: colors.inkMute }}>
            Aucun plat ne correspond à ce filtre.
          </div>
        ) : (
          <div style={{ display: "grid", gridTemplateColumns: "1fr 1fr", gap: 14 }}>
            {visible.map((p) => (
              <DishCard key={p.slug} product={p} height={158} radius={20} favorite={favSet.has(p.id)} />
            ))}
          </div>
        )}
      </div>
    </>
  );
}
