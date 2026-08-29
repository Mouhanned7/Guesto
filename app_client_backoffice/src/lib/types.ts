export interface Category {
  id: string;
  slug: string;
  name: string;
  emoji: string;
  image: string;
  count: number;
}

export interface Review {
  id: string;
  author: string;
  avatar: string;
  rating: number;
  text: string;
  date: string;
}

export interface Product {
  id: string;
  slug: string;
  name: string;
  categorySlug: string;
  price: number;
  /**
   * Prix d'OFFRE (`products.promo_price`), quand le back-office en a fixé un.
   *
   * C'est LUI que le convive paie : le prix normal ne reste affiché que barré,
   * à côté. Absent = pas d'offre en cours. Il est toujours relu en base au
   * moment de l'ajout au panier — jamais pris du navigateur.
   */
  promoPrice?: number;
  rating: number;
  reviewCount: number;
  image: string;
  gallery?: string[];
  video?: string;
  description: string;
  ingredients: string[];
  allergens: string[];
  popular?: boolean;
  kcal?: number;
  timeMin?: number;
  badge?: string;
  tagline?: string;
  /** Types au choix (parfums…) — le client doit en choisir un avant d'ajouter.
   *  Absent ou vide = produit sans déclinaison. */
  variants?: string[];
  /** Suppléments optionnels et cumulables — price 0 = offert. */
  supplements?: { name: string; price: number }[];
}

export interface Diner {
  id: string;
  name: string;
  guest?: boolean;
  avatar?: string;
}

export interface CartLine {
  id: string;
  product: Product;
  qty: number;
  dinerId: string;
}

export interface Reward {
  id: string;
  name: string;
  cost: number;
  image: string;
}

export interface PointsEntry {
  id: string;
  label: string;
  date: string;
  points: number;
}

export interface ChatMessage {
  id: string;
  from: "me" | "them";
  text: string;
  time: string;
}
