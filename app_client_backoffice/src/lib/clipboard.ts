"use client";

/**
 * Copie dans le presse-papiers avec repli pour les origines non sécurisées.
 *
 * `navigator.clipboard` n'existe qu'en HTTPS ou sur localhost ; en accès LAN
 * (http://192.168.x.x — cas courant pendant les démos) le bouton « Copier »
 * échouerait silencieusement. Le repli `execCommand("copy")`, déprécié mais
 * universellement supporté, couvre ce cas.
 */
export async function copyText(value: string): Promise<boolean> {
  if (typeof navigator !== "undefined" && navigator.clipboard && window.isSecureContext) {
    try {
      await navigator.clipboard.writeText(value);
      return true;
    } catch {
      // Permission refusée : on tente quand même le repli ci-dessous.
    }
  }
  try {
    const ta = document.createElement("textarea");
    ta.value = value;
    ta.setAttribute("readonly", "");
    ta.style.position = "fixed";
    ta.style.opacity = "0";
    document.body.appendChild(ta);
    ta.select();
    const ok = document.execCommand("copy");
    document.body.removeChild(ta);
    return ok;
  } catch {
    return false;
  }
}
