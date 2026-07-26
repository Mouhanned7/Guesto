"use client";

import { useRef, useState, useTransition } from "react";
import { useRouter } from "next/navigation";
import { colors } from "@/lib/theme";
import { updateClientProfile } from "@/lib/client-auth-actions";
import { downscaleImage } from "@/lib/image-utils";
import { useToast } from "@/components/ui/Toast";

/**
 * Bloc identité du profil : photo et nom modifiables « au tap ».
 * - Tap sur la photo → sélection d'un fichier (aperçu immédiat).
 * - Tap sur le nom → champ éditable.
 * Un bouton « Enregistrer » apparaît dès qu'il y a un changement.
 */

export default function ProfileIdentity({
  name,
  email,
  avatar,
}: {
  name: string;
  email: string;
  avatar: string;
}) {
  const router = useRouter();
  const toast = useToast();
  const fileRef = useRef<HTMLInputElement>(null);
  const [editingName, setEditingName] = useState(false);
  const [nameValue, setNameValue] = useState(name);
  const [file, setFile] = useState<File | null>(null);
  const [preview, setPreview] = useState<string | null>(null);
  const [pending, start] = useTransition();

  const dirty = file !== null || nameValue.trim() !== name;

  const onPick = async (e: React.ChangeEvent<HTMLInputElement>) => {
    const f = e.target.files?.[0];
    if (!f) return;
    // Les photos de téléphone font plusieurs Mo : on réduit à 512px côté
    // client avant l'envoi (un avatar n'a pas besoin de plus) — l'upload
    // reste sous la limite des Server Actions et rapide même en 4G.
    const small = await downscaleImage(f, { maxSide: 512 });
    setFile(small);
    setPreview(URL.createObjectURL(small));
  };

  const save = () => {
    if (!dirty || pending) return;
    const fd = new FormData();
    if (nameValue.trim() && nameValue.trim() !== name) fd.set("full_name", nameValue.trim());
    if (file) fd.set("avatar", file);
    start(async () => {
      const res = await updateClientProfile(fd);
      if (res.error) {
        toast(res.error);
      } else {
        setFile(null);
        setPreview(null);
        setEditingName(false);
        toast("Profil mis à jour");
        router.refresh();
      }
    });
  };

  return (
    <div style={{ textAlign: "center", padding: "20px 24px 0" }}>
      <input ref={fileRef} type="file" accept="image/*" onChange={onPick} style={{ display: "none" }} />

      {/* photo — tap pour changer */}
      <button
        type="button"
        onClick={() => fileRef.current?.click()}
        aria-label="Changer la photo"
        style={{ position: "relative", width: 96, height: 96, borderRadius: "50%", margin: "0 auto", padding: 0, display: "block", background: "none" }}
      >
        <span style={{ display: "block", width: 96, height: 96, borderRadius: "50%", overflow: "hidden", boxShadow: "0 0 0 4px #fff, 0 10px 24px rgba(0,0,0,.15)" }}>
          {/* eslint-disable-next-line @next/next/no-img-element */}
          <img src={preview ?? avatar} alt={nameValue} style={{ width: "100%", height: "100%", objectFit: "cover" }} />
        </span>
        <span style={{ position: "absolute", right: -2, bottom: -2, width: 30, height: 30, borderRadius: "50%", background: colors.brand, border: "3px solid #fff", display: "flex", alignItems: "center", justifyContent: "center" }}>
          <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="#fff" strokeWidth="2.2" strokeLinecap="round" strokeLinejoin="round">
            <path d="M12 20h9" />
            <path d="M16.5 3.5a2.1 2.1 0 0 1 3 3L7 19l-4 1 1-4Z" />
          </svg>
        </span>
      </button>

      {/* nom — tap pour éditer */}
      {editingName ? (
        <input
          value={nameValue}
          autoFocus
          onChange={(e) => setNameValue(e.target.value)}
          onBlur={() => setEditingName(false)}
          style={{ marginTop: 14, textAlign: "center", font: "700 20px var(--font)", color: colors.ink, border: "none", borderBottom: `2px solid ${colors.brand}`, outline: "none", background: "transparent", maxWidth: 240 }}
        />
      ) : (
        <button
          type="button"
          onClick={() => setEditingName(true)}
          style={{ marginTop: 14, display: "inline-flex", alignItems: "center", gap: 7, background: "none", font: "700 20px var(--font)", color: colors.ink }}
        >
          {nameValue}
          <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke={colors.inkMute} strokeWidth="2" strokeLinecap="round" strokeLinejoin="round">
            <path d="M12 20h9" />
            <path d="M16.5 3.5a2.1 2.1 0 0 1 3 3L7 19l-4 1 1-4Z" />
          </svg>
        </button>
      )}

      <div style={{ font: "400 13px var(--font)", color: colors.inkMute, marginTop: 2 }}>{email || "Aucune adresse email"}</div>

      {dirty && (
        <button
          type="button"
          onClick={save}
          disabled={pending}
          style={{ marginTop: 14, height: 40, padding: "0 26px", border: "none", borderRadius: 22, background: colors.brand, color: "#fff", font: "700 13px var(--font)", boxShadow: "0 8px 18px color-mix(in srgb, var(--brand, #F4682E) 32%, transparent)", opacity: pending ? 0.7 : 1 }}
        >
          {pending ? "Enregistrement…" : "Enregistrer"}
        </button>
      )}
    </div>
  );
}
