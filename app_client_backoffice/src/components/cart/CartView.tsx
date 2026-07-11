"use client";

import { useRouter } from "next/navigation";
import { useState } from "react";
import Link from "next/link";
import { colors } from "@/lib/theme";
import { price } from "@/lib/format";
import StatusBar from "@/components/device/StatusBar";
import BottomNav from "@/components/navigation/BottomNav";
import Icon from "@/components/ui/Icon";
import { restaurant, currentUser } from "@/data/restaurant";

export type CartItem = {
  slug: string;
  name: string;
  image: string;
  price: number;
  options: string;
  qty: number;
};

const DELIVERY_FEE = 2;

export default function CartView({ items }: { items: CartItem[] }) {
  const router = useRouter();
  const [rows, setRows] = useState(items);

  const setQty = (slug: string, delta: number) =>
    setRows((rs) =>
      rs.map((r) => (r.slug === slug ? { ...r, qty: Math.max(1, r.qty + delta) } : r)),
    );

  const subtotal = rows.reduce((s, r) => s + r.price * r.qty, 0);
  const total = subtotal + DELIVERY_FEE;

  return (
    <div
      style={{
        position: "absolute",
        inset: 0,
        background: "linear-gradient(180deg,#FBDDD0 0%,#FCEAE2 17%,#F6F5F4 30%)",
      }}
    >
      <StatusBar time="10:40" />

      {/* header */}
      <div style={{ display: "flex", alignItems: "center", justifyContent: "space-between", padding: "14px 24px 0" }}>
        <div style={{ width: 44, height: 44, borderRadius: 13, background: "#fff", display: "flex", alignItems: "center", justifyContent: "center", boxShadow: "0 4px 12px rgba(0,0,0,.08)" }}>
          {/* eslint-disable-next-line @next/next/no-img-element */}
          <img src={restaurant.logo} alt="Canari" style={{ width: 30, height: "auto" }} />
        </div>
        <span style={{ font: "700 19px var(--font)", color: colors.ink }}>My Cart</span>
        <div style={{ width: 44, height: 44, borderRadius: "50%", overflow: "hidden", boxShadow: "0 0 0 2px #fff, 0 4px 12px rgba(0,0,0,.12)" }}>
          {/* eslint-disable-next-line @next/next/no-img-element */}
          <img src={currentUser.avatar} alt="Profil" style={{ width: "100%", height: "100%", objectFit: "cover" }} />
        </div>
      </div>

      {/* items + summary */}
      <div className="noscroll" style={{ position: "absolute", top: 110, left: 0, right: 0, bottom: 158, overflowY: "auto", padding: "10px 24px 0" }}>
        {rows.map((r) => (
          <div key={r.slug} style={{ display: "flex", alignItems: "center", gap: 14, background: "#fff", borderRadius: 20, boxShadow: "0 6px 18px rgba(0,0,0,.07)", padding: 12, marginBottom: 14 }}>
            <Link href={`/produit/${r.slug}`} style={{ width: 70, height: 70, borderRadius: 16, overflow: "hidden", flex: "none" }}>
              {/* eslint-disable-next-line @next/next/no-img-element */}
              <img src={r.image} alt={r.name} style={{ width: "100%", height: "100%", objectFit: "cover" }} />
            </Link>
            <div style={{ flex: 1 }}>
              <div style={{ font: "600 15px var(--font)", color: colors.ink }}>{r.name}</div>
              <div style={{ font: "400 12px var(--font)", color: colors.inkMute, marginTop: 2 }}>{r.options}</div>
              <div style={{ font: "700 15px var(--font)", color: colors.brand, marginTop: 6 }}>{price(r.price * r.qty)}</div>
            </div>
            <div style={{ display: "flex", alignItems: "center", gap: 10, flex: "none" }}>
              <button
                onClick={() => setQty(r.slug, -1)}
                style={{ width: 30, height: 30, borderRadius: 9, background: colors.peachB, color: colors.brand, font: "700 18px var(--font)", lineHeight: 0 }}
                aria-label="Diminuer"
              >
                −
              </button>
              <span style={{ font: "700 14px var(--font)", color: colors.ink }}>{r.qty}</span>
              <button
                onClick={() => setQty(r.slug, 1)}
                style={{ width: 30, height: 30, borderRadius: 9, background: colors.brand, color: "#fff", font: "700 18px var(--font)", lineHeight: 0 }}
                aria-label="Augmenter"
              >
                +
              </button>
            </div>
          </div>
        ))}

        {/* summary */}
        <div style={{ background: "#fff", borderRadius: 20, boxShadow: "0 6px 18px rgba(0,0,0,.07)", padding: 18, marginTop: 2 }}>
          <Row label="Subtotal" value={price(subtotal)} />
          <Row label="Delivery fee" value={price(DELIVERY_FEE)} />
          <div style={{ height: 1, background: "#f0f0f0", margin: "6px 0 12px" }} />
          <div style={{ display: "flex", justifyContent: "space-between", alignItems: "center" }}>
            <span style={{ font: "700 16px var(--font)", color: colors.ink }}>Total</span>
            <span style={{ font: "800 18px var(--font)", color: colors.brand }}>{price(total)}</span>
          </div>
        </div>
      </div>

      {/* checkout */}
      <div style={{ position: "absolute", left: 0, right: 0, bottom: 84, padding: "10px 24px 16px", background: "#F6F5F4" }}>
        <button
          onClick={() => router.push("/paiement")}
          style={{ width: "100%", height: 58, borderRadius: 30, background: colors.brand, color: "#fff", font: "700 16px var(--font)", boxShadow: "0 10px 24px rgba(244,104,46,.35)" }}
        >
          Checkout&nbsp;•&nbsp;{price(total)}
        </button>
      </div>

      <BottomNav />
    </div>
  );
}

function Row({ label, value }: { label: string; value: string }) {
  return (
    <div style={{ display: "flex", justifyContent: "space-between", alignItems: "center", marginBottom: 12 }}>
      <span style={{ font: "400 14px var(--font)", color: colors.inkMute }}>{label}</span>
      <span style={{ font: "600 14px var(--font)", color: colors.ink }}>{value}</span>
    </div>
  );
}
