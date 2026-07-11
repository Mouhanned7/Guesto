import type { CartLine, Diner } from "@/lib/types";
import { getProduct } from "./products";
import { IMG } from "./images";

/** Diners sharing Table 14 — one signed-in, one guest with no account. */
export const diners: Diner[] = [
  { id: "omar", name: "Omar", avatar: IMG.avatarMan },
  { id: "guest", name: "Invité · sans compte", guest: true },
];

const line = (slug: string, qty: number, dinerId: string): CartLine => ({
  id: `${slug}-${dinerId}`,
  product: getProduct(slug)!,
  qty,
  dinerId,
});

/** Demo shared order for Table 14 (matches the design's per-person split). */
export const cartLines: CartLine[] = [
  line("hyderabadi-biryani", 1, "omar"),
  line("mango-lassi", 1, "omar"),
  line("shrimp-noodles", 1, "guest"),
  line("choco-lava-cake", 2, "guest"),
];

export const cartSubtotal = cartLines.reduce(
  (sum, l) => sum + l.product.price * l.qty,
  0,
);

export const linesByDiner = (dinerId: string): CartLine[] =>
  cartLines.filter((l) => l.dinerId === dinerId);
