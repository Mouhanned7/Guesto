"use client";

import { useRouter } from "next/navigation";
import Icon from "@/components/ui/Icon";

/** Rounded white "back" tile used in screen headers. */
export default function BackButton({
  size = 44,
  radius = 13,
}: {
  size?: number;
  radius?: number;
}) {
  const router = useRouter();
  return (
    <button
      onClick={() => router.back()}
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
