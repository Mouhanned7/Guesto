"use client";

import { useRouter } from "next/navigation";
import { useState, type ReactNode } from "react";
import { colors } from "@/lib/theme";
import { price } from "@/lib/format";
import StatusBar from "@/components/device/StatusBar";
import BackButton from "@/components/navigation/BackButton";
import Icon from "@/components/ui/Icon";
import { restaurant } from "@/data/restaurant";

type Method = { id: string; title: string; sub: string; iconBg: string; icon: ReactNode };

const METHODS: Method[] = [
  {
    id: "cash",
    title: "Cash",
    sub: "Pay physically at the counter",
    iconBg: "#FCEAE2",
    icon: (
      <svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="#F4682E" strokeWidth="1.8">
        <rect x="2" y="6" width="20" height="12" rx="2" />
        <circle cx="12" cy="12" r="2.6" />
      </svg>
    ),
  },
  {
    id: "points",
    title: "Canari Points",
    sub: "1,250 pts available · ≈ $12.50",
    iconBg: "#FFF6DF",
    icon: <Icon name="star" size={22} color={colors.star} />,
  },
  {
    id: "card",
    title: "Credit / Debit Card",
    sub: "Visa ···· 4291",
    iconBg: "#E9F1FF",
    icon: (
      <svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="#2A6FDB" strokeWidth="1.8">
        <rect x="2" y="5" width="20" height="14" rx="3" />
        <path d="M2 10h20" />
      </svg>
    ),
  },
];

export default function PaymentView({
  total = 23.5,
  itemCount = 2,
}: {
  total?: number;
  itemCount?: number;
}) {
  const router = useRouter();
  const [selected, setSelected] = useState("cash");

  return (
    <div style={{ position: "absolute", inset: 0, background: "linear-gradient(180deg,#FBDDD0 0%,#FCEAE2 17%,#F6F5F4 30%)" }}>
      <StatusBar time="10:40" />

      {/* header */}
      <div style={{ display: "flex", alignItems: "center", justifyContent: "space-between", padding: "14px 24px 0" }}>
        <BackButton size={40} />
        <span style={{ font: "700 19px var(--font)", color: colors.ink }}>Payment Method</span>
        <div style={{ width: 40 }} />
      </div>

      {/* total card */}
      <div style={{ margin: "20px 24px 0", background: "#fff", borderRadius: 20, boxShadow: "0 8px 20px rgba(0,0,0,.07)", padding: "16px 18px", display: "flex", alignItems: "center", justifyContent: "space-between" }}>
        <div>
          <div style={{ font: "400 13px var(--font)", color: colors.inkMute }}>Total to pay</div>
          <div style={{ font: "800 26px var(--font)", color: colors.brand, marginTop: 2 }}>{price(total)}</div>
        </div>
        <div style={{ textAlign: "right" }}>
          <div style={{ font: "400 12px var(--font)", color: colors.inkMute }}>{itemCount} items</div>
          <div style={{ font: "600 13px var(--font)", color: colors.ink, marginTop: 2 }}>Table {restaurant.table}</div>
        </div>
      </div>

      {/* methods */}
      <div style={{ padding: "24px 24px 0" }}>
        <div style={{ font: "700 16px var(--font)", color: colors.ink, marginBottom: 14 }}>Choose how to pay</div>
        {METHODS.map((m) => {
          const on = selected === m.id;
          return (
            <button
              key={m.id}
              onClick={() => setSelected(m.id)}
              style={{
                width: "100%",
                display: "flex",
                alignItems: "center",
                gap: 14,
                background: "#fff",
                borderRadius: 18,
                boxShadow: "0 6px 16px rgba(0,0,0,.06)",
                padding: 14,
                marginBottom: 12,
                border: `2px solid ${on ? colors.brand : "transparent"}`,
                textAlign: "left",
              }}
            >
              <div style={{ width: 46, height: 46, borderRadius: 13, background: m.iconBg, display: "flex", alignItems: "center", justifyContent: "center", flex: "none" }}>
                {m.icon}
              </div>
              <div style={{ flex: 1 }}>
                <div style={{ font: "600 15px var(--font)", color: colors.ink }}>{m.title}</div>
                <div style={{ font: "400 12px var(--font)", color: colors.inkMute, marginTop: 2 }}>{m.sub}</div>
              </div>
              <div
                style={{
                  width: 22,
                  height: 22,
                  borderRadius: "50%",
                  border: `2px solid ${on ? colors.brand : "#d8d8d8"}`,
                  display: "flex",
                  alignItems: "center",
                  justifyContent: "center",
                  flex: "none",
                }}
              >
                {on && <div style={{ width: 11, height: 11, borderRadius: "50%", background: colors.brand }} />}
              </div>
            </button>
          );
        })}
      </div>

      {/* confirm */}
      <div style={{ position: "absolute", left: 0, right: 0, bottom: 0, padding: "16px 24px 30px" }}>
        <button
          onClick={() => router.push("/notation")}
          style={{ width: "100%", height: 58, borderRadius: 30, background: colors.brand, color: "#fff", font: "700 16px var(--font)", boxShadow: "0 10px 24px rgba(244,104,46,.35)" }}
        >
          Confirm &amp; Pay&nbsp;•&nbsp;{price(total)}
        </button>
      </div>
    </div>
  );
}
