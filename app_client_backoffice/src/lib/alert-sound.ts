"use client";

/**
 * Alerte SONORE des back-offices (nouvelle commande, encaissement…).
 *
 * En salle, l'écran du back-office n'est pas regardé en permanence : une
 * notification purement visuelle passe inaperçue. Le son est ce qui fait
 * réellement réagir.
 *
 * Le carillon est SYNTHÉTISÉ via l'API Web Audio plutôt que joué depuis un
 * fichier : aucun binaire à embarquer, aucun téléchargement, aucun risque de
 * 404, et un volume maîtrisé.
 *
 * ⚠️ Les navigateurs interdisent le son tant que l'utilisateur n'a pas
 * interagi avec la page (politique « autoplay »). Les échecs sont donc
 * silencieusement ignorés : dès le premier clic dans l'interface, le son
 * fonctionne.
 */

let audioContext: AudioContext | null = null;

/** Contexte audio partagé, créé à la première utilisation. */
function context(): AudioContext | null {
  if (typeof window === "undefined") return null;
  try {
    const Ctor =
      window.AudioContext ??
      (window as unknown as { webkitAudioContext?: typeof AudioContext }).webkitAudioContext;
    if (!Ctor) return null;
    audioContext = audioContext ?? new Ctor();
    // Le contexte démarre parfois « suspendu » (avant interaction).
    if (audioContext.state === "suspended") void audioContext.resume();
    return audioContext;
  } catch {
    return null;
  }
}

/** Une note douce (sinusoïdale) avec fondu — jamais de « clic » sec. */
function note(ctx: AudioContext, frequency: number, startAt: number, duration = 0.18) {
  const oscillator = ctx.createOscillator();
  const gain = ctx.createGain();

  oscillator.type = "sine";
  oscillator.frequency.value = frequency;

  // Enveloppe attaque/extinction : sans elle, l'oreille perçoit un claquement.
  gain.gain.setValueAtTime(0, startAt);
  gain.gain.linearRampToValueAtTime(0.18, startAt + 0.02);
  gain.gain.exponentialRampToValueAtTime(0.0001, startAt + duration);

  oscillator.connect(gain).connect(ctx.destination);
  oscillator.start(startAt);
  oscillator.stop(startAt + duration + 0.02);
}

/**
 * Carillon « nouvelle commande » : deux notes ascendantes, reconnaissable et
 * non agressif — il sonnera peut-être des dizaines de fois par service.
 */
export function playOrderChime() {
  const ctx = context();
  if (!ctx) return;
  const now = ctx.currentTime;
  note(ctx, 880, now); // La5
  note(ctx, 1318.5, now + 0.16); // Mi6
}

/** Bip discret pour les événements secondaires (paiement, mise à jour). */
export function playSoftBeep() {
  const ctx = context();
  if (!ctx) return;
  note(ctx, 660, ctx.currentTime, 0.12);
}
