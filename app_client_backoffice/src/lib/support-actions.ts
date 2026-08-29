"use server";

import { revalidatePath } from "next/cache";
import { createClient } from "@/lib/supabase/server";
import { getOwner } from "@/data/admin";
import { getAdminSession, getOwnerSession } from "@/lib/session";

/**
 * Chat interne ↔ ÉQUIPE GUESTO (table `support_messages`,
 * cf. supabase/support-chat.sql + support-chat-server.sql).
 *
 * Un fil vise SOIT un restaurant (owner ↔ Guesto, back-office → Contact),
 * SOIT un serveur (app Flutter → « Contacter Guesto »). L'équipe Guesto
 * répond sur tous les fils (superadmin → Messages). La RLS reste l'arbitre
 * final : ces actions ne font que nommer l'expéditeur.
 */

export type SupportMessage = {
  id: string;
  body: string;
  fromGuesto: boolean;
  /** ISO — mise en forme faite à l'affichage (fuseau du lecteur). */
  createdAt: string;
};

export type SupportState = { error?: string; ok?: string };

/** Table absente : le patch SQL n'a pas encore été exécuté. */
const isMissingTable = (e: { code?: string; message?: string } | null) =>
  !!e && (e.code === "42P01" || /support_messages/i.test(e.message ?? "") && /does not exist|not find/i.test(e.message ?? ""));

const SETUP_HINT =
  "Chat interne non activé — exécutez supabase/support-chat.sql dans Supabase, puis rechargez.";

/**
 * Fil d'un restaurant OU d'un serveur, du plus ancien au plus récent.
 * `serverId` prime : un appel ne vise jamais les deux à la fois.
 */
export async function getSupportThread(
  restaurantId: string,
  serverId?: string,
): Promise<{ error?: string; messages?: SupportMessage[] }> {
  if (!restaurantId && !serverId) return { error: "Fil introuvable." };
  const supabase = await createClient();
  const base = supabase
    .from("support_messages")
    .select("id, body, sender_role, created_at");
  const { data, error } = await (serverId
    ? base.eq("server_id", serverId)
    : base.eq("restaurant_id", restaurantId)
  )
    .order("created_at")
    .limit(200);

  if (error) return { error: isMissingTable(error) ? SETUP_HINT : error.message };

  return {
    messages: (data ?? []).map((m) => ({
      id: m.id as string,
      body: m.body as string,
      fromGuesto: m.sender_role === "admin",
      createdAt: m.created_at as string,
    })),
  };
}

/** Envoi par l'OWNER, sur le fil de son propre restaurant. */
export async function sendOwnerMessage(
  _prev: SupportState,
  formData: FormData,
): Promise<SupportState> {
  const body = String(formData.get("body") ?? "").trim();
  if (!body) return { error: "Écrivez un message avant d'envoyer." };
  if (body.length > 2000) return { error: "Message trop long (2000 caractères maximum)." };

  const session = await getOwnerSession();
  if (!session) return { error: "Session propriétaire expirée — reconnectez-vous." };

  const supabase = await createClient();
  const owner = await getOwner();
  const { error } = await supabase.from("support_messages").insert({
    restaurant_id: owner.restaurantId,
    sender_id: session.userId,
    sender_role: "owner",
    body,
  });
  if (error) return { error: isMissingTable(error) ? SETUP_HINT : error.message };

  revalidatePath("/admin/contact");
  return { ok: "Message envoyé à l'équipe Guesto." };
}

/**
 * Réponse de l'ÉQUIPE GUESTO — sur le fil d'un restaurant (`restaurantId`)
 * ou d'un serveur (`serverId`, patch support-chat-server.sql). Exactement
 * l'un des deux, la contrainte SQL le vérifie aussi.
 */
export async function sendAdminMessage(
  _prev: SupportState,
  formData: FormData,
): Promise<SupportState> {
  const restaurantId = String(formData.get("restaurantId") ?? "");
  const serverId = String(formData.get("serverId") ?? "");
  const body = String(formData.get("body") ?? "").trim();
  if (!restaurantId && !serverId) return { error: "Fil introuvable." };
  if (!body) return { error: "Écrivez un message avant d'envoyer." };
  if (body.length > 2000) return { error: "Message trop long (2000 caractères maximum)." };

  const session = await getAdminSession();
  if (!session) return { error: "Accès réservé à l'équipe Guesto." };

  const supabase = await createClient();
  const { error } = await supabase.from("support_messages").insert({
    restaurant_id: serverId ? null : restaurantId,
    server_id: serverId || null,
    sender_id: session.userId,
    sender_role: "admin",
    body,
  });
  if (error) return { error: isMissingTable(error) ? SETUP_HINT : error.message };

  revalidatePath("/superadmin/messages");
  return { ok: "Réponse envoyée." };
}
