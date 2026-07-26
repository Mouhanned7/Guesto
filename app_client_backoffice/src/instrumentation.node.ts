import dns from "node:dns";

/**
 * Depuis Node 18, la résolution DNS suit l'ordre renvoyé par l'OS (`verbatim`)
 * au lieu de privilégier l'IPv4. Sur un réseau sans IPv6 routable, les appels
 * vers Supabase partent alors sur une adresse AAAA injoignable et attendent le
 * timeout avant de retomber sur l'IPv4 — le menu et le back-office mettent des
 * secondes à répondre, voire échouent.
 *
 * L'équivalent en ligne de commande est `NODE_OPTIONS=--dns-result-order=ipv4first`,
 * mais cette syntaxe d'affectation est propre aux shells POSIX : sous Windows,
 * npm exécute les scripts via cmd.exe, qui la rejette. Le régler ici fonctionne
 * sur les trois OS, en dev comme en production.
 *
 * Fichier séparé de `instrumentation.ts` : ce dernier est compilé pour les deux
 * runtimes, et un `node:dns` visible à l'analyse statique y déclenche un
 * avertissement de build côté Edge — même derrière une garde `NEXT_RUNTIME`.
 */
dns.setDefaultResultOrder("ipv4first");
