import Link from "next/link";

/**
 * Page 404 de toute l'application (client, back-office, superadmin).
 *
 * Remplace l'écran par défaut de Next : un client qui scanne un QR périmé ou
 * suit un lien mort doit retomber sur quelque chose de rassurant et pouvoir
 * repartir vers le menu en un tap.
 */
export default function NotFound() {
  return (
    <ErrorLayout
      code="404"
      title="Page introuvable"
      message="Cette page n'existe pas ou a été déplacée. Si vous avez scanné un QR code, il est peut-être périmé — demandez-en un nouveau à votre serveur."
    />
  );
}

/** Coque partagée par la 404 et les écrans d'erreur (voir error.tsx). */
export function ErrorLayout({
  code,
  title,
  message,
  action,
}: {
  code: string;
  title: string;
  message: string;
  action?: React.ReactNode;
}) {
  return (
    <div
      style={{
        position: "fixed",
        inset: 0,
        display: "flex",
        alignItems: "center",
        justifyContent: "center",
        padding: 24,
        background: "linear-gradient(180deg, #FCEAE2 0%, #F6F5F4 42%)",
        fontFamily: "var(--font, system-ui, sans-serif)",
      }}
    >
      <div style={{ width: "100%", maxWidth: 380, textAlign: "center" }}>
        <div
          style={{
            width: 78,
            height: 78,
            margin: "0 auto 20px",
            borderRadius: 24,
            background: "#fff",
            boxShadow: "0 12px 30px rgba(23,19,28,.10)",
            display: "flex",
            alignItems: "center",
            justifyContent: "center",
            font: "800 26px var(--font, system-ui)",
            color: "var(--brand, #F4682E)",
          }}
        >
          {code}
        </div>

        <h1 style={{ margin: 0, font: "800 23px var(--font, system-ui)", color: "#1A1520" }}>
          {title}
        </h1>
        <p
          style={{
            margin: "10px 0 0",
            font: "400 14px/1.6 var(--font, system-ui)",
            color: "#8A8288",
          }}
        >
          {message}
        </p>

        <div style={{ marginTop: 26, display: "flex", flexDirection: "column", gap: 10 }}>
          {action}
          <Link
            href="/menu"
            style={{
              height: 52,
              borderRadius: 26,
              background: "var(--brand, #F4682E)",
              color: "#fff",
              font: "700 15px var(--font, system-ui)",
              display: "flex",
              alignItems: "center",
              justifyContent: "center",
              boxShadow: "0 10px 24px rgba(244,104,46,.32)",
            }}
          >
            Retour au menu
          </Link>
        </div>
      </div>
    </div>
  );
}
