import java.util.Properties

plugins {
    id("com.android.application")
    // builtInKotlin=false → le projet applique lui-même le plugin Kotlin.
    id("org.jetbrains.kotlin.android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "tn.guesto.serveur"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // Identifiant unique de l'App Serveur Guesto. C'est CE nom qu'il faut
        // déclarer dans Firebase (FCM) et sur le Play Store — le changer plus
        // tard obligerait à refaire ces enregistrements.
        applicationId = "tn.guesto.serveur"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    // ---- SIGNATURE DE RELEASE ---------------------------------------------
    //
    // Android n'accepte une mise à jour que si le nouvel APK porte EXACTEMENT
    // la même signature que l'installation en place. La clé de release est donc
    // le bien le plus précieux du projet : la perdre oblige chaque serveur à
    // désinstaller l'application — et à perdre sa session — pour repasser sur
    // une nouvelle clé.
    //
    // Elle ne vit PAS dans le dépôt. `android/key.properties` (ignoré par Git)
    // dit où trouver le fichier .jks et avec quels mots de passe l'ouvrir. Voir
    // android/key.properties.exemple.
    signingConfigs {
        create("release") {
            val props = Properties()
            val fichier = rootProject.file("key.properties")
            if (fichier.exists()) {
                fichier.inputStream().use { props.load(it) }
                val chemin = props.getProperty("storeFile")
                if (chemin != null) {
                    storeFile = rootProject.file(chemin)
                    storePassword = props.getProperty("storePassword")
                    keyAlias = props.getProperty("keyAlias")
                    keyPassword = props.getProperty("keyPassword")
                }
            }
        }
    }

    buildTypes {
        release {
            // Repli sur la clé de DEBUG tant que le keystore n'est pas créé :
            // sans lui, `flutter build apk` échouerait, et un build qui ne part
            // pas est pire qu'un build mal signé pendant la mise en place.
            //
            // ⚠️ Un APK signé en debug NE PEUT PAS être mis à jour par un APK
            // signé en release : les serveurs devront désinstaller une dernière
            // fois lors du passage à la vraie clé. Faites-le une bonne fois,
            // tant que le parc est petit.
            val release = signingConfigs.getByName("release")
            if (release.storeFile != null) {
                signingConfig = release
            } else {
                logger.warn(
                    "⚠️  Guesto : android/key.properties absent — APK signé avec la clé de " +
                        "DEBUG. Cet APK ne pourra pas être mis à jour par une version signée " +
                        "correctement. Voir android/key.properties.exemple."
                )
                signingConfig = signingConfigs.getByName("debug")
            }
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}
