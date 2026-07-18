/**
 * Design tokens for the Guesto "Canari" client app.
 * Values lifted from the Hambriento design system (Poppins, brand orange #F4682E).
 */

export const colors = {
  brand: "#F4682E",
  brandDark: "#D4531C",
  brand2: "#F8964F",
  ink: "#1A1520",
  ink2: "#17131C",
  inkSoft: "#5C5560",
  inkMute: "#9A9299",
  line: "#ECE8E4",
  peachA: "#FBDDD0",
  peachB: "#FCEAE2",
  cream: "#FAF9F5",
  white: "#FFFFFF",
  success: "#1F9D5B",
  successSoft: "#5FCF8A",
  info: "#4285F4",
  amber: "#C7841E",
  violet: "#8A4FBE",
  danger: "#D64545",
  star: "#FBC02D",
  night: "#15100C",
} as const;

export const radii = {
  phone: 44,
  xl: 28,
  lg: 24,
  md: 18,
  sm: 14,
  chip: 12,
  pill: 999,
} as const;

export const gradients = {
  peach: "linear-gradient(180deg,#FBDDD0 0%,#FCEAE2 55%,#FFFFFF 100%)",
  peachSoft: "linear-gradient(180deg,#FCEAE2 0%,#FFFFFF 100%)",
  brand: "linear-gradient(135deg,#F8964F 0%,#F4682E 100%)",
  night: "linear-gradient(180deg,rgba(20,12,8,.35) 0%,rgba(15,9,6,.9) 100%)",
} as const;

export const shadow = {
  card: "0 12px 30px rgba(23,19,28,.09)",
  soft: "0 6px 18px rgba(23,19,28,.06)",
  brand: "0 14px 26px rgba(244,104,46,.35)",
  float: "0 22px 45px rgba(23,19,28,.16)",
} as const;

export type ThemeColor = keyof typeof colors;
