/**
 * Design tokens for the Guesto "Canari" client app.
 * Values lifted from the Hambriento design system (Poppins, brand orange #F4682E).
 *
 * Les accents « brand » sont des variables CSS injectées par le layout client
 * depuis le thème publié du restaurant (voir (client)/layout.tsx) : toute
 * l'app client se rethème sans toucher aux composants. Hors de ce périmètre
 * (back-office owner/superadmin), la valeur de repli Canari s'applique.
 *
 * ⚠ Ces valeurs sont des expressions CSS (var/color-mix) : ne jamais les
 * passer en attribut SVG (stroke/fill) ni les concaténer avec un alpha hexa —
 * utiliser style={{ stroke: colors.brand }} et color-mix à la place.
 */

export const colors = {
  brand: "var(--brand, #F4682E)",
  brandDark: "color-mix(in srgb, var(--brand, #F4682E) 78%, #2A0E02)",
  brand2: "var(--brand-2, #F8964F)",
  ink: "#1A1520",
  ink2: "#17131C",
  inkSoft: "#5C5560",
  inkMute: "#9A9299",
  line: "#ECE8E4",
  peachA: "color-mix(in srgb, var(--brand, #F4682E) 24%, #FFFFFF)",
  peachB: "color-mix(in srgb, var(--brand, #F4682E) 12%, #FFFFFF)",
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
  peach:
    "linear-gradient(180deg, color-mix(in srgb, var(--brand, #F4682E) 22%, #FFFFFF) 0%, color-mix(in srgb, var(--brand, #F4682E) 11%, #FFFFFF) 55%, #FFFFFF 100%)",
  peachSoft:
    "linear-gradient(180deg, color-mix(in srgb, var(--brand, #F4682E) 11%, #FFFFFF) 0%, #FFFFFF 100%)",
  brand: "linear-gradient(135deg, var(--brand-2, #F8964F) 0%, var(--brand, #F4682E) 100%)",
  night: "linear-gradient(180deg,rgba(20,12,8,.35) 0%,rgba(15,9,6,.9) 100%)",
} as const;

export const shadow = {
  card: "0 12px 30px rgba(23,19,28,.09)",
  soft: "0 6px 18px rgba(23,19,28,.06)",
  brand: "0 14px 26px color-mix(in srgb, var(--brand, #F4682E) 35%, transparent)",
  float: "0 22px 45px rgba(23,19,28,.16)",
} as const;

/**
 * Correspondance nom de police (restaurants.theme.font) → pile CSS.
 * Partagée par l'éditeur de thème, son aperçu et le layout de l'app client.
 */
export const FONT_CSS: Record<string, string> = {
  Poppins: 'var(--font-poppins), system-ui, -apple-system, "Segoe UI", sans-serif',
  Playfair: "Georgia, 'Times New Roman', serif",
  Mono: "'Courier New', monospace",
};

export type ThemeColor = keyof typeof colors;
