import { NextResponse } from "next/server";
import type { NextRequest } from "next/server";
import { SESSION_COOKIE, verifySessionToken } from "@/lib/auth";

/**
 * Route gate for the back-office. Runs before render (Next 16 renamed
 * `middleware` → `proxy`, Node.js runtime by default).
 *
 * - Unauthenticated + protected `/admin/*`  → redirect to `/admin/login`
 * - Authenticated + `/admin/login`          → redirect to `/admin`
 *
 * The panel layout re-checks the session as defense-in-depth, per the Next.js
 * guidance that a proxy matcher alone shouldn't be the only guard.
 */
export const config = {
  matcher: ["/admin", "/admin/:path*"],
};

export function proxy(request: NextRequest): NextResponse {
  const { pathname } = request.nextUrl;
  const authed = !!verifySessionToken(request.cookies.get(SESSION_COOKIE)?.value);
  const isLoginRoute = pathname === "/admin/login";

  if (isLoginRoute) {
    return authed
      ? NextResponse.redirect(new URL("/admin", request.url))
      : NextResponse.next();
  }

  if (!authed) {
    return NextResponse.redirect(new URL("/admin/login", request.url));
  }

  return NextResponse.next();
}
