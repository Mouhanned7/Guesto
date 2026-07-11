import { notFound } from "next/navigation";
import ProductDetails from "@/components/menu/ProductDetails";
import { getProduct } from "@/data/products";
import { dishReviews } from "@/data/reviews";
import { IMG } from "@/data/images";

export default async function ProductPage({
  params,
}: {
  params: Promise<{ slug: string }>;
}) {
  const { slug } = await params;
  const product = getProduct(slug);
  if (!product) notFound();

  const similar = [
    { name: "Veg Biryani", kitchen: "Eat Well", price: 5.5, image: IMG.vegBiryani },
    { name: "Veg Dum Bir", kitchen: "Nair Nosh", price: 5.7, image: IMG.food3 },
  ];

  return <ProductDetails product={product} reviews={dishReviews} similar={similar} />;
}
