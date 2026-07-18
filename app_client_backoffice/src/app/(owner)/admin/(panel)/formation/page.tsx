import Link from "next/link";
import { colors } from "@/lib/theme";

const card: React.CSSProperties = { background: "#fff", borderRadius: 18, padding: 24, boxShadow: "0 8px 24px rgba(23,19,28,.05)" };

/** Étapes du cycle de vie — la règle d'or Guesto : rien ne part en cuisine
 *  sans la confirmation manuelle du serveur en salle. */
const LIFECYCLE = ["Sélection", "En attente", "Confirmée", "En préparation", "Servie", "Payée"];

const MODULES: {
  emoji: string;
  title: string;
  minutes: number;
  href: string;
  cta: string;
  steps: string[];
}[] = [
  {
    emoji: "🚀",
    title: "Démarrage rapide",
    minutes: 5,
    href: "/admin/tables",
    cta: "Créer mes tables",
    steps: [
      "Créez vos tables en série (T1 → T12) depuis Tables & commandes — chaque table reçoit son QR code unique.",
      "Imprimez les QR codes (bouton QR sur chaque table) et posez-les sur les tables.",
      "Ajoutez vos catégories puis vos produits dans Menu — une photo est obligatoire pour chaque produit.",
      "Le client scanne, choisit, et vous recevez la commande en temps réel.",
    ],
  },
  {
    emoji: "📖",
    title: "Gérer le menu et les offres",
    minutes: 8,
    href: "/admin/menu",
    cta: "Ouvrir le menu",
    steps: [
      "Créez une catégorie avec photo (URL ou import) — elle s'affiche sur les tuiles de l'app client.",
      "Ajoutez un produit : nom, prix, photo obligatoire, vidéo recommandée, ingrédients séparés par des virgules.",
      "Pour une offre : renseignez un prix promo — le badge « -X% » est généré et le plat rejoint « À la une » côté client.",
      "L'interrupteur d'un produit le rend inactif sans le supprimer : retrouvez-le dans la section Inactifs pour le réactiver.",
      "Exportez votre carte en CSV (Excel) ou en PDF présentable depuis l'entête du menu.",
    ],
  },
  {
    emoji: "🍽️",
    title: "Le cycle de vie d'une commande",
    minutes: 6,
    href: "/admin/tables",
    cta: "Voir les tables",
    steps: [
      "Le client envoie sa sélection depuis son téléphone → statut « En attente de confirmation ».",
      "Le serveur se déplace à la table, vérifie avec le client, puis confirme — aucune commande n'atteint la cuisine sans cette validation.",
      "Vous lancez « En préparation » depuis le détail de la commande ; la cuisine la voit instantanément.",
      "« Servie » quand le plat arrive à table, puis « Payée » (en ligne ou encaissement espèces en fin de repas).",
      "Cliquez une table pour consulter tout son historique de commandes.",
    ],
  },
  {
    emoji: "👥",
    title: "Inviter votre équipe de serveurs",
    minutes: 4,
    href: "/admin/serveurs",
    cta: "Gérer l'équipe",
    steps: [
      "Chaque serveur s'inscrit sur l'App Serveur avec sa carte d'identité et reçoit un code unique (ex. SRV-1003).",
      "Demandez-lui son code et saisissez-le dans Serveurs → Inviter.",
      "Une fois l'invitation acceptée, assignez-lui ses tables — il ne recevra que les commandes de celles-ci.",
      "Son profil public (avis, notes, expérience) vous aide à suivre la qualité de service.",
    ],
  },
  {
    emoji: "🎨",
    title: "Personnaliser votre app client",
    minutes: 3,
    href: "/admin/theme",
    cta: "Ouvrir le thème",
    steps: [
      "Modifiez le nom du restaurant, les couleurs et la police dans Thème.",
      "Téléversez votre logo — il apparaît sur l'app client et le menu PDF.",
      "L'aperçu affiche la véritable app client : publiez puis rechargez pour voir le résultat exact.",
    ],
  },
  {
    emoji: "⭐",
    title: "Fidélité et points",
    minutes: 4,
    href: "/admin",
    cta: "Voir le dashboard",
    steps: [
      "Avant le paiement, le client est invité à se connecter avec Google en un clic — aucune saisie manuelle.",
      "8 % de commission par vente : la moitié alimente la cagnotte de points du client (1 point = 0,01 TND).",
      "Les points cumulés ramènent le client : suivez les points distribués du jour sur le dashboard.",
      "L'installation de la PWA n'est jamais requise pour commander ou cumuler des points.",
    ],
  },
];

const FAQ: { q: string; a: string }[] = [
  {
    q: "Une commande peut-elle partir en cuisine sans le serveur ?",
    a: "Non, jamais. La validation manuelle du serveur en salle (statut « Confirmée ») est obligatoire avant que la cuisine ne voie la commande — c'est une règle de la plateforme, non désactivable.",
  },
  {
    q: "Que se passe-t-il si je désactive un produit ?",
    a: "Il disparaît de l'app client mais reste conservé avec sa photo, ses ingrédients et son historique dans la section Inactifs du menu. Réactivez-le à tout moment avec le même interrupteur.",
  },
  {
    q: "Un client peut-il commander sans créer de compte ?",
    a: "Oui — le scan du QR suffit pour consulter le menu et commander. Le compte Google (un clic) n'est proposé qu'au moment du paiement, pour créditer ses points de fidélité.",
  },
  {
    q: "Comment réimprimer le QR d'une table ?",
    a: "Tables & commandes → bouton QR de la table → téléchargez ou imprimez. « Régénérer » crée un nouveau jeton et invalide immédiatement l'ancien QR imprimé (utile si un QR a été volé ou copié).",
  },
  {
    q: "Le paiement en ligne est-il obligatoire ?",
    a: "Non. Le client peut payer en ligne (Flouci, Konnect, Click to Pay) ou en fin de repas — vous encaissez alors en espèces depuis le détail de la commande, qui passe au statut « Payée ».",
  },
];

/** Formation : guides pas-à-pas pour prendre en main le back-office. */
export default function FormationPage() {
  return (
    <div>
      <div style={{ font: "700 24px var(--font)", color: "#1A1520" }}>Formation</div>
      <div style={{ font: "500 13px var(--font)", color: "#9A9299", marginTop: 3 }}>
        Prenez Guesto en main en {MODULES.reduce((s, m) => s + m.minutes, 0)} minutes — guides pas-à-pas et questions fréquentes.
      </div>

      {/* cycle de vie — la règle d'or */}
      <div style={{ ...card, marginTop: 22, background: "#17131C" }}>
        <div style={{ font: "700 15px var(--font)", color: "#fff" }}>Le parcours d&apos;une commande</div>
        <div style={{ display: "flex", alignItems: "center", flexWrap: "wrap", gap: 8, marginTop: 14 }}>
          {LIFECYCLE.map((step, i) => (
            <div key={step} style={{ display: "flex", alignItems: "center", gap: 8 }}>
              <span style={{ padding: "7px 14px", borderRadius: 11, background: i === 2 ? colors.brand : "rgba(255,255,255,.1)", color: "#fff", font: "600 12px var(--font)" }}>
                {step}
              </span>
              {i < LIFECYCLE.length - 1 && (
                <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="#6b6570" strokeWidth="2.4"><path d="M9 6l6 6-6 6" /></svg>
              )}
            </div>
          ))}
        </div>
        <div style={{ font: "400 12px/1.6 var(--font)", color: "#B9B2BE", marginTop: 12 }}>
          L&apos;étape « Confirmée » est la validation manuelle du serveur en salle — aucune commande n&apos;atteint la cuisine sans elle.
        </div>
      </div>

      {/* modules */}
      <div style={{ display: "grid", gridTemplateColumns: "1fr 1fr", gap: 18, marginTop: 18 }}>
        {MODULES.map((m) => (
          <div key={m.title} style={card}>
            <div style={{ display: "flex", alignItems: "center", justifyContent: "space-between" }}>
              <div style={{ display: "flex", alignItems: "center", gap: 11 }}>
                <div style={{ width: 42, height: 42, borderRadius: 13, background: "#FCEAE2", display: "flex", alignItems: "center", justifyContent: "center", fontSize: 20 }}>
                  {m.emoji}
                </div>
                <div>
                  <div style={{ font: "700 15px var(--font)", color: "#1A1520" }}>{m.title}</div>
                  <div style={{ font: "500 11px var(--font)", color: "#9A9299", marginTop: 2 }}>≈ {m.minutes} min</div>
                </div>
              </div>
            </div>
            <ol style={{ margin: "14px 0 0", padding: 0, listStyle: "none", display: "flex", flexDirection: "column", gap: 10 }}>
              {m.steps.map((s, i) => (
                <li key={i} style={{ display: "flex", gap: 11 }}>
                  <span style={{ flex: "none", width: 22, height: 22, borderRadius: 8, background: "#F5F3F1", color: colors.brand, font: "700 11px var(--font)", display: "flex", alignItems: "center", justifyContent: "center" }}>
                    {i + 1}
                  </span>
                  <span style={{ font: "400 12.5px/1.6 var(--font)", color: "#5C5560" }}>{s}</span>
                </li>
              ))}
            </ol>
            <Link href={m.href} style={{ display: "inline-flex", alignItems: "center", gap: 7, marginTop: 16, padding: "0 15px", height: 38, borderRadius: 11, background: "#FCEAE2", color: colors.brand, font: "600 12px var(--font)" }}>
              {m.cta}
              <svg width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2.4"><path d="M9 6l6 6-6 6" /></svg>
            </Link>
          </div>
        ))}
      </div>

      {/* FAQ */}
      <div style={{ ...card, marginTop: 18, marginBottom: 8 }}>
        <div style={{ font: "700 15px var(--font)", color: "#1A1520", marginBottom: 6 }}>Questions fréquentes</div>
        {FAQ.map((f) => (
          <details key={f.q} style={{ borderBottom: "1px solid #F0EDEA", padding: "12px 2px" }}>
            <summary style={{ font: "600 13px var(--font)", color: "#1A1520", cursor: "pointer", listStyle: "none" }}>
              {f.q}
            </summary>
            <div style={{ font: "400 12.5px/1.65 var(--font)", color: "#5C5560", marginTop: 8, paddingLeft: 2 }}>{f.a}</div>
          </details>
        ))}
        <div style={{ font: "400 12px var(--font)", color: "#9A9299", marginTop: 14 }}>
          Une question sans réponse ? <Link href="/admin/contact" style={{ color: colors.brand, font: "600 12px var(--font)" }}>Contactez l&apos;équipe Guesto →</Link>
        </div>
      </div>
    </div>
  );
}
