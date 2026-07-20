import type { CSSProperties, ReactNode } from "react";

export type IconName =
  | "home"
  | "heart"
  | "heartOutline"
  | "cart"
  | "user"
  | "star"
  | "play"
  | "message"
  | "search"
  | "utensils"
  | "chevronLeft"
  | "chevronRight"
  | "plus"
  | "minus"
  | "check"
  | "clock"
  | "flame"
  | "bell"
  | "gift"
  | "trophy"
  | "gamepad"
  | "arrowRight"
  | "mapPin"
  | "camera"
  | "edit"
  | "google"
  | "apple"
  | "share"
  | "settings"
  | "logout"
  | "send";

type Def = { mode: "fill" | "stroke" | "raw"; node: ReactNode };

const ICONS: Record<IconName, Def> = {
  home: { mode: "fill", node: <path d="M3 11l9-8 9 8v9a1 1 0 01-1 1h-5v-6h-6v6H4a1 1 0 01-1-1z" /> },
  heart: { mode: "fill", node: <path d="M12 21s-8-5-8-11a4.5 4.5 0 018-2.8A4.5 4.5 0 0120 10c0 6-8 11-8 11z" /> },
  heartOutline: { mode: "stroke", node: <path d="M12 21s-8-5-8-11a4.5 4.5 0 018-2.8A4.5 4.5 0 0120 10c0 6-8 11-8 11z" /> },
  cart: {
    mode: "stroke",
    node: (
      <>
        <circle cx="9" cy="20" r="1.4" />
        <circle cx="18" cy="20" r="1.4" />
        <path d="M2 3h3l2.5 13h11l2-9H6" />
      </>
    ),
  },
  user: {
    mode: "stroke",
    node: (
      <>
        <circle cx="12" cy="8" r="4" />
        <path d="M4 21c0-4 4-6 8-6s8 2 8 6" />
      </>
    ),
  },
  star: { mode: "fill", node: <path d="M12 2l3 6 7 1-5 5 1 7-6-3-6 3 1-7-5-5 7-1z" /> },
  play: { mode: "fill", node: <path d="M8 5.2v13.6a1 1 0 001.5.86l11-6.8a1 1 0 000-1.72l-11-6.8A1 1 0 008 5.2z" /> },
  message: { mode: "stroke", node: <path d="M21 11.5a8.4 8.4 0 01-9 8.4L3 21l1.1-3.6A8.4 8.4 0 1121 11.5z" /> },
  utensils: {
    mode: "stroke",
    node: (
      <>
        <path d="M4 10h16" />
        <path d="M6 10v9" />
        <path d="M18 10v9" />
        <path d="M5 10l1.4-5h11.2L19 10" />
      </>
    ),
  },
  search: {
    mode: "stroke",
    node: (
      <>
        <circle cx="11" cy="11" r="7" />
        <path d="M21 21l-4.3-4.3" />
      </>
    ),
  },
  chevronLeft: { mode: "stroke", node: <path d="M15 18l-6-6 6-6" /> },
  chevronRight: { mode: "stroke", node: <path d="M9 6l6 6-6 6" /> },
  plus: { mode: "stroke", node: <><path d="M12 5v14" /><path d="M5 12h14" /></> },
  minus: { mode: "stroke", node: <path d="M5 12h14" /> },
  check: { mode: "stroke", node: <path d="M20 6L9 17l-5-5" /> },
  clock: { mode: "stroke", node: <><circle cx="12" cy="12" r="9" /><path d="M12 7v5l3 2" /></> },
  flame: { mode: "fill", node: <path d="M12 2s5 4 5 9a5 5 0 01-10 0c0-2 .8-3 1.2-3.6C8.6 8.7 9 10 10 10.4 10.2 7 12 5 12 2z" /> },
  bell: {
    mode: "stroke",
    node: (
      <>
        <path d="M18 8a6 6 0 10-12 0c0 7-3 9-3 9h18s-3-2-3-9" />
        <path d="M13.7 21a2 2 0 01-3.4 0" />
      </>
    ),
  },
  gift: {
    mode: "stroke",
    node: (
      <>
        <rect x="3" y="8" width="18" height="4" rx="1" />
        <path d="M5 12v9h14v-9" />
        <path d="M12 8v13" />
        <path d="M12 8S10 3 7.5 4 9 8 12 8zM12 8s2-5 4.5-4S15 8 12 8z" />
      </>
    ),
  },
  trophy: {
    mode: "stroke",
    node: (
      <>
        <path d="M7 4h10v5a5 5 0 01-10 0z" />
        <path d="M7 5H4v2a3 3 0 003 3M17 5h3v2a3 3 0 01-3 3" />
        <path d="M10 15h4v3h-4zM8 21h8" />
      </>
    ),
  },
  gamepad: {
    mode: "stroke",
    node: (
      <>
        <rect x="2" y="7" width="20" height="11" rx="5.5" />
        <path d="M7 11v3M5.5 12.5h3M15.5 12h.01M18 13.5h.01" />
      </>
    ),
  },
  arrowRight: { mode: "stroke", node: <><path d="M5 12h14" /><path d="M13 6l6 6-6 6" /></> },
  mapPin: { mode: "stroke", node: <><path d="M12 22s7-6 7-12a7 7 0 10-14 0c0 6 7 12 7 12z" /><circle cx="12" cy="10" r="2.6" /></> },
  camera: {
    mode: "stroke",
    node: (
      <>
        <path d="M3 8h3l1.5-2.5h9L18 8h3v11H3z" />
        <circle cx="12" cy="13" r="3.6" />
      </>
    ),
  },
  edit: { mode: "stroke", node: <><path d="M4 20h4L18.5 9.5a2 2 0 00-3-3L5 17z" /><path d="M13.5 6.5l3 3" /></> },
  share: {
    mode: "stroke",
    node: (
      <>
        <circle cx="18" cy="5" r="2.6" />
        <circle cx="6" cy="12" r="2.6" />
        <circle cx="18" cy="19" r="2.6" />
        <path d="M8.3 10.8l7.4-4.3M8.3 13.2l7.4 4.3" />
      </>
    ),
  },
  settings: {
    mode: "stroke",
    node: (
      <>
        <circle cx="12" cy="12" r="3" />
        <path d="M12 2v3M12 19v3M2 12h3M19 12h3M4.9 4.9l2.1 2.1M17 17l2.1 2.1M19.1 4.9L17 7M7 17l-2.1 2.1" />
      </>
    ),
  },
  logout: { mode: "stroke", node: <><path d="M15 12H4M11 8l-4 4 4 4" /><path d="M14 4h5v16h-5" /></> },
  send: { mode: "fill", node: <path d="M3 11l18-8-8 18-2-7-8-3z" /> },
  google: {
    mode: "raw",
    node: (
      <>
        <path fill="#4285F4" d="M21.6 12.2c0-.6-.05-1.2-.15-1.8H12v3.5h5.4a4.6 4.6 0 01-2 3v2.5h3.2c1.9-1.7 3-4.3 3-7.2z" />
        <path fill="#34A853" d="M12 22c2.7 0 5-.9 6.6-2.4l-3.2-2.5c-.9.6-2 1-3.4 1-2.6 0-4.8-1.7-5.6-4.1H3.1v2.6A10 10 0 0012 22z" />
        <path fill="#FBBC05" d="M6.4 13.9a6 6 0 010-3.8V7.5H3.1a10 10 0 000 9z" />
        <path fill="#EA4335" d="M12 5.9c1.5 0 2.8.5 3.8 1.5l2.8-2.8A10 10 0 003.1 7.5l3.3 2.6C7.2 7.6 9.4 5.9 12 5.9z" />
      </>
    ),
  },
  apple: {
    mode: "fill",
    node: <path d="M16 2c.1 1-.3 2-.9 2.7-.7.8-1.7 1.4-2.7 1.3-.1-1 .4-2 1-2.7C14.1 2.6 15.1 2.1 16 2zM19 17c-.5 1.2-.8 1.7-1.5 2.7-1 1.5-2.4 3.3-4.1 3.3-1.5 0-1.9-1-3.9-1s-2.5 1-3.9 1c-1.7 0-3-1.6-4-3.1-2.8-4.1-3.1-9 -1.4-11.6C7.4 6.6 9 5.7 10.5 5.7c1.6 0 2.6 1 3.9 1 1.3 0 2-1 3.9-1 1.4 0 2.9.8 3.9 2.1-3.4 1.9-2.9 6.8.9 8.2z" />,
  },
};

export default function Icon({
  name,
  size = 24,
  color = "currentColor",
  strokeWidth = 1.8,
  fill,
  style,
}: {
  name: IconName;
  size?: number;
  color?: string;
  strokeWidth?: number;
  fill?: string;
  style?: CSSProperties;
}) {
  const def = ICONS[name];
  const common = { width: size, height: size, viewBox: "0 0 24 24", style };
  if (def.mode === "raw") return <svg {...common}>{def.node}</svg>;
  const isFill = def.mode === "fill";
  // fill/stroke via style (pas en attributs SVG) : les couleurs du thème sont
  // des variables CSS — var() ne se résout pas dans un attribut de présentation.
  const paint: CSSProperties = isFill
    ? { fill: fill ?? color, stroke: "none" }
    : { fill: "none", stroke: color };
  return (
    <svg
      {...common}
      style={{ ...paint, ...style }}
      strokeWidth={isFill ? undefined : strokeWidth}
      strokeLinecap="round"
      strokeLinejoin="round"
    >
      {def.node}
    </svg>
  );
}
