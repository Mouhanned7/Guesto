"use server";

import { revalidatePath } from "next/cache";
import { createClient } from "@/lib/supabase/server";
import { scannedRestaurantSlug, scannedTableLabel } from "@/lib/scan-context";

/**
 * Envoi d'un message dans le fil client ↔ restaurant.
 * Session anonyme créée au besoin (comme le panier/favoris). Le thread est
 * créé au premier message. RLS : le client n'écrit que dans son propre thread.
 */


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
    .eq("slug", (await scannedRestaurantSlug()))
    .single();
  if (!restaurant) return { error: `Restaurant « ${(await scannedRestaurantSlug())} » introuvable.` };

  const { data: table } = await supabase
    .from("tables")
    .select("id")
    .eq("restaurant_id", restaurant.id)
    .eq("label", (await scannedTableLabel()))
    .maybeSingle();

  // Thread existant, sinon on le crée (id généré côté serveur : la policy SELECT
  // ne verrait pas la ligne juste insérée via RETURNING — cf. addToCart).
  //
  // Le fil est cherché SUR LA TABLE COURANTE. Sans ce filtre, un client revenu
  // dans le restaurant écrivait dans le fil d'une visite précédente, attribué
  // au serveur d'une AUTRE table : le message partait bien, mais il arrivait
  // chez quelqu'un qui n'était pas en salle.
  let query = supabase
    .from("chat_threads")
    .select("id")
    .eq("client_id", user.id)
    .eq("restaurant_id", restaurant.id);
  query = table?.id ? query.eq("table_id", table.id) : query.is("table_id", null);
  const { data: existing } = await query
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
