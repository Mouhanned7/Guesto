import RatingView from "@/components/cart/RatingView";
import { getProduct } from "@/data/products";

export default function RatingPage() {
  const biryani = getProduct("hyderabadi-biryani")!;
  const shrimp = getProduct("shrimp-noodles")!;
  const dishes = [
    { name: biryani.name, image: biryani.image },
    { name: shrimp.name, image: shrimp.image },
  ];
  return <RatingView dishes={dishes} />;
}
