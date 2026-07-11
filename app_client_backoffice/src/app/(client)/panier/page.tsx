import CartView, { type CartItem } from "@/components/cart/CartView";
import { getProduct } from "@/data/products";

const item = (slug: string, options: string, qty: number): CartItem => {
  const p = getProduct(slug)!;
  return { slug: p.slug, name: p.name, image: p.image, price: p.price, options, qty };
};

const cartItems: CartItem[] = [
  item("hyderabadi-biryani", "Small · Extra spicy", 2),
  item("shrimp-noodles", "Full · No garlic", 1),
];

export default function CartPage() {
  return <CartView items={cartItems} />;
}
