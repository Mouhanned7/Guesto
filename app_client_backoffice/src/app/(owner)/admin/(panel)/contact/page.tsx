import Link from "next/link";
import { colors } from "@/lib/theme";
import { getOwner } from "@/data/admin";
import ContactForm from "@/components/admin/ContactForm";
import SupportChat from "@/components/support/SupportChat";

// Coordonnées du support Guesto — à ajuster quand les canaux officiels ouvrent.
const SUPPORT = {
  email: "contact@guesto-service.com",
  phone: "+216 70 000 000",
  whatsapp: "21670000000",
  hours: "Lun – Sam · 9h à 19h",
};

const card: React.CSSProperties = { background: "#fff", borderRadius: 18, padding: 24, boxShadow: "0 8px 24px rgba(23,19,28,.05)" };

/** Contact : coordonnées de l'équipe Guesto + formulaire (e-mail prérempli). */
export default async function ContactPage() {
  const owner = await getOwner();

  return (
    <div>
      <div style={{ font: "700 24px var(--font)", color: "#1A1520" }}>Contact</div>
      <div style={{ font: "500 13px var(--font)", color: "#9A9299", marginTop: 3 }}>
        L&apos;équipe Guesto vous répond en moins de 24 h ouvrées.
      </div>

      <div style={{ display: "grid", gridTemplateColumns: "1fr 1.15fr", gap: 18, marginTop: 22, alignItems: "start" }}>
        {/* coordonnées */}
        <div style={{ display: "flex", flexDirection: "column", gap: 14 }}>
          <a href={`mailto:${SUPPORT.email}`} style={{ ...card, display: "flex", alignItems: "center", gap: 14 }}>
            <div style={{ width: 44, height: 44, borderRadius: 13, background: "#FCEAE2", display: "flex", alignItems: "center", justifyContent: "center", flex: "none" }}>
              <svg width="20" height="20" viewBox="0 0 24 24" fill="none" style={{ stroke: colors.brand }} strokeWidth="1.9"><rect x="3" y="5" width="18" height="14" rx="2.5" /><path d="M3 7l9 6 9-6" /></svg>
            </div>
            <div>
              <div style={{ font: "700 14px var(--font)", color: "#1A1520" }}>E-mail</div>
              <div style={{ font: "500 13px var(--font)", color: colors.brand, marginTop: 2 }}>{SUPPORT.email}</div>
            </div>
          </a>

          <a href={`tel:${SUPPORT.phone.replace(/\s/g, "")}`} style={{ ...card, display: "flex", alignItems: "center", gap: 14 }}>
            <div style={{ width: 44, height: 44, borderRadius: 13, background: "#EAF1FE", display: "flex", alignItems: "center", justifyContent: "center", flex: "none" }}>
              <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke={colors.info} strokeWidth="1.9"><path d="M22 16.9v3a2 2 0 01-2.2 2 19.8 19.8 0 01-8.6-3.1 19.5 19.5 0 01-6-6A19.8 19.8 0 012.1 4.2 2 2 0 014.1 2h3a2 2 0 012 1.7c.1 1 .4 2 .7 2.9a2 2 0 01-.5 2.1L8 10a16 16 0 006 6l1.3-1.3a2 2 0 012.1-.5c.9.3 1.9.6 2.9.7a2 2 0 011.7 2z" /></svg>
            </div>
            <div>
              <div style={{ font: "700 14px var(--font)", color: "#1A1520" }}>Téléphone</div>
              <div style={{ font: "500 13px var(--font)", color: "#5C5560", marginTop: 2 }}>{SUPPORT.phone}</div>
            </div>
          </a>

          <a href={`https://wa.me/${SUPPORT.whatsapp}`} target="_blank" rel="noreferrer" style={{ ...card, display: "flex", alignItems: "center", gap: 14 }}>
            <div style={{ width: 44, height: 44, borderRadius: 13, background: "#E7F6EC", display: "flex", alignItems: "center", justifyContent: "center", flex: "none" }}>
              <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke={colors.success} strokeWidth="1.9"><path d="M21 11.5a8.5 8.5 0 01-12.4 7.5L3 21l2-5.6A8.5 8.5 0 1121 11.5z" /><path d="M8.5 10.5c.5 2 2.5 4 4.5 4.5l1.5-1.5 2.5 1" /></svg>
            </div>
            <div>
              <div style={{ font: "700 14px var(--font)", color: "#1A1520" }}>WhatsApp</div>
              <div style={{ font: "500 13px var(--font)", color: "#5C5560", marginTop: 2 }}>Réponse rapide en journée</div>
            </div>
          </a>

          <div style={{ ...card, display: "flex", alignItems: "center", gap: 14 }}>
            <div style={{ width: 44, height: 44, borderRadius: 13, background: "#F5EEF9", display: "flex", alignItems: "center", justifyContent: "center", flex: "none" }}>
              <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke={colors.violet} strokeWidth="1.9"><circle cx="12" cy="12" r="9" /><path d="M12 7v5l3 3" /></svg>
            </div>
            <div>
              <div style={{ font: "700 14px var(--font)", color: "#1A1520" }}>Horaires du support</div>
              <div style={{ font: "500 13px var(--font)", color: "#5C5560", marginTop: 2 }}>{SUPPORT.hours}</div>
            </div>
          </div>

          <div style={{ font: "400 12px/1.6 var(--font)", color: "#9A9299", padding: "0 6px" }}>
            Avant d&apos;écrire, la réponse est peut-être déjà dans la{" "}
            <Link href="/admin/formation" style={{ color: colors.brand, font: "600 12px var(--font)" }}>Formation</Link> — guides et questions fréquentes.
          </div>
        </div>

        {/* Messagerie interne — réponse dans le back-office, sans e-mail.
            Le formulaire e-mail reste dessous (pièces jointes, archivage). */}
        <div style={{ display: "flex", flexDirection: "column", gap: 18 }}>
          <div style={card}>
            <div style={{ display: "flex", alignItems: "center", justifyContent: "space-between", gap: 12, flexWrap: "wrap", marginBottom: 14 }}>
              <div>
                <div style={{ font: "700 15px var(--font)", color: "#1A1520" }}>Messagerie Guesto</div>
                <div style={{ font: "400 12px var(--font)", color: "#9A9299", marginTop: 2 }}>
                  Discussion directe avec l&apos;équipe — la réponse arrive ici même.
                </div>
              </div>
              <span style={{ display: "flex", alignItems: "center", gap: 6, font: "600 11px var(--font)", color: colors.success }}>
                <span style={{ width: 7, height: 7, borderRadius: "50%", background: colors.success }} />
                En direct
              </span>
            </div>
            <SupportChat restaurantId={owner.restaurantId} side="owner" height={360} />
          </div>

          <div style={card}>
            <div style={{ font: "700 15px var(--font)", color: "#1A1520", marginBottom: 16 }}>Écrivez-nous par e-mail</div>
            <ContactForm
              supportEmail={SUPPORT.email}
              restaurantName={owner.restaurantName}
              ownerName={owner.name}
            />
          </div>
        </div>
      </div>
    </div>
  );
}
