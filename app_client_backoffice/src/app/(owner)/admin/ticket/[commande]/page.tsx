import Link from "next/link";
import AutoPrint from "@/components/admin/AutoPrint";
import PrintButton from "@/components/admin/PrintButton";
import { getTicket } from "@/data/admin";
import { getOwnerSession } from "@/lib/session";
import { price } from "@/lib/format";

/**
 * LE TICKET — 80 mm, découpé par station.
 *
 * Une page HTML et non un PDF : c'est elle que la caisse Windows imprime en
 * silence (fenêtre invisible + pilote), et c'est elle que le navigateur
 * imprime quand on réimprime à la main. Un seul document pour les deux
 * chemins, donc un seul rendu à maintenir.
 *
 *   /admin/ticket/<commande>?station=<id>   → ticket de PRODUCTION (cuisine)
 *   /admin/ticket/<commande>                → REÇU complet (prix + TVA)
 *   …&auto=1                                → s'imprime tout seul à l'ouverture
 *
 * Hors du groupe (panel) : pas de sidebar, la page EST le document.
 */
export default async function TicketPage({
  params,
  searchParams,
}: {
  params: Promise<{ commande: string }>;
  searchParams: Promise<{ [key: string]: string | string[] | undefined }>;
}) {
  // Le layout (panel) ne couvre pas cette page : la garde est explicite, et
  // c'est la session OWNER — pas celle de l'équipe Guesto.
  const session = await getOwnerSession();
  if (!session) {
    return (
      <div style={{ padding: 40, font: "600 14px var(--font)" }}>
        Accès réservé.{" "}
        <Link href="/admin/login" style={{ color: "#F4682E" }}>Se connecter</Link>
      </div>
    );
  }

  const [{ commande }, q] = await Promise.all([params, searchParams]);
  const stationId = typeof q.station === "string" ? q.station : undefined;
  const auto = q.auto === "1";

  const ticket = await getTicket(commande, stationId);
  if (!ticket) {
    return <div style={{ padding: 40, font: "600 14px var(--font)" }}>Commande introuvable.</div>;
  }

  // Ticket de production VIDE : cette station n'a rien à préparer sur cette
  // commande. On le dit au lieu d'imprimer une feuille blanche — c'est le
  // symptôme d'un découpage de catégories mal réglé.
  const vide = ticket.lignes.length === 0;

  return (
    <div style={{ background: "#fff", minHeight: "100dvh", fontFamily: "var(--font)" }}>
      <style>{`
        /* 80 mm de papier, 72 mm utiles : les imprimantes à rouleau réservent
           ~4 mm de chaque côté. Écrire jusqu'au bord fait rogner les prix. */
        @page { size: 80mm auto; margin: 0; }

        @media print {
          .no-print { display: none !important; }
          body { background: #fff !important; }
          /* Sans ceci, le navigateur retire les aplats à l'impression et les
             bandeaux (station, allergies) sortent blancs sur blanc. */
          .ticket, .ticket * {
            -webkit-print-color-adjust: exact !important;
            print-color-adjust: exact !important;
          }
        }

        .ticket {
          width: 72mm;
          margin: 0 auto;
          padding: 4mm 0 10mm;
          color: #000;
          /* Une chasse fixe : les quantités et les prix s'alignent en colonne
             sans tableau, et le rendu ne dépend pas d'une police installée. */
          font: 400 12px/1.45 "Consolas", "Courier New", monospace;
        }
        .ticket .titre { font-size: 17px; font-weight: 800; text-align: center; }
        .ticket .sous  { text-align: center; font-size: 11px; }
        .ticket hr { border: none; border-top: 1px dashed #000; margin: 7px 0; }
        .ticket .ligne { display: flex; gap: 6px; margin-bottom: 5px; }
        .ticket .qte { font-weight: 800; min-width: 22px; }
        .ticket .nom { flex: 1; font-weight: 700; }
        .ticket .prix { text-align: right; white-space: nowrap; }
        /* Suppléments et consignes : ce sont eux qu'on rate en cuisine. */
        .ticket .supp { margin-left: 28px; font-weight: 700; }
        .ticket .consigne {
          margin: 3px 0 3px 28px; padding: 2px 5px;
          border: 1px solid #000; font-weight: 800; text-transform: uppercase;
        }
        .ticket .station {
          text-align: center; font-weight: 800; font-size: 15px;
          border: 2px solid #000; padding: 3px 0; margin-bottom: 6px;
        }
        .ticket .pied { font-size: 10px; text-align: center; line-height: 1.5; }
      `}</style>

      {auto && <AutoPrint />}

      <div
        className="no-print"
        style={{ display: "flex", gap: 12, alignItems: "center", justifyContent: "center", padding: "18px 16px 6px", flexWrap: "wrap" }}
      >
        <PrintButton />
        <span style={{ font: "500 12px var(--font)", color: "#9A9299" }}>
          {ticket.production ? `Ticket de production · ${ticket.station}` : "Reçu client"}
        </span>
      </div>

      <div className="ticket">
        {/* En-tête : ce que le poste doit voir en premier. En production c'est
            la STATION et la table ; sur un reçu, c'est le restaurant. */}
        {ticket.production ? (
          <>
            <div className="station">{ticket.station || "PRODUCTION"}</div>
            <div className="titre">TABLE {ticket.table}</div>
          </>
        ) : (
          <>
            <div className="titre">{ticket.fiscal.raisonSociale || ticket.restaurant}</div>
            {ticket.fiscal.adresseFiscale && <div className="sous">{ticket.fiscal.adresseFiscale}</div>}
            <div className="sous">Table {ticket.table}</div>
          </>
        )}

        <div className="sous">
          Commande n°{ticket.number || "—"} · {ticket.heure}
        </div>

        <hr />

        {vide ? (
          <div style={{ textAlign: "center", fontWeight: 700, padding: "10px 0" }}>
            Rien à préparer pour ce poste.
          </div>
        ) : (
          ticket.lignes.map((l) => (
            <div key={l.id}>
              <div className="ligne">
                <span className="qte">{l.qty}×</span>
                <span className="nom">{l.name}</span>
                {!ticket.production && <span className="prix">{price(l.total)}</span>}
              </div>
              {/* Suppléments : c'est ce qu'il faut préparer. */}
              {l.note && <div className="supp">+ {l.note}</div>}
              {/* Consigne du convive : encadrée et en capitales — elle peut
                  porter une allergie, et un ticket se lit en diagonale. */}
              {l.clientNote && <div className="consigne">{l.clientNote}</div>}
            </div>
          ))
        )}

        <hr />

        {ticket.production ? (
          <div className="sous" style={{ fontWeight: 700 }}>
            {ticket.lignes.reduce((n, l) => n + l.qty, 0)} article
            {ticket.lignes.reduce((n, l) => n + l.qty, 0) > 1 ? "s" : ""}
          </div>
        ) : (
          <>
            <div className="ligne">
              <span className="nom" style={{ fontSize: 14 }}>TOTAL</span>
              <span className="prix" style={{ fontWeight: 800, fontSize: 14 }}>{price(ticket.total)}</span>
            </div>

            {/* VENTILATION TVA — ce qui fait du ticket un justificatif.
                Absente si le patch supabase/tva.sql n'a pas été joué : le reçu
                sort quand même, mais il n'est pas comptabilisable. */}
            {ticket.tva.length > 0 && (
              <>
                <hr />
                <div style={{ fontSize: 10.5 }}>
                  {ticket.tva.map((v) => (
                    <div className="ligne" key={v.taux} style={{ marginBottom: 2 }}>
                      <span style={{ minWidth: 46 }}>TVA {v.taux}%</span>
                      <span className="nom" style={{ fontWeight: 400 }}>
                        HT {price(v.baseHt)}
                      </span>
                      <span className="prix">{price(v.montantTva)}</span>
                    </div>
                  ))}
                </div>
              </>
            )}

            <hr />
            <div className="pied">
              {ticket.fiscal.matriculeFiscal ? (
                <>MF {ticket.fiscal.matriculeFiscal}</>
              ) : (
                <span className="no-print" style={{ color: "#B23B3B" }}>
                  ⚠ Matricule fiscal non renseigné (Paramètres → Identité fiscale)
                </span>
              )}
              <br />
              Merci de votre visite
            </div>
          </>
        )}
      </div>
    </div>
  );
}
