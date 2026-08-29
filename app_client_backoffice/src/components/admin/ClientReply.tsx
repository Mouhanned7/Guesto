"use client";

import { useRef } from "react";
import { replyToClient } from "@/lib/admin-actions";
import { colors } from "@/lib/theme";
import SubmitButton from "@/components/ui/SubmitButton";

/**
 * Champ de réponse de la direction dans un fil client.
 *
 * Le formulaire se vide APRÈS l'envoi (`ref.reset()`) : sans ça, le texte
 * restait dans le champ et on le renvoyait deux fois d'un double-clic — ce
 * qui, dans une conversation, se voit tout de suite.
 */
export default function ClientReply({ threadId }: { threadId: string }) {
  const form = useRef<HTMLFormElement>(null);

  return (
    <form
      ref={form}
      action={async (fd: FormData) => {
        await replyToClient(fd);
        form.current?.reset();
      }}
      style={{ display: "flex", gap: 10, marginTop: 12, alignItems: "flex-end" }}
    >
      <input type="hidden" name="threadId" value={threadId} />
      <textarea
        name="body"
        required
        rows={2}
        maxLength={2000}
        placeholder="Répondre au client…"
        style={{ flex: 1, minHeight: 46, borderRadius: 13, border: "1px solid #E4DFDA", padding: "11px 13px", font: "500 13px/1.5 var(--font)", fontFamily: "var(--font)", color: "#1A1520", background: "#fff", outline: "none", resize: "vertical", boxSizing: "border-box" }}
      />
      <SubmitButton
        pendingLabel="Envoi…"
        style={{ flex: "none", height: 46, padding: "0 20px", borderRadius: 13, border: "none", background: colors.brand, color: "#fff", font: "700 13px var(--font)" }}
      >
        Envoyer
      </SubmitButton>
    </form>
  );
}
