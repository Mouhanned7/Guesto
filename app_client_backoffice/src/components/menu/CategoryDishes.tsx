"use client";

import { useMemo, useState } from "react";
import type { Product } from "@/lib/types";
import { colors } from "@/lib/theme";
import Icon from "@/components/ui/Icon";
import BackButton from "@/components/navigation/BackButton";
import DishCard from "@/components/menu/DishCard";

/** Options de tri applicables à n'importe quelle catégorie. */
const SORTS = [
  { key: "popular", label: "Populaires" },
  { key: "price-asc", label: "Prix croissant" },
  { key: "price-desc", label: "Prix décroissant" },
  { key: "rating", label: "Mieux notés" },
  { key: "name", label: "Nom (A–Z)" },
] as const;
type SortKey = (typeof SORTS)[number]["key"];

function haystack(p: Product): string {
  return [
    p.name, p.tagline ?? "", p.description ?? "", p.badge ?? "",
    ...(p.ingredients ?? []), ...(p.allergens ?? []),
  ].join(" ").toLowerCase();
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
  categoryName = "",
}: {
  dishes: Product[];
  favoriteIds: string[];
  categoryName?: string;
}) {
  const [query, setQuery] = useState("");
  const [searchOpen, setSearchOpen] = useState(false);
  const [sort, setSort] = useState<SortKey>("popular");
  const [sortOpen, setSortOpen] = useState(false);

  const favSet = useMemo(() => new Set(favoriteIds), [favoriteIds]);
  const visible = useMemo(() => {
    const q = query.trim().toLowerCase();
    const filtered = q ? dishes.filter((p) => haystack(p).includes(q)) : dishes;
    return sortDishes(filtered, sort);
  }, [dishes, query, sort]);
  const sortLabel = SORTS.find((s) => s.key === sort)!.label;

  return (
    <>
      {/* header : retour + NOM DE LA CATÉGORIE + icône de recherche.
          Le champ de saisie ne s'affiche qu'au tap sur l'icône (repliable). */}
      <div style={{ display: "flex", alignItems: "center", gap: 12, padding: "14px 24px 0" }}>
        <BackButton />
        {searchOpen ? (
          <div style={{ flex: 1, height: 44, background: "#fff", borderRadius: 14, display: "flex", alignItems: "center", gap: 10, padding: "0 14px", boxShadow: "0 4px 12px rgba(0,0,0,.06)" }}>
            <Icon name="search" size={18} color={colors.inkMute} strokeWidth={1.9} />
            <input
              value={query}
              autoFocus
              onChange={(e) => setQuery(e.target.value)}
              placeholder={categoryName ? `Rechercher dans ${categoryName}…` : "Rechercher un plat…"}
              aria-label="Rechercher un plat"
              style={{ flex: 1, minWidth: 0, border: "none", outline: "none", background: "transparent", font: "500 14px var(--font)", color: colors.ink }}
            />
            <button
              onClick={() => { setQuery(""); setSearchOpen(false); }}
              aria-label="Fermer la recherche"
              style={{ lineHeight: 0, color: colors.inkMute, font: "600 16px var(--font)" }}
            >
              ✕
            </button>
          </div>
        ) : (
          <>
            <span style={{ flex: 1, textAlign: "center", font: "700 19px var(--font)", color: colors.ink, whiteSpace: "nowrap", overflow: "hidden", textOverflow: "ellipsis" }}>
              {categoryName || "Menu"}
            </span>
            <button
              onClick={() => setSearchOpen(true)}
              aria-label="Rechercher un plat"
              style={{ width: 44, height: 44, borderRadius: 13, background: "#fff", display: "flex", alignItems: "center", justifyContent: "center", flex: "none", boxShadow: "0 4px 12px rgba(0,0,0,.06)", border: "none", cursor: "pointer" }}
            >
              <Icon name="search" size={19} color={colors.ink} strokeWidth={1.9} />
            </button>
          </>
        )}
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
            Aucun plat ne correspond à votre recherche.
          </div>
        ) : (
          /* 2 colonnes sur téléphone, 3 dès la tablette, 4 au-delà — et des
             cartes d'autant plus hautes qu'elles sont larges (globals.css). */
          <div className="dish-grid">
            {visible.map((p) => (
              <DishCard
                key={p.slug}
                product={p}
                height="var(--dish-h, 158px)"
                radius={20}
                favorite={favSet.has(p.id)}
              />
            ))}
          </div>
        )}
      </div>
    </>
  );
}
