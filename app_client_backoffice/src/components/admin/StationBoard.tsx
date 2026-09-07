"use client";

import { useActionState, useCallback, useEffect, useState } from "react";
import { colors } from "@/lib/theme";
import {
  createStation,
  updateStation,
  deleteStation,
  type ActionState,
} from "@/lib/admin-actions";
import type { AdminCategory, AdminStation } from "@/data/admin";
import { laCaisse, type Imprimante } from "@/lib/caisse";
import SubmitButton from "@/components/ui/SubmitButton";

/**
 * Gestion des POSTES de production.
 *
 * Un poste = des catégories du menu + une sortie (imprimante ou écran). À la
 * confirmation d'une commande, chacun ne reçoit que ses lignes : le bar
 * imprime les boissons, la cuisine les plats.
 *
 * ── Deux réglages, deux endroits, et ce n'est pas un oubli ─────────────────
 * Le NOM et les CATÉGORIES vivent en base : ils décrivent l'organisation du
 * restaurant, et valent pour toutes les caisses.
 * L'IMPRIMANTE et le TIROIR vivent sur le POSTE (`reglages.json` de la
 * caisse) : c'est le PC qui connaît ses imprimantes, le nom Windows change
 * avec le pilote installé, et deux caisses du même restaurant peuvent être
 * branchées différemment.
 */

const carte: React.CSSProperties = {
  background: "#fff",
  borderRadius: 18,
  border: "1px solid #ECE8E4",
  padding: 20,
};

const champ: React.CSSProperties = {
  width: "100%",
  height: 44,
  border: "1px solid #E4DFDA",
  borderRadius: 12,
  padding: "0 13px",
  font: "500 14px var(--font)",
  color: "#1A1520",
  background: "#fff",
};

export default function StationBoard({
  stations,
  categories,
}: {
  stations: AdminStation[];
  categories: AdminCategory[];
}) {
  const [creation, creerAction] = useActionState<ActionState, FormData>(createStation, {});
  const [kind, setKind] = useState<"printer" | "display">("printer");

  // Réglages du POSTE (imprimantes, tiroir) — uniquement dans la caisse.
  const [dansLaCaisse, setDansLaCaisse] = useState(false);
  const [imprimantes, setImprimantes] = useState<Imprimante[]>([]);
  const [assoc, setAssoc] = useState<Record<string, string>>({});
  const [stationTiroir, setStationTiroir] = useState("");

  useEffect(() => {
    const caisse = laCaisse();
    if (!caisse) return;
    setDansLaCaisse(true);
    void (async () => {
      const [liste, cfg] = await Promise.all([caisse.imprimantes(), caisse.reglagesLire()]);
      setImprimantes(liste);
      setAssoc(cfg.imprimantes ?? {});
      setStationTiroir(cfg.stationTiroir ?? "");
    })();
  }, []);

  const associer = useCallback(async (stationId: string, imprimante: string) => {
    const caisse = laCaisse();
    if (!caisse) return;
    const suivant = { ...assoc, [stationId]: imprimante };
    if (!imprimante) delete suivant[stationId];
    setAssoc(suivant);
    await caisse.reglagesEcrire({ imprimantes: suivant });
  }, [assoc]);

  const designerTiroir = useCallback(async (stationId: string) => {
    const caisse = laCaisse();
    if (!caisse) return;
    // Un seul poste porte le tiroir : le désigner ailleurs le retire d'ici.
    const suivant = stationTiroir === stationId ? "" : stationId;
    setStationTiroir(suivant);
    await caisse.reglagesEcrire({ stationTiroir: suivant });
  }, [stationTiroir]);

  return (
    <div style={{ display: "flex", flexDirection: "column", gap: 18 }}>
      {!dansLaCaisse && (
        <div style={{ ...carte, background: "#FDF0E3", border: "1px solid #F0DCBC", color: "#8A5A1F", font: "500 12.5px/1.7 var(--font)" }}>
          Vous êtes dans un navigateur. Le nom des postes et leurs catégories se
          règlent ici, mais <b>le choix des imprimantes et du tiroir-caisse ne
          s&apos;affiche que dans l&apos;application Guesto Caisse</b> — c&apos;est
          le PC qui connaît ses imprimantes.
        </div>
      )}

      {/* ---- Créer un poste ---------------------------------------------- */}
      <form action={creerAction} style={carte}>
        <div style={{ font: "700 13px var(--font)", color: "#1A1520", letterSpacing: ".03em" }}>
          NOUVEAU POSTE
        </div>
        <div style={{ font: "500 12.5px/1.6 var(--font)", color: "#5C5560", margin: "8px 0 14px" }}>
          Le bar, la cuisine chaude, la pâtisserie. Vous choisirez ensuite
          quelles catégories du menu lui reviennent.
        </div>

        <div style={{ display: "flex", gap: 10, flexWrap: "wrap", alignItems: "center" }}>
          <input
            name="name"
            placeholder="Nom du poste — ex. Bar"
            aria-label="Nom du poste"
            style={{ ...champ, flex: 1, minWidth: 200 }}
          />
          {/* Le type ne se change plus après coup : un écran a un code
              d'appairage, une imprimante non. Autant le dire tout de suite. */}
          <div style={{ display: "flex", gap: 6 }}>
            {(["printer", "display"] as const).map((k) => (
              <label
                key={k}
                style={{
                  display: "flex",
                  alignItems: "center",
                  gap: 7,
                  height: 44,
                  padding: "0 14px",
                  borderRadius: 12,
                  cursor: "pointer",
                  border: `1.5px solid ${kind === k ? colors.brand : "#E4DFDA"}`,
                  background: kind === k ? "#FFF1EA" : "#fff",
                  color: kind === k ? colors.brand : "#5C5560",
                  font: "600 13px var(--font)",
                }}
              >
                <input
                  type="radio"
                  name="kind"
                  value={k}
                  checked={kind === k}
                  onChange={() => setKind(k)}
                  style={{ accentColor: colors.brand }}
                />
                {k === "printer" ? "🖨️ Imprimante" : "📱 Écran de poste"}
              </label>
            ))}
          </div>
          <SubmitButton
            pendingLabel="Création…"
            style={{ height: 44, padding: "0 20px", borderRadius: 12, border: "none", background: colors.brand, color: "#fff", font: "700 13px var(--font)", cursor: "pointer" }}
          >
            Créer
          </SubmitButton>
        </div>

        <ChoixCategories categories={categories} selection={[]} />

        {creation.error && <Message texte={creation.error} erreur />}
        {creation.success && <Message texte={creation.success} />}
      </form>

      {/* ---- Postes existants -------------------------------------------- */}
      {stations.length === 0 ? (
        <div style={{ ...carte, textAlign: "center", color: "#9A9299", font: "500 13px/1.7 var(--font)" }}>
          Aucun poste pour le moment.
          <br />
          Tant qu&apos;il n&apos;y en a pas, <b>rien ne s&apos;imprime</b> et aucun
          écran de cuisine n&apos;affiche de commande.
        </div>
      ) : (
        stations.map((s) => (
          <CarteStation
            key={s.id}
            station={s}
            categories={categories}
            dansLaCaisse={dansLaCaisse}
            imprimantes={imprimantes}
            imprimanteChoisie={assoc[s.id] ?? ""}
            onImprimante={(nom) => associer(s.id, nom)}
            porteLeTiroir={stationTiroir === s.id}
            onTiroir={() => designerTiroir(s.id)}
          />
        ))
      )}
    </div>
  );
}

function Message({ texte, erreur = false }: { texte: string; erreur?: boolean }) {
  return (
    <div
      style={{
        marginTop: 12,
        padding: "10px 13px",
        borderRadius: 11,
        background: erreur ? "#FDECEC" : "#E7F6EC",
        color: erreur ? "#B23B3B" : "#1F7A4C",
        font: "600 12.5px var(--font)",
      }}
    >
      {texte}
    </div>
  );
}

function CarteStation({
  station,
  categories,
  dansLaCaisse,
  imprimantes,
  imprimanteChoisie,
  onImprimante,
  porteLeTiroir,
  onTiroir,
}: {
  station: AdminStation;
  categories: AdminCategory[];
  dansLaCaisse: boolean;
  imprimantes: Imprimante[];
  imprimanteChoisie: string;
  onImprimante: (nom: string) => void;
  porteLeTiroir: boolean;
  onTiroir: () => void;
}) {
  const [etat, action] = useActionState<ActionState, FormData>(updateStation, {});
  const [testTiroir, setTestTiroir] = useState<string | null>(null);

  const essayerTiroir = async () => {
    const caisse = laCaisse();
    if (!caisse) return;
    const r = await caisse.ouvrirTiroir({ raison: "test depuis les réglages" });
    setTestTiroir(r.erreur ?? "Tiroir ouvert.");
    setTimeout(() => setTestTiroir(null), 5000);
  };

  return (
    <form action={action} style={{ ...carte, opacity: station.active ? 1 : 0.6 }}>
      <input type="hidden" name="id" value={station.id} />

      <div style={{ display: "flex", gap: 10, alignItems: "center", flexWrap: "wrap" }}>
        <span style={{ font: "700 17px var(--font)" }}>
          {station.kind === "printer" ? "🖨️" : "📱"}
        </span>
        <input
          name="name"
          defaultValue={station.name}
          aria-label="Nom du poste"
          style={{ ...champ, flex: 1, minWidth: 180 }}
        />
        <label style={{ display: "flex", alignItems: "center", gap: 7, font: "600 12.5px var(--font)", color: "#5C5560", whiteSpace: "nowrap" }}>
          <input
            type="checkbox"
            name="active"
            defaultChecked={station.active}
            style={{ accentColor: colors.brand, width: 16, height: 16 }}
          />
          Actif
        </label>
        <SubmitButton
          pendingLabel="…"
          style={{ height: 44, padding: "0 18px", borderRadius: 12, border: "none", background: colors.brand, color: "#fff", font: "700 13px var(--font)", cursor: "pointer" }}
        >
          Enregistrer
        </SubmitButton>
        {/* `formAction` distinct : pas de formulaire imbriqué, le HTML l'interdit. */}
        <button
          formAction={deleteStation}
          formNoValidate
          aria-label={`Supprimer le poste ${station.name}`}
          title="Supprimer ce poste"
          style={{ width: 44, height: 44, borderRadius: 12, border: "1px solid #F2D8D8", background: "#FFF7F7", color: "#D64545", font: "700 15px var(--font)", cursor: "pointer" }}
        >
          ✕
        </button>
      </div>

      {station.kind === "printer" ? (
        <div style={{ marginTop: 14 }}>
          {dansLaCaisse ? (
            <>
              <label style={{ display: "block", font: "600 12px var(--font)", color: "#5C5560", marginBottom: 6 }}>
                Imprimante de ce poste
              </label>
              {/* Une LISTE, jamais un champ libre : une faute de frappe dans un
                  nom d'imprimante ne se voit qu'au service suivant, quand le
                  ticket ne sort pas. */}
              <select
                value={imprimanteChoisie}
                onChange={(e) => onImprimante(e.target.value)}
                style={{ ...champ, maxWidth: 420, appearance: "none" }}
              >
                <option value="">— aucune (rien ne s&apos;imprimera) —</option>
                {imprimantes.map((i) => (
                  <option key={i.nom} value={i.nom}>
                    {i.nom}
                    {i.defaut ? " (par défaut)" : ""}
                  </option>
                ))}
              </select>

              <label style={{ display: "flex", alignItems: "center", gap: 9, marginTop: 14, font: "600 12.5px var(--font)", color: "#5C5560", cursor: "pointer" }}>
                <input
                  type="checkbox"
                  checked={porteLeTiroir}
                  onChange={onTiroir}
                  style={{ accentColor: colors.brand, width: 16, height: 16 }}
                />
                Cette imprimante pilote le <b>tiroir-caisse</b>
              </label>
              <div style={{ font: "500 11.5px/1.6 var(--font)", color: "#9A9299", marginTop: 4 }}>
                Le tiroir est un électro-aimant câblé à <b>une seule</b>
                {" "}imprimante — celle de la caisse, jamais celle de la cuisine.
              </div>

              {porteLeTiroir && (
                <div style={{ marginTop: 10, display: "flex", alignItems: "center", gap: 12, flexWrap: "wrap" }}>
                  <button
                    type="button"
                    onClick={essayerTiroir}
                    style={{ height: 38, padding: "0 15px", borderRadius: 11, border: "1px solid #DCD6D0", background: "#fff", color: "#5C5560", font: "600 12.5px var(--font)", cursor: "pointer" }}
                  >
                    Tester l&apos;ouverture
                  </button>
                  {testTiroir && (
                    <span style={{ font: "600 12px var(--font)", color: testTiroir.startsWith("Tiroir") ? "#1F7A4C" : "#B23B3B" }}>
                      {testTiroir}
                    </span>
                  )}
                </div>
              )}
            </>
          ) : (
            <div style={{ font: "500 12px/1.6 var(--font)", color: "#9A9299" }}>
              Imprimante et tiroir se règlent depuis l&apos;application <b>Guesto
              Caisse</b>, sur le PC où l&apos;imprimante est branchée.
            </div>
          )}
        </div>
      ) : (
        <div style={{ marginTop: 14, padding: "13px 16px", borderRadius: 13, background: "#F5F3F1" }}>
          <div style={{ font: "600 11px var(--font)", color: "#5C5560", letterSpacing: ".05em" }}>
            CODE D&apos;APPAIRAGE DE L&apos;ÉCRAN
          </div>
          <div style={{ font: "800 26px/1.2 var(--font)", color: "#1A1520", letterSpacing: ".18em", marginTop: 4 }}>
            {station.pairingCode || "—"}
          </div>
          <div style={{ font: "500 11.5px/1.6 var(--font)", color: "#9A9299", marginTop: 4 }}>
            À saisir une fois sur le téléphone du poste. Il ne contient ni O ni
            0, ni I ni 1 : ce code se lit sur un écran et se retape ailleurs,
            souvent mal éclairé.
          </div>
        </div>
      )}

      <ChoixCategories categories={categories} selection={station.categoryIds} />

      {etat.error && <Message texte={etat.error} erreur />}
      {etat.success && <Message texte={etat.success} />}
    </form>
  );
}

/**
 * Cases des catégories couvertes.
 *
 * AUCUNE cochée = TOUT le menu. Ce n'est pas une subtilité d'implémentation
 * mais le cas le plus fréquent — une seule imprimante pour tout le
 * restaurant — et il fallait l'écrire, sinon on coche les vingt catégories une
 * par une en croyant bien faire.
 */
function ChoixCategories({
  categories,
  selection,
}: {
  categories: AdminCategory[];
  selection: string[];
}) {
  const [choisies, setChoisies] = useState<string[]>(selection);
  const tout = choisies.length === 0;

  return (
    <div style={{ marginTop: 16 }}>
      <div style={{ display: "flex", alignItems: "baseline", gap: 10, flexWrap: "wrap", marginBottom: 9 }}>
        <span style={{ font: "600 12px var(--font)", color: "#5C5560" }}>Catégories reçues</span>
        <span style={{ font: "500 11.5px var(--font)", color: tout ? colors.brand : "#9A9299" }}>
          {tout
            ? "aucune cochée = TOUT le menu"
            : `${choisies.length} catégorie${choisies.length > 1 ? "s" : ""}`}
        </span>
        {!tout && (
          <button
            type="button"
            onClick={() => setChoisies([])}
            style={{ marginLeft: "auto", border: "none", background: "none", cursor: "pointer", font: "600 11.5px var(--font)", color: colors.brand }}
          >
            Tout le menu
          </button>
        )}
      </div>

      <div style={{ display: "flex", flexWrap: "wrap", gap: 7 }}>
        {categories.map((c) => {
          const on = choisies.includes(c.id);
          return (
            <label
              key={c.id}
              style={{
                display: "inline-flex",
                alignItems: "center",
                gap: 6,
                padding: "7px 12px",
                borderRadius: 20,
                cursor: "pointer",
                border: `1.5px solid ${on ? colors.brand : "#E4DFDA"}`,
                background: on ? "#FFF1EA" : "#fff",
                color: on ? colors.brand : "#5C5560",
                font: `${on ? 700 : 600} 12.5px var(--font)`,
              }}
            >
              <input
                type="checkbox"
                name="categoryIds"
                value={c.id}
                checked={on}
                onChange={() =>
                  setChoisies((cur) => (on ? cur.filter((x) => x !== c.id) : [...cur, c.id]))
                }
                style={{ display: "none" }}
              />
              {c.emoji} {c.name}
            </label>
          );
        })}
      </div>
    </div>
  );
}
