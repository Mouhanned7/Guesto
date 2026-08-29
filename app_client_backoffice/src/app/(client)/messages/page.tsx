import Link from "next/link";
import StatusBar from "@/components/device/StatusBar";
import BackButton from "@/components/navigation/BackButton";
import ChatThread from "@/components/chat/ChatThread";
import { colors } from "@/lib/theme";
import { getRestaurant } from "@/data/restaurant";
import { getThreadMessages } from "@/data/messages";
import { requireOrdering } from "@/lib/features";

export default async function MessagesPage({
  searchParams,
}: {
  searchParams: Promise<{ [key: string]: string | string[] | undefined }>;
}) {
  // Carte seule (fast-food) : cet écran n'a pas de sens sans commande.
  await requireOrdering();

  // `?dest=direction` ouvre le fil avec la DIRECTION (profil du restaurant) ;
  // sans lui, c'est le fil de salle, avec le serveur de la table.
  const params = await searchParams;
  const toOwner = params.dest === "direction";

  const [restaurant, thread] = await Promise.all([
    getRestaurant(),
    getThreadMessages(toOwner ? "owner" : "server"),
  ]);

  // En-tête : le serveur assigné à la table si connu, sinon le restaurant.
  const title = toOwner ? restaurant.name : (thread.server?.name ?? restaurant.name);
  const subtitle = toOwner
    ? "Direction · vous répond dès que possible"
    : thread.server
      ? "Votre serveur · en ligne"
      : "En ligne";
  const avatar = toOwner ? restaurant.logo : (thread.server?.avatar ?? restaurant.logo);
  const avatarIsLogo = toOwner || !thread.server?.avatar;

  return (
    <div style={{ position: "absolute", inset: 0, background: "transparent" }}>
      {/* white header band */}
      <div style={{ position: "absolute", top: 0, left: 0, right: 0, height: 118, background: "#fff", boxShadow: "0 4px 18px rgba(0,0,0,.05)" }} />

      <div style={{ position: "relative" }}>
        <StatusBar />
        <div style={{ display: "flex", alignItems: "center", gap: 12, padding: "10px 24px 0" }}>
          <BackButton size={40} />
          {/* Taper sur le serveur ouvre son PROFIL (note + contenu des avis). */}
          <Link
            href={toOwner ? "/restaurant" : thread.server ? "/serveur" : "/menu"}
            aria-label={thread.server && !toOwner ? `Voir le profil de ${title}` : undefined}
            style={{ display: "flex", alignItems: "center", gap: 12, flex: 1, minWidth: 0, textDecoration: "none" }}
          >
            <div style={{ width: 44, height: 44, borderRadius: "50%", overflow: "hidden", background: "#1f1f1f", display: "flex", alignItems: "center", justifyContent: "center", flex: "none" }}>
              {/* eslint-disable-next-line @next/next/no-img-element */}
              <img src={avatar} alt={title} style={avatarIsLogo ? { width: 30, height: "auto" } : { width: "100%", height: "100%", objectFit: "cover" }} />
            </div>
            <div style={{ flex: 1, minWidth: 0 }}>
              <div style={{ font: "700 16px var(--font)", color: colors.ink }}>{title}</div>
              <div style={{ display: "flex", alignItems: "center", gap: 5, marginTop: 1 }}>
                <span style={{ width: 7, height: 7, borderRadius: "50%", background: "#1F8A5B" }} />
                <span style={{ font: "400 12px var(--font)", color: "#1F8A5B" }}>{subtitle}</span>
                {thread.server && !toOwner && (
                  <span style={{ font: "600 12px var(--font)", color: colors.brand, marginLeft: 4 }}>· Voir le profil ›</span>
                )}
              </div>
            </div>
          </Link>
          <a
            href={restaurant.phone ? `tel:${restaurant.phone.replace(/[^\d+]/g, "")}` : undefined}
            aria-label={`Appeler ${title}`}
            aria-disabled={restaurant.phone ? undefined : true}
            style={{ width: 40, height: 40, borderRadius: "50%", background: colors.peachB, display: "flex", alignItems: "center", justifyContent: "center", flex: "none", opacity: restaurant.phone ? 1 : 0.5, pointerEvents: restaurant.phone ? "auto" : "none" }}
          >
            <svg width="19" height="19" viewBox="0 0 24 24" fill="none" style={{ stroke: colors.brand }} strokeWidth="1.8">
              <path d="M22 16.9v3a2 2 0 01-2.2 2 19.8 19.8 0 01-8.6-3 19.5 19.5 0 01-6-6 19.8 19.8 0 01-3-8.6A2 2 0 014.1 2h3a2 2 0 012 1.7c.1.9.3 1.8.7 2.7a2 2 0 01-.5 2.1L8.1 9.9a16 16 0 006 6l1.4-1.2a2 2 0 012.1-.5c.9.4 1.8.6 2.7.7a2 2 0 011.7 2z" />
            </svg>
          </a>
        </div>
      </div>

      <ChatThread
        initialMessages={thread.messages}
        initialThreadId={thread.threadId}
        audience={toOwner ? "owner" : "server"}
      />
    </div>
  );
}
