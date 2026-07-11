"use client";

import { useRouter } from "next/navigation";
import { useState } from "react";
import { colors } from "@/lib/theme";
import StatusBar from "@/components/device/StatusBar";
import BackButton from "@/components/navigation/BackButton";
import StarRow from "@/components/ui/StarRow";

type Dish = { name: string; image: string };

export default function RatingView({ dishes }: { dishes: Dish[] }) {
  const router = useRouter();
  const [restaurant, setRestaurant] = useState(5);
  const [service, setService] = useState(4);
  const [dishRatings, setDishRatings] = useState<number[]>(dishes.map((_, i) => (i === 0 ? 5 : 4)));

  const setDish = (idx: number, v: number) =>
    setDishRatings((rs) => rs.map((r, i) => (i === idx ? v : r)));

  return (
    <div style={{ position: "absolute", inset: 0, background: "linear-gradient(180deg,#FBDDD0 0%,#FCEAE2 17%,#F6F5F4 30%)" }}>
      <div className="noscroll" style={{ position: "absolute", inset: 0, overflowY: "auto", paddingBottom: 104 }}>
        <StatusBar />

        <div style={{ display: "flex", alignItems: "center", justifyContent: "space-between", padding: "14px 24px 0" }}>
          <BackButton size={40} />
          <span style={{ font: "700 19px var(--font)", color: colors.ink }}>Rate Your Visit</span>
          <div style={{ width: 40 }} />
        </div>

        {/* success */}
        <div style={{ textAlign: "center", padding: "14px 24px 0" }}>
          <div style={{ width: 74, height: 74, borderRadius: "50%", background: "#1F8A5B", display: "flex", alignItems: "center", justifyContent: "center", margin: "0 auto", boxShadow: "0 10px 24px rgba(31,138,91,.35)" }}>
            <svg width="36" height="36" viewBox="0 0 24 24" fill="none" stroke="#fff" strokeWidth="2.6" strokeLinecap="round" strokeLinejoin="round">
              <path d="M5 12.5l4.5 4.5L19 7" />
            </svg>
          </div>
          <div style={{ font: "700 19px var(--font)", color: colors.ink, marginTop: 14 }}>Thanks for dining with us!</div>
          <div style={{ font: "400 13px var(--font)", color: colors.inkMute, marginTop: 4 }}>Order #CN-2048 · How was everything?</div>
        </div>

        <div style={{ padding: "22px 24px 0" }}>
          <RateCard label="Restaurant" value={restaurant} onChange={setRestaurant} />
          <RateCard label="Service" value={service} onChange={setService} mb={20} />

          <div style={{ display: "flex", alignItems: "baseline", justifyContent: "space-between", marginBottom: 12 }}>
            <span style={{ font: "700 16px var(--font)", color: colors.ink }}>Food &amp; Menu</span>
            <span style={{ font: "400 12px var(--font)", color: colors.inkMute }}>Rate each dish</span>
          </div>

          {dishes.map((d, i) => (
            <div key={d.name} style={{ display: "flex", alignItems: "center", gap: 13, background: "#fff", borderRadius: 16, boxShadow: "0 6px 16px rgba(0,0,0,.06)", padding: "11px 14px", marginBottom: 12 }}>
              <div style={{ width: 46, height: 46, borderRadius: 12, overflow: "hidden", flex: "none" }}>
                {/* eslint-disable-next-line @next/next/no-img-element */}
                <img src={d.image} alt={d.name} style={{ width: "100%", height: "100%", objectFit: "cover" }} />
              </div>
              <div style={{ flex: 1 }}>
                <div style={{ font: "600 14px var(--font)", color: colors.ink }}>{d.name}</div>
                <div style={{ marginTop: 6 }}>
                  <StarRow value={dishRatings[i]} onChange={(v) => setDish(i, v)} size={18} gap={4} />
                </div>
              </div>
            </div>
          ))}

          <div style={{ background: "#fff", borderRadius: 16, boxShadow: "0 6px 16px rgba(0,0,0,.06)", padding: "14px 16px", font: "400 13px var(--font)", color: "#b5b5b5", minHeight: 64, marginTop: 8 }}>
            Share your thoughts about your visit...
          </div>
        </div>
      </div>

      <div style={{ position: "absolute", left: 0, right: 0, bottom: 0, padding: "16px 24px 30px" }}>
        <button
          onClick={() => router.push("/points")}
          style={{ width: "100%", height: 58, borderRadius: 30, background: colors.brand, color: "#fff", font: "700 16px var(--font)", boxShadow: "0 10px 24px rgba(244,104,46,.35)" }}
        >
          Submit Review
        </button>
      </div>
    </div>
  );
}

function RateCard({ label, value, onChange, mb = 12 }: { label: string; value: number; onChange: (v: number) => void; mb?: number }) {
  return (
    <div style={{ display: "flex", alignItems: "center", justifyContent: "space-between", background: "#fff", borderRadius: 16, boxShadow: "0 6px 16px rgba(0,0,0,.06)", padding: "15px 16px", marginBottom: mb }}>
      <span style={{ font: "600 14px var(--font)", color: colors.ink }}>{label}</span>
      <StarRow value={value} onChange={onChange} />
    </div>
  );
}
