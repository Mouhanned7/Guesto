"use client";

import Icon from "@/components/ui/Icon";
import { useGoBack } from "@/lib/go-back";

/** Rounded white "back" tile used in screen headers. */
export default function BackButton({
  size = 44,
  radius = 13,
  fallback = "/menu",
}: {
  size?: number;
  radius?: number;
  /** Destination quand il n'y a PAS d'historique à remonter (écran ouvert
   *  directement : QR, lien partagé, rechargement) — `router.back()` ne
   *  ferait alors rien du tout. */
  fallback?: string;
}) {
  const goBack = useGoBack(fallback);
  return (
    <button
      onClick={goBack}
      style={{
        width: size,
        height: size,
        borderRadius: radius,
        background: "#fff",
        display: "flex",
        alignItems: "center",
        justifyContent: "center",
        boxShadow: "0 4px 12px rgba(0,0,0,.08)",
      }}
      aria-label="Retour"
    >
      <Icon name="chevronLeft" size={20} color="#1a1a1a" strokeWidth={2} />
    </button>
  );
}
