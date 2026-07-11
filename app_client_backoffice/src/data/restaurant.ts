import { ASSET } from "./images";

export const restaurant = {
  name: "LE CANARI",
  cuisine: "Indien",
  city: "Paris 11e",
  logo: ASSET.logo,
  table: 14,
  mode: "Dine-in",
  rating: 4.8,
  reviewCount: 1280,
} as const;

/** Signed-in demo customer (matches the design's profile). */
export const currentUser = {
  name: "Sophia Carter",
  firstName: "Sophia",
  email: "sophia.carter@email.com",
  avatar: "/images/1494790108377-be9c29b29330.jpg",
  points: 1250,
  table: 14,
} as const;
