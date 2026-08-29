import Link from "next/link";
import QrCode from "@/components/admin/QrCode";
import PrintButton from "@/components/admin/PrintButton";
import { getAdminTables, getOwner } from "@/data/admin";
import { REMOTE_TABLE_LABEL, tableQrUrl } from "@/lib/qr-config";

/**
 * Planche des QR de toutes les tables — « Imprimer → Enregistrer en PDF ».
 *
 * Le bouton de la fiche d'une table exporte UNE étiquette en JPEG : parfait
 * pour en refaire une, intenable pour ouvrir un restaurant de quarante
 * couverts. Ici, tout le plan de salle sort d'un geste, dans l'ordre des
 * tables, prêt à découper.
 *
 * Pourquoi une vue imprimable et non un vrai PDF ? Le navigateur sait déjà
 * faire : « Enregistrer en PDF » est dans sa boîte d'impression, et le résultat
 * est vectoriel. Embarquer une bibliothèque PDF pour re-dessiner des cartes que
 * le navigateur rend déjà à l'identique aurait ajouté une dépendance et un
 * second rendu à maintenir — deux occasions de diverger de ce que l'owner voit
 * à l'écran. C'est déjà le choix fait pour le menu (`/admin/imprimer-menu`).
 *
 * Hors du groupe (panel) : pas de sidebar, la page est le document.
 */
export default async function PrintQrPage() {
  const [tables, owner] = await Promise.all([getAdminTables(), getOwner()]);

  // La table virtuelle « En ligne » n'a pas d'étiquette à poser : son lien se
  // partage sur les réseaux, il ne se colle sur aucune table.
  const floorTables = tables.filter((t) => t.label !== REMOTE_TABLE_LABEL);

  return (
    <div style={{ minHeight: "100dvh", background: "#F5F3F1", fontFamily: "var(--font)" }}>
      <style>{`
        @media print {
          .no-print { display: none !important; }
          body { background: #fff !important; }

          /* LE FOND COLORÉ DOIT SORTIR. Par défaut, les navigateurs retirent
             les aplats et les images de fond à l'impression (économie d'encre)
             — nos étiquettes sortaient blanches, sans la couleur du
             restaurant. La propriete print-color-adjust: exact le leur
             interdit. La case
             « Graphiques d'arrière-plan » de Chrome fait la même chose ; on ne
             compte pas dessus, personne ne la coche. */
          .qr-page, .qr-page * {
            -webkit-print-color-adjust: exact !important;
            print-color-adjust: exact !important;
          }

          /* Une étiquette ne se coupe JAMAIS en deux entre deux pages : une
             moitié de QR ne se scanne pas. */
          .qr-sheet { break-inside: avoid; page-break-inside: avoid; }
        }

        /* A4 portrait. Deux étiquettes par ligne : au format paysage 1050×600,
           une carte fait ~92 mm de large dans une page utile de 186 mm — deux
           tiennent côte à côte, et la planche passe de 40 pages à 20. */
        @page { size: A4 portrait; margin: 10mm; }
        .qr-grid {
          display: grid;
          grid-template-columns: repeat(2, 1fr);
          gap: 10mm 8mm;
        }
        @media (max-width: 700px) {
          /* À l'écran sur un téléphone, deux colonnes rendraient les QR
             illisibles — l'aperçu repasse sur une seule. L'impression, elle,
             garde ses deux colonnes : la règle @page ne dépend pas de la
             fenêtre. */
          .qr-grid { grid-template-columns: 1fr; }
        }
      `}</style>

      {/* barre d'outils — absente du papier */}
      <div className="no-print" style={{ display: "flex", alignItems: "center", justifyContent: "space-between", gap: 14, maxWidth: 820, margin: "0 auto", padding: "22px 20px 0", flexWrap: "wrap" }}>
        <Link href="/admin/tables" style={{ display: "flex", alignItems: "center", gap: 8, font: "600 13px var(--font)", color: "#5C5560" }}>
          <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2.2"><path d="M15 6l-6 6 6 6" /></svg>
          Retour aux tables
        </Link>
        <PrintButton />
      </div>

      <div className="no-print" style={{ maxWidth: 820, margin: "16px auto 0", padding: "0 20px" }}>
        <div style={{ font: "700 20px var(--font)", color: "#1A1520" }}>
          QR de vos {floorTables.length} table{floorTables.length > 1 ? "s" : ""}
        </div>
        <div style={{ font: "500 12.5px/1.6 var(--font)", color: "#9A9299", marginTop: 4 }}>
          Une étiquette par table, dans l&apos;ordre du plan de salle. Format
          <b> A4, deux par ligne</b>, fond coloré compris. Dans la fenêtre
          d&apos;impression, choisissez <b>Destination → Enregistrer au format
          PDF</b>.
        </div>
      </div>

      <div className="qr-page" style={{ maxWidth: 820, margin: "18px auto 40px", padding: "0 20px 20px" }}>
        {floorTables.length === 0 ? (
          <div className="no-print" style={{ padding: "34px 20px", borderRadius: 16, background: "#fff", font: "500 13px var(--font)", color: "#9A9299", textAlign: "center" }}>
            Aucune table — créez-en depuis le plan de salle.
          </div>
        ) : (
          <div className="qr-grid">
            {floorTables.map((t) => (
              <div key={t.id} className="qr-sheet">
                <div className="no-print" style={{ font: "600 12px var(--font)", color: "#9A9299", marginBottom: 6 }}>
                  Table {t.label.replace(/^T/, "")}
                </div>
                <QrCode
                  variant="card"
                  value={tableQrUrl(t.qrToken)}
                  title={owner.restaurantName}
                  subtitle={`Table ${t.label.replace(/^T/, "")}`}
                  restaurantLogo={owner.restaurantLogo}
                  restaurantColor={owner.restaurantColor}
                />
                {/* Trait de coupe : sur une planche de dix étiquettes, il dit
                    où passer les ciseaux sans entamer la voisine. */}
                <div style={{ borderBottom: "1px dashed #CFC7C0", marginTop: 10 }} />
              </div>
            ))}
          </div>
        )}
      </div>
    </div>
  );
}
