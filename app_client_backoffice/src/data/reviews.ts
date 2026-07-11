import type { Review } from "@/lib/types";
import { IMG } from "./images";

/** Dish reviews shown on the product details screen. */
export const dishReviews: Review[] = [
  {
    id: "1",
    author: "Leïla M.",
    avatar: IMG.avatarAlt,
    rating: 5,
    text: "« Le meilleur biryani de la ville, riz parfaitement parfumé et bien épicé. »",
    date: "il y a 2 jours",
  },
  {
    id: "2",
    author: "Yanis B.",
    avatar: IMG.avatarMan,
    rating: 4,
    text: "« Portion généreuse et savoureuse. Je recommande avec le raita extra. »",
    date: "il y a 5 jours",
  },
];
