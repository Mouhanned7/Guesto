"use client";

import { useActionState, useState } from "react";
import {
  updateAccountCredentials,
  deleteAccount,
  type AccountState,
} from "@/lib/superadmin-actions";

const ACCENT = "#8A4FBE";
const EMPTY: AccountState = {};

/**
 * Mot de passe fort, lisible au téléphone.
 *
 * Alphabet sans caractères ambigus (0/O, 1/l/I) : ces identifiants sont
 * souvent dictés ou recopiés à la main par l'équipe Guesto.
 * `crypto.getRandomValues` et non `Math.random` — c'est un secret d'accès.
 */
function generatePassword(length = 14): string {
  const alphabet = "abcdefghijkmnpqrstuvwxyzABCDEFGHJKLMNPQRSTUVWXYZ23456789";
  const bytes = new Uint32Array(length);
  crypto.getRandomValues(bytes);
  return Array.from(bytes, (b) => alphabet[b % alphabet.length]).join("");
}

/** Bouton « copier » discret, avec accusé de réception. */
function CopyButton({ value, label }: { value: string; label: string }) {
  const [done, setDone] = useState(false);
  return (
    <button
      type="button"
      onClick={async () => {
        try {
          await navigator.clipboard.writeText(value);
          setDone(true);
          setTimeout(() => setDone(false), 1600);
        } catch {
          /* presse-papiers refusé (page non sécurisée) : la valeur reste
             sélectionnable à la main, on n'affiche pas d'erreur. */
        }
      }}
      title={`Copier ${label}`}
      aria-label={`Copier ${label}`}
      style={{
        flex: "none",
        height: 26,
        padding: "0 9px",
        borderRadius: 8,
        border: "1px solid #E4DFDA",
        cursor: "pointer",
        background: done ? "#E9F7EF" : "#fff",
        color: done ? "#1F9D5B" : "#5C5560",
        font: "600 11px var(--font)",
      }}
    >
      {done ? "Copié ✓" : "Copier"}
    </button>
  );
}

/**
 * Gestion des identifiants d'UN compte (restaurant owner ou serveur) par le
 * superadmin : consulter l'e-mail, le changer, redéfinir le mot de passe,
 * supprimer le compte.
 *
 * ⚠️ Le mot de passe EXISTANT n'est affichable nulle part : Supabase n'en
 * conserve qu'un hachage bcrypt, il n'existe aucune requête ni aucune clé qui
 * permette de le relire. Quand un partenaire perd le sien, on lui en attribue
 * un nouveau — d'où le générateur ci-dessous, qui l'affiche une fois pour
 * qu'on puisse le lui transmettre.
 */
export default function AccountCredentials({
  userId,
  email,
  kind,
  label,
}: {
  userId: string;
  email: string;
  kind: "restaurant" | "server";
  label: string;
}) {
  const [open, setOpen] = useState(false);
  const [password, setPassword] = useState("");
  const [cred, credAction, credPending] = useActionState(updateAccountCredentials, EMPTY);
  const [del, delAction, delPending] = useActionState(deleteAccount, EMPTY);

  const input: React.CSSProperties = {
    width: "100%",
    height: 38,
    borderRadius: 10,
    border: "1px solid #E4DFDA",
    padding: "0 12px",
    font: "500 13px var(--font)",
    background: "#fff",
    color: "#1A1520",
  };
  const fieldLabel: React.CSSProperties = {
    display: "block",
    font: "600 10.5px var(--font)",
    color: "#9A9299",
    letterSpacing: ".04em",
    marginBottom: 5,
  };

  return (
    <div style={{ marginTop: 12 }}>
      {/* E-mail de connexion visible SANS déplier : c'est l'information qu'on
          vient chercher le plus souvent (support, rappel au partenaire). */}
      <div style={{ display: "flex", alignItems: "center", gap: 8, flexWrap: "wrap", marginBottom: 8 }}>
        <span style={{ font: "600 11px var(--font)", color: "#9A9299" }}>Connexion&nbsp;:</span>
        <code
          style={{
            font: "600 12px ui-monospace, monospace",
            color: "#1A1520",
            background: "#F5F2F7",
            padding: "4px 9px",
            borderRadius: 8,
            wordBreak: "break-all",
          }}
        >
          {email}
        </code>
        {email && email !== "—" && <CopyButton value={email} label="l'e-mail" />}
      </div>

      <button
        type="button"
        onClick={() => setOpen((o) => !o)}
        style={{ font: "600 12px var(--font)", color: ACCENT, background: "none", padding: 0, cursor: "pointer" }}
      >
        {open ? "Masquer l'accès ▲" : "Gérer l'accès (e-mail / mot de passe) ▾"}
      </button>

      {open && (
        <div style={{ marginTop: 12, padding: 14, borderRadius: 12, background: "#F7F4FA", display: "flex", flexDirection: "column", gap: 12 }}>
          <form action={credAction} style={{ display: "flex", flexDirection: "column", gap: 12 }}>
            <input type="hidden" name="userId" value={userId} />

            <div>
              <span style={fieldLabel}>NOUVEL E-MAIL — laisser vide pour ne pas changer</span>
              <input style={input} type="email" name="email" defaultValue="" placeholder={email} autoComplete="off" />
            </div>

            <div>
              <span style={fieldLabel}>NOUVEAU MOT DE PASSE — laisser vide pour ne pas changer</span>
              <div style={{ display: "flex", gap: 7, alignItems: "center", flexWrap: "wrap" }}>
                <input
                  style={{ ...input, flex: "1 1 160px", width: "auto", fontFamily: password ? "ui-monospace, monospace" : undefined }}
                  type="text"
                  name="password"
                  value={password}
                  onChange={(e) => setPassword(e.target.value)}
                  placeholder="min. 6 caractères"
                  autoComplete="off"
                />
                <button
                  type="button"
                  onClick={() => setPassword(generatePassword())}
                  style={{ flex: "none", height: 38, padding: "0 12px", borderRadius: 10, border: "1px solid #E4DFDA", cursor: "pointer", background: "#fff", color: ACCENT, font: "600 12px var(--font)" }}
                >
                  Générer
                </button>
                {password && <CopyButton value={password} label="le mot de passe" />}
              </div>
              {/* Dire pourquoi le mot de passe actuel n'est pas là évite qu'on
                  le cherche indéfiniment ailleurs. */}
              <div style={{ font: "400 10.5px/1.5 var(--font)", color: "#9A9299", marginTop: 6 }}>
                Le mot de passe actuel ne peut pas être affiché : Supabase n&apos;en garde
                qu&apos;une empreinte chiffrée, irréversible. Générez-en un nouveau et
                copiez-le <b>avant</b> d&apos;enregistrer — il ne sera plus consultable ensuite.
              </div>
            </div>

            <button
              type="submit"
              disabled={credPending}
              style={{ height: 40, borderRadius: 10, border: "none", cursor: "pointer", background: ACCENT, color: "#fff", font: "700 13px var(--font)", opacity: credPending ? 0.6 : 1 }}
            >
              {credPending ? "Enregistrement…" : "Mettre à jour les identifiants"}
            </button>
            {cred.error && <div style={{ font: "500 12px/1.5 var(--font)", color: "#D64545" }}>{cred.error}</div>}
            {cred.ok && <div style={{ font: "600 12px var(--font)", color: "#1F9D5B" }}>{cred.ok}</div>}
          </form>

          <form action={delAction}>
            <input type="hidden" name="userId" value={userId} />
            <input type="hidden" name="kind" value={kind} />
            <button
              type="submit"
              disabled={delPending}
              onClick={(e) => {
                if (
                  !window.confirm(
                    kind === "restaurant"
                      ? `Supprimer définitivement le restaurant « ${label} », son compte et toutes ses données (tables, menu, commandes) ?`
                      : `Supprimer définitivement le compte serveur « ${label} » ?`,
                  )
                )
                  e.preventDefault();
              }}
              style={{ width: "100%", height: 38, borderRadius: 10, border: "1px solid #D6454544", cursor: "pointer", background: "#fff", color: "#D64545", font: "600 12px var(--font)", opacity: delPending ? 0.6 : 1 }}
            >
              {delPending ? "Suppression…" : "Supprimer ce compte"}
            </button>
            {del.error && <div style={{ font: "500 12px var(--font)", color: "#D64545", marginTop: 6 }}>{del.error}</div>}
          </form>
        </div>
      )}
    </div>
  );
}
