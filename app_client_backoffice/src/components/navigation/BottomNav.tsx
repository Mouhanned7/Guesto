"use client";

import Link from "next/link";
import { usePathname } from "next/navigation";
import Icon, { type IconName } from "@/components/ui/Icon";
import { colors } from "@/lib/theme";

const TABS: { href: string; icon: IconName; activeIcon: IconName; label: string }[] = [
  { href: "/menu", icon: "home", activeIcon: "home", label: "Home" },
  { href: "/favoris", icon: "heartOutline", activeIcon: "heart", label: "Favorites" },
  { href: "/panier", icon: "cart", activeIcon: "cart", label: "Cart" },
  { href: "/profil", icon: "user", activeIcon: "user", label: "Profile" },
];

/** Compact, smooth floating tab bar shared by the main client screens. */
export default function BottomNav() {
  const path = usePathname();

  return (
    <nav
      style={{
        position: "absolute",
        bottom: 16,
        left: "50%",
        transform: "translateX(-50%)",
        display: "flex",
        alignItems: "center",
        gap: 4,
        height: 60,
        padding: "0 8px",
        borderRadius: 30,
        background: "#fff",
        boxShadow: "0 14px 34px rgba(23,19,28,.18), 0 2px 8px rgba(0,0,0,.05)",
        zIndex: 30,
      }}
    >
      {TABS.map((tab) => {
        const active = path === tab.href;
        return (
          <Link
            key={tab.href}
            href={tab.href}
            aria-label={tab.label}
            style={{
              display: "flex",
              alignItems: "center",
              justifyContent: "center",
              gap: active ? 8 : 0,
              height: 44,
              width: active ? "auto" : 44,
              padding: active ? "0 16px" : 0,
              borderRadius: 22,
              background: active ? "color-mix(in srgb, var(--brand, #F4682E) 26%, #fff)" : "transparent",
              transition: "background .25s ease, gap .25s ease, padding .25s ease",
            }}
          >
            <Icon
              name={active ? tab.activeIcon : tab.icon}
              size={active ? 20 : 23}
              color={active ? colors.brand : "#b9b6bd"}
              strokeWidth={1.9}
            />
            {active && <span style={{ font: "600 14px var(--font)", color: colors.brand }}>{tab.label}</span>}
          </Link>
        );
      })}
    </nav>
  );
}
