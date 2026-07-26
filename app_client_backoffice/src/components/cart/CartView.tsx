"use client";

import { useRouter } from "next/navigation";
import { useState, useTransition } from "react";
import Link from "next/link";
import { colors } from "@/lib/theme";
import { price } from "@/lib/format";
import { setItemQty, removeItem, submitSelection } from "@/lib/order-actions";
import type { CartLine, CartStatus } from "@/data/cart";
import StatusBar from "@/components/device/StatusBar";
import BottomNav from "@/components/navigation/BottomNav";
import Icon from "@/components/ui/Icon";
import { PushOptIn } from "@/components/push/OneSignalProvider";

export default function CartView({
  orderId,
  status,
  orderNumber,
  items,
  logo,
  avatar,
}: {
  orderId: string | null;
  status: CartStatus;
  orderNumber: number | null;
  items: CartLine[];
  logo: string;
  avatar: string;
}) {
  const router = useRouter();
  const [rows, setRows] = useState(items);
  const [error, setError] = useState<string | null>(null);
  const [pending, startTransition] = useTransition();

  const editable = status === "selection" && orderId !== null;

  const changeQty = (line: CartLine, delta: number) => {
    if (!editable) return;
    const next = line.qty + delta;
    // Optimiste : l'UI bouge tout de suite, Supabase suit (RLS côté serveur).
    setRows((rs) => (next <= 0 ? rs.filter((r) => r.id !== line.id) : rs.map((r) => (r.id === line.id ? { ...r, qty: next } : r))));
    startTransition(async () => {
      const res = next <= 0 ? await removeItem(line.id) : await setItemQty(line.id, next);
      if (res.error) {
        setError(res.error);
        router.refresh();
      }
    });
  };

  const submit = () => {
    if (!orderId) return;
    startTransition(async () => {
      const res = await submitSelection(orderId);
      if (res.error) setError(res.error);
      else router.refresh();
    });
  };

  const subtotal = rows.reduce((s, r) => s + r.price * r.qty, 0);

  return (
    <div
      style={{
        position: "absolute",
        inset: 0,
        background: "linear-gradient(180deg,color-mix(in srgb, var(--brand, #F4682E) 24%, #fff) 0%,color-mix(in srgb, var(--brand, #F4682E) 12%, #fff) 17%,#F6F5F4 30%)",
      }}
    >
      <StatusBar time="10:40" />

      {/* header */}
      <div style={{ display: "flex", alignItems: "center", justifyContent: "space-between", padding: "14px 24px 0" }}>
        <Link href="/menu" aria-label="Menu" style={{ width: 44, height: 44, borderRadius: 13, background: "#fff", display: "flex", alignItems: "center", justifyContent: "center", boxShadow: "0 4px 12px rgba(0,0,0,.08)", overflow: "hidden" }}>
          {/* eslint-disable-next-line @next/next/no-img-element */}
          <img src={logo} alt="Logo" style={{ width: "100%", height: "100%", objectFit: "cover" }} />
        </Link>
        <span style={{ font: "700 19px var(--font)", color: colors.ink }}>Mon panier</span>
        <div style={{ width: 44, height: 44, borderRadius: "50%", overflow: "hidden", boxShadow: "0 0 0 2px #fff, 0 4px 12px rgba(0,0,0,.12)" }}>
          {/* eslint-disable-next-line @next/next/no-img-element */}
          <img src={avatar} alt="Profil" style={{ width: "100%", height: "100%", objectFit: "cover" }} />
        </div>
      </div>

      {/* items + summary */}
      <div className="noscroll" style={{ position: "absolute", top: 110, left: 0, right: 0, bottom: 158, overflowY: "auto", padding: "10px 24px 0" }}>
        {error && (
          <div style={{ background: "#FDECEC", color: "#D64545", borderRadius: 14, padding: "12px 16px", font: "500 13px var(--font)", marginBottom: 14 }}>
            {error}
          </div>
        )}

        {status === "pending_confirmation" && (
          <div style={{ background: "#FDF0E3", borderRadius: 20, boxShadow: "0 6px 18px rgba(0,0,0,.07)", padding: 18, marginBottom: 14, display: "flex", gap: 12, alignItems: "center" }}>
            <span style={{ width: 10, height: 10, borderRadius: "50%", background: "#C7841E", flex: "none", animation: "pulse 1.6s ease-in-out infinite" }} />
            <div>
              <div style={{ font: "700 14px var(--font)", color: "#C7841E" }}>
                Commande {orderNumber ? `#${orderNumber} ` : ""}envoyée !
              </div>
              <div style={{ font: "400 12px var(--font)", color: colors.inkMute, marginTop: 2 }}>
                Le serveur arrive à votre table pour confirmer.
              </div>
              {/* Le suivi d'état a de la valeur maintenant : on propose le push
                  ici, sur un geste du client (et non au chargement de l'app). */}
              <PushOptIn
                label="Me prévenir de l'avancement"
                style={{ marginTop: 10, height: 38, font: "600 12px var(--font)" }}
              />
            </div>
          </div>
        )}

        {rows.length === 0 ? (
          <div style={{ background: "#fff", borderRadius: 20, boxShadow: "0 6px 18px rgba(0,0,0,.07)", padding: "38px 24px", textAlign: "center" }}>
            <Icon name="cart" size={34} color={colors.inkMute} strokeWidth={1.5} />
            <div style={{ font: "700 16px var(--font)", color: colors.ink, marginTop: 12 }}>Votre panier est vide</div>
            <div style={{ font: "400 13px var(--font)", color: colors.inkMute, marginTop: 4 }}>
              Parcourez le menu et ajoutez vos plats préférés.
            </div>
            <Link
              href="/menu"
              style={{ display: "inline-block", marginTop: 16, padding: "12px 26px", borderRadius: 24, background: colors.brand, color: "#fff", font: "700 14px var(--font)", textDecoration: "none" }}
            >
              Voir le menu
            </Link>
          </div>
        ) : (
          <>
            {rows.map((r) => (
              <div key={r.id} style={{ display: "flex", alignItems: "center", gap: 14, background: "#fff", borderRadius: 20, boxShadow: "0 6px 18px rgba(0,0,0,.07)", padding: 12, marginBottom: 14 }}>
                <Link href={r.slug ? `/produit/${r.slug}` : "/menu"} style={{ width: 70, height: 70, borderRadius: 16, overflow: "hidden", flex: "none" }}>
                  {/* eslint-disable-next-line @next/next/no-img-element */}
                  <img loading="lazy" decoding="async" src={r.image} alt={r.name} style={{ width: "100%", height: "100%", objectFit: "cover" }} />
                </Link>
                <div style={{ flex: 1 }}>
                  <div style={{ font: "600 15px var(--font)", color: colors.ink }}>{r.name}</div>
                  <div style={{ font: "400 12px var(--font)", color: colors.inkMute, marginTop: 2 }}>{r.options}</div>
                  <div style={{ font: "700 15px var(--font)", color: colors.brand, marginTop: 6 }}>{price(r.price * r.qty)}</div>
                </div>
                {editable ? (
                  <div style={{ display: "flex", alignItems: "center", gap: 10, flex: "none" }}>
                    <button
                      onClick={() => changeQty(r, -1)}
                      style={{ width: 30, height: 30, borderRadius: 9, background: colors.peachB, color: colors.brand, font: "700 18px var(--font)", lineHeight: 0 }}
                      aria-label="Diminuer"
                    >
                      −
                    </button>
                    <span style={{ font: "700 14px var(--font)", color: colors.ink }}>{r.qty}</span>
                    <button
                      onClick={() => changeQty(r, 1)}
                      style={{ width: 30, height: 30, borderRadius: 9, background: colors.brand, color: "#fff", font: "700 18px var(--font)", lineHeight: 0 }}
                      aria-label="Augmenter"
                    >
                      +
                    </button>
                  </div>
                ) : (
                  <span style={{ font: "700 14px var(--font)", color: colors.ink, flex: "none" }}>×{r.qty}</span>
                )}
              </div>
            ))}

            {/* summary */}
            <div style={{ background: "#fff", borderRadius: 20, boxShadow: "0 6px 18px rgba(0,0,0,.07)", padding: 18, marginTop: 2 }}>
              <Row label="Sous-total" value={price(subtotal)} />
              <Row label="Service" value="Inclus" />
              <div style={{ height: 1, background: "#f0f0f0", margin: "6px 0 12px" }} />
              <div style={{ display: "flex", justifyContent: "space-between", alignItems: "center" }}>
                <span style={{ font: "700 16px var(--font)", color: colors.ink }}>Total</span>
                <span style={{ font: "800 18px var(--font)", color: colors.brand }}>{price(subtotal)}</span>
              </div>
            </div>
          </>
        )}
      </div>

      {/* action principale */}
      <div style={{ position: "absolute", left: 0, right: 0, bottom: 84, padding: "10px 24px 16px", background: "#F6F5F4" }}>
        {status === "pending_confirmation" ? (
          <button
            onClick={() => router.push("/paiement")}
            style={{ width: "100%", height: 58, borderRadius: 30, background: colors.brand, color: "#fff", border: "none", font: "700 16px var(--font)", boxShadow: "0 10px 24px color-mix(in srgb, var(--brand, #F4682E) 35%, transparent)" }}
          >
            Passer au paiement
          </button>
        ) : (
          <button
            onClick={submit}
            disabled={pending || rows.length === 0 || !orderId}
            style={{
              width: "100%",
              height: 58,
              borderRadius: 30,
              background: colors.brand,
              color: "#fff",
              font: "700 16px var(--font)",
              boxShadow: "0 10px 24px color-mix(in srgb, var(--brand, #F4682E) 35%, transparent)",
              opacity: pending || rows.length === 0 || !orderId ? 0.55 : 1,
            }}
          >
            {pending ? "Envoi…" : <>Envoyer au serveur&nbsp;•&nbsp;{price(subtotal)}</>}
          </button>
        )}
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
