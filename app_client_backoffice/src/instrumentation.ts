/**
 * Exécuté une fois au démarrage de chaque instance du serveur Next, avant la
 * première requête. Le module Node est chargé par `require` dans la branche
 * concernée — pattern documenté par Next : il évite que le bundle Edge, qui
 * compile lui aussi ce fichier, ne tente de résoudre une API Node.
 */
export function register() {
  if (process.env.NEXT_RUNTIME === "nodejs") {
    require("./instrumentation.node");
  }
}
