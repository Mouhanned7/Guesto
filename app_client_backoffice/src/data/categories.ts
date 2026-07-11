import type { Category } from "@/lib/types";
import { IMG } from "./images";

/** The 27 categories shown on Home ("Mes catégories"). */
export const categories: Category[] = [
  { slug: "biryani", name: "Biryani", emoji: "🍚", image: IMG.biryani, count: 12 },
  { slug: "noodles", name: "Noodles", emoji: "🍜", image: IMG.noodles, count: 9 },
  { slug: "desserts", name: "Desserts", emoji: "🍰", image: IMG.chocoLava, count: 14 },
  { slug: "pizza", name: "Pizza", emoji: "🍕", image: IMG.pizza, count: 8 },
  { slug: "burgers", name: "Burgers", emoji: "🍔", image: IMG.burger, count: 11 },
  { slug: "sushi", name: "Sushi", emoji: "🍣", image: IMG.sushi, count: 16 },
  { slug: "tacos", name: "Tacos", emoji: "🌮", image: IMG.tacos, count: 7 },
  { slug: "salads", name: "Salads", emoji: "🥗", image: IMG.food2, count: 10 },
  { slug: "soups", name: "Soups", emoji: "🍲", image: IMG.shrimpNoodles, count: 6 },
  { slug: "grills", name: "Grills", emoji: "🍢", image: IMG.grill, count: 13 },
  { slug: "seafood", name: "Seafood", emoji: "🦐", image: IMG.shrimpNoodles, count: 9 },
  { slug: "pasta", name: "Pasta", emoji: "🍝", image: IMG.food1, count: 8 },
  { slug: "curry", name: "Curry", emoji: "🍛", image: IMG.curry, count: 12 },
  { slug: "wraps", name: "Wraps", emoji: "🌯", image: IMG.tacos, count: 5 },
  { slug: "sandwiches", name: "Sandwiches", emoji: "🥪", image: IMG.burger, count: 7 },
  { slug: "bbq", name: "BBQ", emoji: "🍖", image: IMG.grill, count: 9 },
  { slug: "vegan", name: "Vegan", emoji: "🥬", image: IMG.food2, count: 11 },
  { slug: "breakfast", name: "Breakfast", emoji: "🍳", image: IMG.food3, count: 10 },
  { slug: "drinks", name: "Drinks", emoji: "🥤", image: IMG.food2, count: 15 },
  { slug: "smoothies", name: "Smoothies", emoji: "🥤", image: IMG.chocoLava, count: 8 },
  { slug: "coffee", name: "Coffee", emoji: "☕", image: IMG.coffee, count: 12 },
  { slug: "bakery", name: "Bakery", emoji: "🥐", image: IMG.pizza, count: 9 },
  { slug: "ice-cream", name: "Ice Cream", emoji: "🍨", image: IMG.chocoLava, count: 7 },
  { slug: "snacks", name: "Snacks", emoji: "🍟", image: IMG.food1, count: 13 },
  { slug: "rice-bowls", name: "Rice Bowls", emoji: "🍚", image: IMG.biryani, count: 8 },
  { slug: "kebabs", name: "Kebabs", emoji: "🥙", image: IMG.grill, count: 10 },
  { slug: "dumplings", name: "Dumplings", emoji: "🥟", image: IMG.noodles, count: 6 },
];

export const getCategory = (slug: string): Category | undefined =>
  categories.find((c) => c.slug === slug);
