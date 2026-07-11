/**
 * Top safe-area spacer. The fake iOS status bar (time + signal/wifi/battery) has
 * been removed for the real mobile web app — on a device the OS draws the real
 * one; here we just reserve the safe-area inset. Props are accepted but unused so
 * existing call sites keep working.
 */
export default function StatusBar(_props?: { time?: string; color?: string }) {
  return (
    <div
      aria-hidden
      style={{ height: "max(env(safe-area-inset-top, 0px), 14px)", flex: "0 0 auto" }}
    />
  );
}
