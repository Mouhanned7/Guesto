"use client";

import { useEffect, useRef } from "react";
import { useRouter, useSearchParams } from "next/navigation";
import { useToast } from "@/components/ui/Toast";

/**
 * Affiche une notification à l'arrivée sur le menu après un avis :
 * - compte réel → « +40 points crédités » ;
 * - invité → invitation à se connecter pour récupérer les points.
 * Puis nettoie l'URL (retrait des paramètres).
 */
export default function MenuArrivalToast() {
  const params = useSearchParams();
  const router = useRouter();
  const toast = useToast();
  const shown = useRef(false);

  useEffect(() => {
    if (shown.current || params.get("avis") !== "1") return;
    shown.current = true;
    // Programme de points en préparation : merci simple, sans promesse chiffrée.
    toast("Merci pour votre avis ! 🎉 (points de fidélité : coming soon)");
    router.replace("/menu");
  }, [params, router, toast]);

  return null;
}
