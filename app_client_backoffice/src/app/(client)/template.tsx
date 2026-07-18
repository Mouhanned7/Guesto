"use client";

/**
 * Re-mounts on every client navigation, so each screen plays a short
 * enter animation → smooth transitions between pages.
 */
export default function ClientTemplate({
  children,
}: {
  children: React.ReactNode;
}) {
  return <div className="pageEnter">{children}</div>;
}
