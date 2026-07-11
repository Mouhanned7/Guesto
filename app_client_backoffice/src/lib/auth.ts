import crypto from "node:crypto";

/**
 * Auth primitives for the back-office (owner) space.
 *
 * This is a self-contained, cookie-session gate for the static demo — no
 * external identity provider yet. When Supabase Auth is wired in, replace
 * `verifyCredentials` / the token helpers with Supabase sessions and keep the
 * same cookie name so the proxy gate keeps working.
 *
 * Kept free of `next/*` imports so it can be imported from both `proxy.ts`
 * (runs before render) and Server Functions.
 */

export const SESSION_COOKIE = "guesto_admin_session";
export const SESSION_MAX_AGE = 60 * 60 * 24 * 7; // 7 days, in seconds

const SECRET = process.env.ADMIN_SESSION_SECRET ?? "guesto-dev-secret-change-in-prod";

// Demo owner account (override with env in real deployments).
const DEMO_EMAIL = (process.env.ADMIN_EMAIL ?? "karim@lecanari.com").trim().toLowerCase();
const DEMO_PASSWORD = process.env.ADMIN_PASSWORD ?? "guesto2026";

/** Credentials shown on the login screen so the demo is usable out of the box. */
export const DEMO_HINT = { email: "karim@lecanari.com", password: "guesto2026" };

export type Session = { sub: string; iat: number; exp: number };

export function verifyCredentials(email: string, password: string): boolean {
  const normalized = email.trim().toLowerCase();
  // Constant-ish comparison; fine for a single demo account.
  return normalized === DEMO_EMAIL && password === DEMO_PASSWORD;
}

function sign(data: string): string {
  return crypto.createHmac("sha256", SECRET).update(data).digest("base64url");
}

/** Create a signed, self-expiring session token: `<payload>.<hmac>`. */
export function createSessionToken(email: string): string {
  const now = Date.now();
  const payload: Session = { sub: email, iat: now, exp: now + SESSION_MAX_AGE * 1000 };
  const body = Buffer.from(JSON.stringify(payload)).toString("base64url");
  return `${body}.${sign(body)}`;
}

/** Verify signature + expiry. Returns the session payload, or null if invalid. */
export function verifySessionToken(token: string | undefined | null): Session | null {
  if (!token) return null;
  const [body, sig] = token.split(".");
  if (!body || !sig) return null;

  const expected = sign(body);
  const a = Buffer.from(sig);
  const b = Buffer.from(expected);
  if (a.length !== b.length || !crypto.timingSafeEqual(a, b)) return null;

  try {
    const payload = JSON.parse(Buffer.from(body, "base64url").toString()) as Session;
    if (typeof payload.exp !== "number" || Date.now() > payload.exp) return null;
    return payload;
  } catch {
    return null;
  }
}
