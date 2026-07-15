/**
 * The iOS home-indicator pill is not shown in the mobile web app.
 * Kept as a no-op so existing call sites keep working.
 */
export default function HomeIndicator(_props?: { color?: string }) {
  return null;
}
