package tn.guesto.serveur

import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

/**
 * Activité unique de l'App Serveur, plus le pont d'INSTALLATION DES MISES À JOUR.
 *
 * L'application n'est pas publiée sur le Play Store : elle télécharge elle-même
 * le nouvel APK depuis guesto-service.com, puis le remet à l'installateur
 * d'Android. Trois méthodes suffisent, exposées à Dart par un MethodChannel.
 *
 * ⚠️ AUCUNE INSTALLATION SILENCIEUSE N'EST POSSIBLE ici, et ce n'est pas une
 * limite qu'on peut contourner : seul un propriétaire d'appareil (MDM) ou une
 * application signée par le système en a le droit. Le serveur voit donc l'écran
 * d'installation d'Android et confirme — une fois par mise à jour. La seule
 * chose qu'on lui épargne, c'est d'aller chercher le fichier sur le site.
 */
class MainActivity : FlutterActivity() {

    private val canal = "tn.guesto.serveur/updates"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, canal).setMethodCallHandler {
            call, result ->
            when (call.method) {

                // L'utilisateur nous autorise-t-il à installer des applications ?
                // Depuis Android 8, cette permission se donne PAR APPLICATION, et
                // sans elle l'écran d'installation se referme aussitôt sans rien
                // dire — le serveur croirait la mise à jour cassée.
                "peutInstaller" -> {
                    val ok =
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                            packageManager.canRequestPackageInstalls()
                        } else {
                            true // avant Android 8, l'autorisation est globale
                        }
                    result.success(ok)
                }

                // Ouvre le réglage où cette autorisation se donne. On ne peut pas
                // la demander par une boîte de dialogue : Android impose le
                // passage par ses paramètres.
                "ouvrirReglageInstallation" -> {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                        startActivity(
                            Intent(
                                    Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                                    Uri.parse("package:$packageName"),
                                )
                                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        )
                    }
                    result.success(null)
                }

                // Remet l'APK téléchargé à l'installateur d'Android.
                "installer" -> {
                    val chemin = call.argument<String>("chemin")
                    if (chemin.isNullOrBlank()) {
                        result.error("chemin", "Chemin de l'APK manquant.", null)
                        return@setMethodCallHandler
                    }
                    val fichier = File(chemin)
                    if (!fichier.exists()) {
                        result.error("absent", "APK introuvable : $chemin", null)
                        return@setMethodCallHandler
                    }
                    try {
                        // Un `file://` est refusé depuis Android 7 (FileUriExposedException).
                        // Le FileProvider déclaré dans le manifeste donne à
                        // l'installateur un accès en lecture, et à ce fichier seul.
                        val uri =
                            FileProvider.getUriForFile(
                                this,
                                "$packageName.fileprovider",
                                fichier,
                            )
                        val intent =
                            Intent(Intent.ACTION_VIEW).apply {
                                setDataAndType(uri, "application/vnd.android.package-archive")
                                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            }
                        startActivity(intent)
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("installation", e.message, null)
                    }
                }

                else -> result.notImplemented()
            }
        }
    }
}
