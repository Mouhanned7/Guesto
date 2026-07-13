import { notFound } from "next/navigation";
import StatusBar from "@/components/device/StatusBar";
import BottomNav from "@/components/navigation/BottomNav";
import BackButton from "@/components/navigation/BackButton";
import DishCard from "@/components/menu/DishCard";
import Icon from "@/components/ui/Icon";
import { colors } from "@/lib/theme";
import { getCategory } from "@/data/categories";
import { getProducts, getProductsByCategory } from "@/data/products";

const FILTERS = ["Tout", "Épicé", "Végé", "Top"];

export default async function CategoryPage({
  params,
}: {
  params: Promise<{ slug: string }>;
}) {
  const { slug } = await params;
  const category = await getCategory(slug);
  if (!category) notFound();

  let dishes = await getProductsByCategory(slug);
  if (dishes.length < 4) {
    const all = await getProducts();
    const shown = new Set(dishes.map((d) => d.id));
    const extra = all.filter((p) => !shown.has(p.id));
    dishes = [...dishes, ...extra].slice(0, 6);
  }

  return (
    <div
      style={{
        position: "absolute",
        inset: 0,
        background: "linear-gradient(180deg,#FBDDD0 0%,#FCEAE2 17%,#F6F5F4 30%)",
        display: "flex",
        flexDirection: "column",
      }}
    >
      <StatusBar time="10:40" />

      {/* header */}
      <div style={{ display: "flex", alignItems: "center", justifyContent: "space-between", padding: "14px 24px 0" }}>
        <BackButton />
        <span style={{ font: "700 19px var(--font)", color: colors.ink }}>{category.name}</span>
        <div style={{ width: 44, height: 44, borderRadius: 13, background: "#fff", display: "flex", alignItems: "center", justifyContent: "center", boxShadow: "0 4px 12px rgba(0,0,0,.08)" }}>
          <Icon name="search" size={20} color="#1a1a1a" strokeWidth={1.9} />
        </div>
      </div>

      {/* filter chips */}
      <div style={{ display: "flex", gap: 10, padding: "18px 24px 0", overflow: "hidden" }}>
        {FILTERS.map((f, i) => (
          <span
            key={f}
            style={{
              flex: "none",
              height: 34,
              padding: "0 16px",
              display: "flex",
              alignItems: "center",
              borderRadius: 18,
              background: i === 0 ? colors.brand : "#fff",
              color: i === 0 ? "#fff" : "#7a7a7a",
              font: "600 13px var(--font)",
              boxShadow: i === 0 ? "0 6px 14px rgba(244,104,46,.3)" : "0 4px 12px rgba(0,0,0,.05)",
            }}
          >
            {f}
          </span>
        ))}
      </div>

      <div style={{ display: "flex", alignItems: "center", justifyContent: "space-between", padding: "18px 24px 0" }}>
        <span style={{ font: "700 16px var(--font)", color: colors.ink }}>{dishes.length} plats</span>
        <span style={{ display: "flex", alignItems: "center", gap: 5, font: "500 13px var(--font)", color: colors.inkMute }}>
          Sort
          <Icon name="chevronRight" size={15} color={colors.inkMute} strokeWidth={2} style={{ transform: "rotate(90deg)" }} />
        </span>
      </div>

      {/* product grid */}
      <div className="noscroll" style={{ flex: 1, overflowY: "auto", padding: "16px 24px 100px" }}>
        <div style={{ display: "grid", gridTemplateColumns: "1fr 1fr", gap: 14 }}>
          {dishes.map((p) => (
            <DishCard key={p.slug} product={p} height={158} radius={20} />
          ))}
        </div>
      </div>

      <BottomNav />
    </div>
  );
}
