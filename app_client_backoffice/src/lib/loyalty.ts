/**
 * Niveau de fidélité calculé à partir du solde de points réel.
 * 1 point = 0,01 TND. Paliers configurables (pas de champ "niveau" en base :
 * il se déduit du solde, source de vérité unique).
 */

export interface LoyaltyTier {
  name: string;
  progressPct: number; // 0..100 vers le palier suivant
  toNext: number; // points restants avant le palier suivant (0 si max)
  nextName: string | null;
}

const TIERS = [
  { name: "Bronze", min: 0 },
  { name: "Argent", min: 500 },
  { name: "Or", min: 1500 },
  { name: "Platine", min: 3000 },
] as const;

export function loyaltyTier(points: number): LoyaltyTier {
  let idx = 0;
  for (let i = 0; i < TIERS.length; i++) {
    if (points >= TIERS[i].min) idx = i;
  }
  const current = TIERS[idx];
  const next = TIERS[idx + 1] ?? null;

  if (!next) {
    return { name: current.name, progressPct: 100, toNext: 0, nextName: null };
  }

  const span = next.min - current.min;
  const done = points - current.min;
  const progressPct = Math.max(0, Math.min(100, Math.round((done / span) * 100)));
  return { name: current.name, progressPct, toNext: next.min - points, nextName: next.name };
}
