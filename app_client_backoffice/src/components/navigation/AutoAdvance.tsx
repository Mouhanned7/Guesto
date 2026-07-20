"use client";

import { useEffect, useRef, useState } from "react";
import { useRouter } from "next/navigation";

/**
 * Écran d'accueil auto-avançant : navigue vers `href` après `delayMs`,
 * ou immédiatement au premier tap/clic n'importe où sur l'écran.
 *
 * Sortie « premium » : lueur douce au point de contact, léger zoom du
 * décor et fondu clair — jouée aussi bien au tap qu'à la fin du minuteur.
 * Filet de sécurité : si la navigation SPA n'aboutit pas (JS partiel,
 * vieux cache mobile…), une navigation classique force le passage.
 *
 * Les liens présents à l'intérieur (ex. « Create an account ») gardent
 * leur propre destination.
 */
export default function AutoAdvance({
  href,
  delayMs = 5000,
  children,
}: {
  href: string;
  delayMs?: number;
  children: React.ReactNode;
}) {
  const router = useRouter();
  const navigated = useRef(false);
  const backstop = useRef<ReturnType<typeof setTimeout> | null>(null);
  const [exit, setExit] = useState<{ x: string; y: string } | null>(null);

  const go = () => {
    if (navigated.current) return;
    navigated.current = true;
    router.push(href);
    // Si la page est toujours là après 1,6 s, navigation dure garantie.
    backstop.current = setTimeout(() => window.location.assign(href), 1600);
  };

  const startExit = (x = "50%", y = "56%") => {
    if (navigated.current) return;
    setExit((prev) => prev ?? { x, y });
    setTimeout(go, 430); // le temps de jouer l'animation de sortie
  };

  useEffect(() => {
    router.prefetch(href);
    const timer = setTimeout(() => startExit(), delayMs);
    return () => {
      clearTimeout(timer);
      if (backstop.current) clearTimeout(backstop.current);
    };
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [router, href, delayMs]);

  // pointerdown : réagit dès le contact du doigt, sans délai de "click".
  const handlePointerDown = (e: React.PointerEvent<HTMLDivElement>) => {
    if ((e.target as HTMLElement).closest("a")) return;
    const rect = e.currentTarget.getBoundingClientRect();
    startExit(`${e.clientX - rect.left}px`, `${e.clientY - rect.top}px`);
  };

  return (
    <div
      onPointerDown={handlePointerDown}
      style={{ position: "absolute", inset: 0, cursor: "pointer" }}
    >
      {/* le décor : zoom + fondu subtils au moment de la sortie */}
      <div
        style={{
          position: "absolute",
          inset: 0,
          willChange: "transform, opacity",
          ...(exit
            ? { animation: "welcomeExit 0.5s cubic-bezier(0.4, 0, 0.2, 1) 0.05s forwards" }
            : null),
        }}
      >
        {children}
      </div>

      {exit && (
        <>
          {/* lueur douce qui s'épanouit depuis le point touché */}
          <span
            style={{
              position: "absolute",
              left: exit.x,
              top: exit.y,
              width: 140,
              height: 140,
              marginLeft: -70,
              marginTop: -70,
              borderRadius: "50%",
              pointerEvents: "none",
              zIndex: 60,
              background:
                "radial-gradient(circle, rgba(255,255,255,0.55) 0%, color-mix(in srgb, var(--brand, #F4682E) 32%, transparent) 42%, transparent 72%)",
              filter: "blur(3px)",
              animation: "welcomeGlow 0.55s ease-out forwards",
            }}
          />
          {/* voile clair : transition douce vers l'écran suivant */}
          <span
            style={{
              position: "absolute",
              inset: 0,
              background: "#fff",
              opacity: 0,
              pointerEvents: "none",
              zIndex: 55,
              animation: "welcomeVeil 0.38s ease-in 0.18s forwards",
            }}
          />
        </>
      )}
    </div>
  );
}
