"use server";

import { revalidatePath } from "next/cache";
import { createClient } from "@/lib/supabase/server";

/**
 * Envoi d'un message dans le fil client ↔ restaurant.
 * Session anonyme créée au besoin (comme le panier/favoris). Le thread est
 * créé au premier message. RLS : le client n'écrit que dans son propre thread.
 */

const RESTAURANT_SLUG = process.env.NEXT_PUBLIC_RESTAURANT_SLUG ?? "le-petit-tunis";
const TABLE_LABEL = process.env.NEXT_PUBLIC_TABLE_LABEL ?? "T2";

const ANON_DISABLED_MSG =
  "Connexion impossible : activez « Anonymous sign-ins » dans Supabase " +
  "(Dashboard → Authentication → Sign In / Providers).";

export type SendResult = { threadId?: string; error?: string };

export async function sendMessage(body: string): Promise<SendResult> {
  const text = body.trim();
  if (!text) return { error: "Message vide." };

  const supabase = await createClient();

  // Session courante (anonyme si besoin).
  let {
    data: { user },
  } = await supabase.auth.getUser();
  if (!user) {
    const { data, error } = await supabase.auth.signInAnonymously();
    if (error || !data.user) {
      return { error: error?.message.includes("disabled") ? ANON_DISABLED_MSG : "Session impossible." };
    }
    user = data.user;
  }

  // Restaurant + table courants.
  const { data: restaurant } = await supabase
    .from("restaurants")
    .select("id")
    .eq("slug", RESTAURANT_SLUG)
    .single();
  if (!restaurant) return { error: `Restaurant « ${RESTAURANT_SLUG} » introuvable.` };

  const { data: table } = await supabase
    .from("tables")
    .select("id")
    .eq("restaurant_id", restaurant.id)
    .eq("label", TABLE_LABEL)
    .maybeSingle();

  // Thread existant, sinon on le crée (id généré côté serveur : la policy SELECT
  // ne verrait pas la ligne juste insérée via RETURNING — cf. addToCart).
  const { data: existing } = await supabase
    .from("chat_threads")
    .select("id")
    .eq("client_id", user.id)
    .eq("restaurant_id", restaurant.id)
    .order("created_at", { ascending: false })
    .limit(1)
    .maybeSingle();

  let threadId = existing?.id as string | undefined;
  if (!threadId) {
    // Serveur assigné à la table → le fil lui est adressé (RLS le laisse répondre).
    let serverId: string | null = null;
    if (table?.id) {
      const { data: srv } = await supabase.rpc("assigned_server", { p_table: table.id });
      const s = srv as { id?: string } | null;
      serverId = s?.id ?? null;
    }

    threadId = crypto.randomUUID();
    const { error } = await supabase.from("chat_threads").insert({
      id: threadId,
      restaurant_id: restaurant.id,
      table_id: table?.id ?? null,
      client_id: user.id,
      server_id: serverId,
    });
    if (error) return { error: error.message };
  }

  const { error } = await supabase
    .from("chat_messages")
    .insert({ thread_id: threadId, sender_id: user.id, body: text });
  if (error) return { error: error.message };

  revalidatePath("/messages");
  return { threadId };
}
