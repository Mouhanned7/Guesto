"use client";

import { useActionState, useRef, useState } from "react";
import { updateServerAvatar, type AccountState } from "@/lib/superadmin-actions";

const ACCENT = "#8A4FBE";
const EMPTY: AccountState = {};

/**
 * Photo d'un serveur, remplaçable par l'équipe Guesto.
 *
 * Par défaut cette photo EST le selfie de vérification d'identité — déjà pris,
 * déjà contrôlé. On ne la change que si ce selfie ne convient pas : cadrage
 * raté, visage peu lisible, ou demande du serveur.
 *
 * Le fichier n'est pas compressé côté navigateur : un portrait de profil pèse
 * quelques centaines de kilo-octets et la limite est à 5 Mo.
 */
export default function ServerAvatar({
  userId,
  avatar,
  name,
}: {
  userId: string;
  avatar: string;
  name: string;
}) {
  const [state, action, pending] = useActionState(updateServerAvatar, EMPTY);
  const formRef = useRef<HTMLFormElement>(null);
  const [preview, setPreview] = useState<string | null>(null);

  return (
    <form action={action} ref={formRef} style={{ position: "relative", flex: "none" }}>
      <input type="hidden" name="userId" value={userId} />

      <label
        title="Changer la photo"
        style={{ display: "block", position: "relative", width: 54, height: 54, cursor: pending ? "default" : "pointer" }}
      >
        {/* eslint-disable-next-line @next/next/no-img-element */}
        <img
          loading="lazy"
          decoding="async"
          src={preview ?? avatar}
          alt={name}
          style={{ width: 54, height: 54, borderRadius: 15, objectFit: "cover", display: "block", opacity: pending ? 0.5 : 1 }}
        />

        {/* Pastille appareil photo : sans elle, rien n'indique que l'image
            est cliquable. */}
        <span
          style={{
            position: "absolute",
            right: -4,
            bottom: -4,
            width: 22,
            height: 22,
            borderRadius: "50%",
            background: ACCENT,
            border: "2px solid #fff",
            display: "grid",
            placeItems: "center",
          }}
        >
          <svg width="11" height="11" viewBox="0 0 24 24" fill="none" stroke="#fff" strokeWidth="2.2" strokeLinecap="round" strokeLinejoin="round">
            <path d="M4.5 7.5h3l1.6-2.2h5.8L16.5 7.5h3A1.5 1.5 0 0 1 21 9v9a1.5 1.5 0 0 1-1.5 1.5h-15A1.5 1.5 0 0 1 3 18V9a1.5 1.5 0 0 1 1.5-1.5z" />
            <circle cx="12" cy="13.2" r="3.4" />
          </svg>
        </span>

        <input
          type="file"
          name="avatar"
          accept="image/*"
          disabled={pending}
          onChange={(e) => {
            const f = e.target.files?.[0];
            if (!f) return;
            // Aperçu immédiat : l'envoi puis le re-rendu serveur prennent une
            // seconde ou deux, on ne laisse pas l'ancienne photo à l'écran.
            setPreview(URL.createObjectURL(f));
            formRef.current?.requestSubmit();
          }}
          style={{ display: "none" }}
        />
      </label>

      {(state.error || state.ok) && (
        <div
          style={{
            position: "absolute",
            top: "100%",
            left: 0,
            marginTop: 5,
            width: 210,
            zIndex: 5,
            padding: "6px 9px",
            borderRadius: 9,
            background: state.error ? "#FDECEC" : "#E9F7EF",
            font: "500 11px/1.45 var(--font)",
            color: state.error ? "#D64545" : "#1F9D5B",
          }}
        >
          {state.error ?? state.ok}
        </div>
      )}
    </form>
  );
}
