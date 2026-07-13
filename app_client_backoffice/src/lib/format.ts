/** Montants en dinar tunisien — ex. "18,5 DT". */
export const price = (value: number): string =>
  `${value.toLocaleString("fr-FR", { minimumFractionDigits: 0, maximumFractionDigits: 3 })} DT`;

export const rating = (value: number): string => value.toFixed(1);

export const points = (value: number): string =>
  value.toLocaleString("fr-FR");

/** Temps relatif en français : "à l'instant", "il y a 5 min", "il y a 2 j"… */
export function timeAgo(date: string | Date): string {
  const then = typeof date === "string" ? new Date(date) : date;
  const seconds = Math.max(0, Math.floor((Date.now() - then.getTime()) / 1000));
  if (seconds < 60) return "à l'instant";
  const minutes = Math.floor(seconds / 60);
  if (minutes < 60) return `il y a ${minutes} min`;
  const hours = Math.floor(minutes / 60);
  if (hours < 24) return `il y a ${hours} h`;
  const days = Math.floor(hours / 24);
  if (days < 30) return `il y a ${days} j`;
  const months = Math.floor(days / 30);
  if (months < 12) return `il y a ${months} mois`;
  return `il y a ${Math.floor(months / 12)} an${months >= 24 ? "s" : ""}`;
}

/** Heure locale "10:38" pour l'affichage des commandes. */
export const timeOfDay = (date: string | Date): string =>
  (typeof date === "string" ? new Date(date) : date).toLocaleTimeString("fr-FR", {
    hour: "2-digit",
    minute: "2-digit",
  });
