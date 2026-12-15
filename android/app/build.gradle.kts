import java.util.Properties

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Optionale Release-Signierung, entweder über Umgebungsvariablen (CI:
// CHAKOTAY_KEYSTORE_FILE, CHAKOTAY_KEYSTORE_PASSWORD, CHAKOTAY_KEY_ALIAS,
// CHAKOTAY_KEY_PASSWORD) oder über android/key.properties (lokal, nicht im
// Repository; UTF-8) mit storeFile, storePassword, keyAlias, keyPassword.
// Fehlt beides, wird mit dem Debug-Schlüssel signiert (nur für Tests).
val keystoreProperties = Properties().apply {
    val file = rootProject.file("key.properties")
    if (file.exists()) file.reader(Charsets.UTF_8).use { load(it) }
}

fun signingValue(property: String, env: String): String? =
    System.getenv(env)?.takeIf { it.isNotEmpty() }
        ?: keystoreProperties.getProperty(property)?.takeIf { it.isNotEmpty() }

val releaseStoreFile = signingValue("storeFile", "CHAKOTAY_KEYSTORE_FILE")
val releaseStorePassword = signingValue("storePassword", "CHAKOTAY_KEYSTORE_PASSWORD")
val releaseKeyAlias = signingValue("keyAlias", "CHAKOTAY_KEY_ALIAS")
val releaseKeyPassword = signingValue("keyPassword", "CHAKOTAY_KEY_PASSWORD") ?: releaseStorePassword
val hasReleaseKey = releaseStoreFile != null && releaseStorePassword != null && releaseKeyAlias != null

android {
    namespace = "family.roesner.chakotay"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    defaultConfig {
        applicationId = "family.roesner.chakotay"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (hasReleaseKey) {
            create("release") {
                storeFile = file(releaseStoreFile!!)
                storePassword = releaseStorePassword
                keyAlias = releaseKeyAlias
                keyPassword = releaseKeyPassword
            }
        }
    }

    buildTypes {
        release {
            signingConfig = if (hasReleaseKey) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }
        }
    }
}

flutter {
    source = "../.."
}
