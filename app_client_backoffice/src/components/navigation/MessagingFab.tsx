import Link from "next/link";
import Icon from "@/components/ui/Icon";
import { colors } from "@/lib/theme";

/** Floating messaging button with unread badge. */
export default function MessagingFab({
  count = 3,
  bottom = 100,
}: {
  count?: number;
  bottom?: number;
}) {
  return (
    <Link
      href="/messages"
      style={{
        position: "absolute",
        right: 18,
        bottom,
        width: 56,
        height: 56,
        borderRadius: "50%",
        background: colors.brand,
        display: "flex",
        alignItems: "center",
        justifyContent: "center",
        boxShadow: "0 10px 24px color-mix(in srgb, var(--brand, #F4682E) 45%, transparent)",
        zIndex: 5,
      }}
      aria-label="Messages"
    >
      <Icon name="message" size={26} color="#fff" strokeWidth={1.9} />
      {count > 0 && (
        <span
          style={{
            position: "absolute",
            top: -2,
            right: -2,
            minWidth: 20,
            height: 20,
            padding: "0 5px",
            borderRadius: 10,
            background: "#1F8A5B",
            color: "#fff",
            font: "700 11px var(--font)",
            display: "flex",
            alignItems: "center",
            justifyContent: "center",
            border: "2px solid #fff",
          }}
        >
          {count}
        </span>
      )}
    </Link>
  );
}
