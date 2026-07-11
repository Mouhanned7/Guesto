import { cookies } from "next/headers";
import { SESSION_COOKIE, verifySessionToken, type Session } from "@/lib/auth";

/**
 * Read the current back-office session inside Server Components / layouts.
 * Returns null when there's no valid session — callers redirect to login.
 */
export async function getSession(): Promise<Session | null> {
  const store = await cookies();
  return verifySessionToken(store.get(SESSION_COOKIE)?.value);
}
