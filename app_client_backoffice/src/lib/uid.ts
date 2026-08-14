/**
 * Identifiant unique utilisable DANS LE NAVIGATEUR, partout.
 *
 * `crypto.randomUUID()` n'existe que dans un « contexte sécurisé » : HTTPS ou
 * localhost. Ouverte depuis un téléphone sur l'IP du réseau local
 * (http://192.168.x.x — la façon normale de tester l'app en salle), la
 * fonction est simplement absente et l'appel lève
 * « crypto.randomUUID is not a function ».
 *
 * Ces identifiants ne servent qu'à distinguer des éléments d'une liste en
 * attendant la réponse du serveur : aucune exigence cryptographique. On prend
 * donc ce que le navigateur propose, du plus fiable au plus rustique.
 */
export function uid(): string {
  const c = globalThis.crypto as Crypto | undefined;

  if (typeof c?.randomUUID === "function") return c.randomUUID();

  if (typeof c?.getRandomValues === "function") {
    const bytes = c.getRandomValues(new Uint8Array(16));
    return Array.from(bytes, (b) => b.toString(16).padStart(2, "0")).join("");
  }

  return `${Date.now().toString(36)}-${Math.random().toString(36).slice(2, 10)}`;
}
