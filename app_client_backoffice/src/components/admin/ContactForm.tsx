"use client";

import { useState } from "react";
import { colors } from "@/lib/theme";

const input: React.CSSProperties = {
  width: "100%",
  height: 48,
  border: "1px solid #E4DFDA",
  borderRadius: 13,
  padding: "0 14px",
  font: "500 14px var(--font)",
  color: "#1A1520",
  outline: "none",
  boxSizing: "border-box",
  background: "#fff",
};
const fieldLabel: React.CSSProperties = {
  display: "block",
  font: "600 12px var(--font)",
  color: "#1A1520",
  margin: "14px 0 7px",
};

const SUBJECTS = ["Question générale", "Problème technique", "Facturation", "Suggestion d'amélioration"];

/**
 * Formulaire de contact : compose un e-mail prérempli vers le support Guesto
 * (mailto) — le message part depuis la messagerie de l'owner, avec le
 * restaurant identifié dans l'objet.
 */
export default function ContactForm({
  supportEmail,
  restaurantName,
  ownerName,
}: {
  supportEmail: string;
  restaurantName: string;
  ownerName: string;
}) {
  const [subject, setSubject] = useState(SUBJECTS[0]);
  const [message, setMessage] = useState("");
  const [opened, setOpened] = useState(false);

  const send = () => {
    const mailSubject = `[Guesto] ${subject} — ${restaurantName}`;
    const body = `${message}\n\n—\n${ownerName}\nRestaurant : ${restaurantName}`;
    window.location.href = `mailto:${supportEmail}?subject=${encodeURIComponent(mailSubject)}&body=${encodeURIComponent(body)}`;
    setOpened(true);
  };

  return (
    <div>
      <label htmlFor="contact-subject" style={{ ...fieldLabel, margin: "0 0 7px" }}>Sujet</label>
      <select
        id="contact-subject"
        value={subject}
        onChange={(e) => setSubject(e.target.value)}
        style={{ ...input, appearance: "none" }}
      >
        {SUBJECTS.map((s) => (
          <option key={s} value={s}>{s}</option>
        ))}
      </select>

      <label htmlFor="contact-message" style={fieldLabel}>Votre message</label>
      <textarea
        id="contact-message"
        rows={6}
        value={message}
        onChange={(e) => setMessage(e.target.value)}
        placeholder="Décrivez votre question ou votre problème — plus il y a de détails (table, commande, heure), plus vite nous pourrons vous aider."
        style={{ ...input, height: "auto", padding: "12px 14px", resize: "vertical", fontFamily: "var(--font)" }}
      />

      <button
        type="button"
        onClick={send}
        disabled={!message.trim()}
        style={{
          width: "100%",
          height: 48,
          marginTop: 16,
          borderRadius: 13,
          border: "none",
          cursor: message.trim() ? "pointer" : "default",
          background: message.trim() ? colors.brand : "#E4DFDA",
          color: "#fff",
          font: "700 14px var(--font)",
          boxShadow: message.trim() ? "0 10px 22px rgba(244,104,46,.3)" : "none",
        }}
      >
        Envoyer par e-mail
      </button>

      {opened && (
        <div style={{ marginTop: 14, padding: "11px 14px", borderRadius: 12, background: "#E7F6EC", font: "500 12px/1.5 var(--font)", color: colors.success }}>
          Votre messagerie s&apos;est ouverte avec le message prérempli — il ne reste qu&apos;à l&apos;envoyer.
          Si rien ne s&apos;est ouvert, écrivez-nous directement à {supportEmail}.
        </div>
      )}
    </div>
  );
}
