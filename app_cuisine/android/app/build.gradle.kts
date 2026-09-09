import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "tn.guesto.app_cuisine"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "tn.guesto.app_cuisine"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    // ---- SIGNATURE DE RELEASE ---------------------------------------------
    //
    // MÊME clé que l'App Serveur : ce sont deux applications distinctes
    // (`applicationId` différents), mais un seul secret à garder et à
    // sauvegarder. Android n'accepte une mise à jour que si la signature est
    // identique à celle de l'installation en place.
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
            // Repli sur la clé de DEBUG tant que le keystore n'est pas
            // référencé : un build qui ne part pas est pire qu'un build mal
            // signé pendant la mise en place.
            val release = signingConfigs.getByName("release")
            if (release.storeFile != null) {
                signingConfig = release
            } else {
                logger.warn(
                    "⚠️  Guesto Cuisine : android/key.properties absent — APK signé avec la " +
                        "clé de DEBUG. Il ne pourra pas être mis à jour par une version signée."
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
