"use client";

import Link from "next/link";
import { useActionState } from "react";
import { definirPinServeur, type PinState } from "@/lib/admin-actions";
import { colors } from "@/lib/theme";
import SubmitButton from "@/components/ui/SubmitButton";

/**
 * Attribution du CODE DE CAISSE d'un serveur.
 *
 * ── Ce que ce code est, et ce qu'il n'est pas ──────────────────────────────
 * Il n'ouvre AUCUN accès. La caisse reste connectée avec le compte du
 * propriétaire, et c'est toujours la RLS qui autorise. Le PIN ne fait qu'une
 * chose : il ATTRIBUE un acte à une personne, au lieu de le mettre au compte
 * du patron par défaut. Sans lui, un serveur qui ouvre le tiroir à 22 h, c'est
 * le patron dans le journal — et le rapport Z ne vaut rien.
 *
 * Ce n'est donc pas un mot de passe : il se tape vingt fois par service, d'une
 * main, sans regarder. Quatre chiffres, pas plus.
 *
 * ── Un code posé ne se relit jamais ────────────────────────────────────────
 * `servers.pin_hash` est un haché bcrypt : personne — ni l'owner, ni le
 * superadmin, ni cette page — ne peut le retrouver. C'est la même règle que
 * pour les mots de passe des comptes. On ne peut donc qu'en attribuer un
 * NOUVEAU, et l'écran le dit plutôt que de laisser chercher un bouton
 * « afficher le code » qui n'existera jamais.
 */
export default function ServerPin({
  serverId,
  nom,
  aDejaUnCode,
}: {
  serverId: string;
  nom: string;
  aDejaUnCode: boolean;
}) {
  const [etat, action] = useActionState<PinState, FormData>(definirPinServeur, {});

  return (
    <div style={{ position: "fixed", inset: 0, zIndex: 90, display: "flex", alignItems: "center", justifyContent: "center", padding: 20 }}>
      <Link href="/admin/serveurs" aria-label="Fermer" style={{ position: "absolute", inset: 0, background: "rgba(23,19,28,.32)" }} />

      <form
        action={action}
        style={{ position: "relative", width: 420, maxWidth: "94vw", background: "#fff", borderRadius: 20, padding: 26, boxShadow: "0 30px 70px rgba(23,19,28,.3)", fontFamily: "var(--font)" }}
      >
        <input type="hidden" name="serverId" value={serverId} />

        <div style={{ font: "800 19px var(--font)", color: "#1A1520" }}>
          Code de caisse — {nom}
        </div>
        <div style={{ font: "500 12.5px/1.7 var(--font)", color: "#5C5560", margin: "8px 0 16px" }}>
          Quatre chiffres, que {nom.split(" ")[0]} tapera à la caisse pour
          s&apos;identifier. Il n&apos;ouvre <b>aucun accès</b> — il sert à
          savoir <b>qui</b> a ouvert le tiroir, accordé une remise ou clôturé le
          service.
        </div>

        {aDejaUnCode && (
          <div style={{ padding: "10px 13px", borderRadius: 12, background: "#F5F3F1", font: "500 12px/1.6 var(--font)", color: "#5C5560", marginBottom: 14 }}>
            Un code est déjà défini. Il est <b>haché</b> et ne peut pas être
            relu — même par vous. Saisir un nouveau code remplacera l&apos;ancien.
          </div>
        )}

        <input
          name="pin"
          type="password"
          inputMode="numeric"
          autoComplete="off"
          maxLength={4}
          autoFocus
          placeholder="••••"
          aria-label="Code à quatre chiffres"
          style={{ width: "100%", height: 58, borderRadius: 14, border: "1.5px solid #E4DFDA", background: "#FBFAF8", textAlign: "center", font: "800 28px var(--font)", letterSpacing: 14, color: "#1A1520", outline: "none" }}
        />

        {etat.error && (
          <div style={{ marginTop: 10, font: "600 12.5px var(--font)", color: "#B23B3B", textAlign: "center" }}>
            {etat.error}
          </div>
        )}
        {etat.ok && (
          <div style={{ marginTop: 10, font: "600 12.5px var(--font)", color: "#1F7A4C", textAlign: "center" }}>
            {etat.ok}
          </div>
        )}

        <div style={{ display: "flex", gap: 10, marginTop: 16 }}>
          <Link
            href="/admin/serveurs"
            style={{ flex: 1, height: 46, borderRadius: 13, border: "1px solid #E4DFDA", background: "#fff", color: "#5C5560", font: "600 13px var(--font)", display: "flex", alignItems: "center", justifyContent: "center" }}
          >
            Fermer
          </Link>
          <SubmitButton
            pendingLabel="Enregistrement…"
            style={{ flex: 1.4, height: 46, borderRadius: 13, border: "none", background: colors.brand, color: "#fff", font: "700 14px var(--font)", cursor: "pointer" }}
          >
            {aDejaUnCode ? "Remplacer le code" : "Définir le code"}
          </SubmitButton>
        </div>
      </form>
    </div>
  );
}
