package tn.guesto.serveur

import android.app.Application
import android.app.NotificationChannel
import android.app.NotificationManager
import android.media.AudioAttributes
import android.net.Uri
import android.os.Build

/**
 * Déclaration des CANAUX DE NOTIFICATION Android.
 *
 * ── Pourquoi ce fichier existe ──────────────────────────────────────────────
 * Les jingles de `lib/data/notification_sounds.dart` sont joués par
 * l'application elle-même : ils n'existent que si elle tourne au premier plan.
 * Téléphone en poche, écran éteint, app fermée — c'est-à-dire la situation
 * NORMALE d'un serveur en salle — la commande arrivait avec le bip système du
 * téléphone, indiscernable d'un SMS.
 *
 * Depuis Android 8, le son d'une notification affichée par le système
 * n'appartient plus au message : il appartient au CANAL. C'est donc ici, côté
 * natif, que les sons de Guesto doivent être déclarés pour s'entendre app
 * fermée. L'Edge Function `push-notification` choisit ensuite le canal
 * (`existing_android_channel_id`) d'après le titre de la notification.
 *
 * Créés dans `Application.onCreate` et non dans l'activité : la réception d'un
 * push démarre le processus SANS ouvrir d'écran. Si les canaux n'étaient créés
 * qu'à l'ouverture de l'app, la toute première notification après une
 * installation retomberait sur le canal par défaut.
 *
 * ── ⚠️ UN CANAL EST IMMUABLE ────────────────────────────────────────────────
 * Une fois créé, ni son son ni son importance ne peuvent être modifiés par le
 * code : Android ignore silencieusement toute redéfinition (c'est l'utilisateur
 * qui est maître de ses canaux). Pour CHANGER un son, il faut un NOUVEL
 * identifiant — d'où le suffixe `_v1`. Incrémentez-le des deux côtés (ici et
 * dans l'Edge Function), sans quoi le changement ne sera visible que sur les
 * téléphones qui réinstallent l'application.
 */
class GuestoApplication : Application() {
    companion object {
        // Les identifiants sont un CONTRAT avec l'Edge Function
        // `supabase/functions/push-notification/index.ts` : ils y sont recopiés.
        const val CANAL_COMMANDE = "guesto_commande_v1"
        const val CANAL_PRET = "guesto_pret_v1"
        const val CANAL_PAIEMENT = "guesto_paiement_v1"
        const val CANAL_MESSAGE = "guesto_message_v1"
        const val CANAL_STATUT = "guesto_statut_v1"
        const val CANAL_INFO = "guesto_info_v1"
    }

    override fun onCreate() {
        super.onCreate()
        creerCanaux()
    }

    private fun creerCanaux() {
        // Avant Android 8, le son voyage avec la notification : rien à déclarer.
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val manager = getSystemService(NotificationManager::class.java) ?: return

        // Le son sort par le canal NOTIFICATION : il suit le volume « sonnerie
        // et notifications » du téléphone, et perce le mode silencieux prioritaire
        // comme un appel — pas par le canal média, qui serait coupé par une
        // musique d'ambiance.
        val audio = AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_NOTIFICATION)
            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
            .build()

        // IMPORTANCE_HIGH = bandeau qui s'affiche par-dessus l'écran en cours,
        // réservé à ce qui demande un geste immédiat en salle.
        // IMPORTANCE_DEFAULT = son, mais pas d'interruption visuelle : un
        // avancement de commande n'a pas à couvrir l'écran de saisie.
        val canaux = listOf(
            Canal(
                CANAL_COMMANDE,
                "Commande à confirmer",
                "Une commande vient d'être envoyée depuis une table.",
                R.raw.commande_a_confirmer,
                NotificationManager.IMPORTANCE_HIGH,
            ),
            Canal(
                CANAL_PRET,
                "Commande prête",
                "Un plat attend d'être porté en salle.",
                R.raw.pret,
                NotificationManager.IMPORTANCE_HIGH,
            ),
            Canal(
                CANAL_PAIEMENT,
                "Demande d'encaissement",
                "Une table demande l'addition.",
                R.raw.appel_paiement,
                NotificationManager.IMPORTANCE_HIGH,
            ),
            Canal(
                CANAL_MESSAGE,
                "Message d'un client",
                "Un convive écrit depuis sa table.",
                R.raw.message,
                NotificationManager.IMPORTANCE_HIGH,
            ),
            Canal(
                CANAL_STATUT,
                "Avancement des commandes",
                "Passage en cuisine et autres changements d'étape.",
                R.raw.statut_commande,
                NotificationManager.IMPORTANCE_DEFAULT,
            ),
            Canal(
                CANAL_INFO,
                "Informations",
                "Invitations d'équipe, vérification d'identité, annonces.",
                R.raw.message,
                NotificationManager.IMPORTANCE_DEFAULT,
            ),
        )

        for (c in canaux) {
            val canal = NotificationChannel(c.id, c.nom, c.importance).apply {
                description = c.description
                setSound(
                    Uri.parse("android.resource://$packageName/${c.son}"),
                    audio,
                )
                enableVibration(true)
                // Visible sur l'écran verrouillé : le téléphone posé sur la
                // caisse doit dire ce qui arrive sans être déverrouillé.
                lockscreenVisibility = android.app.Notification.VISIBILITY_PUBLIC
            }
            manager.createNotificationChannel(canal)
        }
    }

    private data class Canal(
        val id: String,
        val nom: String,
        val description: String,
        val son: Int,
        val importance: Int,
    )
}
