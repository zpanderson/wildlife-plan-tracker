plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Release signing (S02-20, O2). The owner's release key is never in the
// repository: CI decodes it from GitHub Actions secrets into a temporary file
// and passes these four environment variables to release-tag builds only.
// With none set, release builds have no signing config (and never the debug
// key). With some but not all set, the build stops and names the missing ones.
val releaseSigningVariables = listOf(
    "WPT_RELEASE_KEYSTORE", // path of the keystore file
    "WPT_RELEASE_KEYSTORE_PASSWORD",
    "WPT_RELEASE_KEY_ALIAS",
    "WPT_RELEASE_KEY_PASSWORD",
)
val releaseSigning: Map<String, String> = releaseSigningVariables
    .mapNotNull { name -> System.getenv(name)?.takeIf { it.isNotEmpty() }?.let { name to it } }
    .toMap()
val missingReleaseSigning = releaseSigningVariables.filter { it !in releaseSigning }
if (releaseSigning.isNotEmpty() && missingReleaseSigning.isNotEmpty()) {
    throw GradleException(
        "Release signing needs all four of ${releaseSigningVariables.joinToString()}. " +
            "Missing or empty: ${missingReleaseSigning.joinToString()}.",
    )
}
val hasReleaseSigning = missingReleaseSigning.isEmpty()

android {
    namespace = "com.wildlifeplantracker.app"
    // flutter_local_notifications 23 (S03-5) needs compileSdk 37 at least;
    // Flutter's default is lower. Never below Flutter's own.
    compileSdk = maxOf(flutter.compileSdkVersion, 37)
    ndkVersion = flutter.ndkVersion

    compileOptions {
        // flutter_local_notifications schedules with java.time, which
        // Android before 8.0 (API 26) lacks: desugaring supplies it on
        // minSdk 24 (the plugin's Android setup).
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // Final application ID (O1, the owner's decision on 2026-11-30). It
        // never changes: Android treats a different ID as a different app.
        applicationId = "com.wildlifeplantracker.app"
        minSdk = 24
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        // Launcher label, read by AndroidManifest.xml as ${appLabel}.
        manifestPlaceholders["appLabel"] = "Wildlife Plan Tracker"
    }

    signingConfigs {
        // Debug-only key committed to the repository (app/android/keystores/debug.keystore),
        // so debug APKs built on any machine or in CI share one signature and install over
        // each other without wiping data. Never use it for release builds.
        getByName("debug") {
            storeFile = rootProject.file("keystores/debug.keystore")
            storePassword = "android"
            keyAlias = "androiddebugkey"
            keyPassword = "android"
        }
        if (hasReleaseSigning) {
            create("release") {
                storeFile = file(releaseSigning.getValue("WPT_RELEASE_KEYSTORE"))
                storePassword = releaseSigning.getValue("WPT_RELEASE_KEYSTORE_PASSWORD")
                keyAlias = releaseSigning.getValue("WPT_RELEASE_KEY_ALIAS")
                keyPassword = releaseSigning.getValue("WPT_RELEASE_KEY_PASSWORD")
            }
        }
    }

    buildTypes {
        debug {
            signingConfig = signingConfigs.getByName("debug")
            // Q94 (the owner, 2026-11-30): debug builds are a separate app,
            // com.wildlifeplantracker.app.debug labelled "WPT debug", so one
            // installs beside the release app, each with its own data.
            applicationIdSuffix = ".debug"
            manifestPlaceholders["appLabel"] = "WPT debug"
        }
        release {
            // Signed with the owner's release key only when all four
            // variables are set; otherwise unsigned. Never the debug key.
            if (hasReleaseSigning) {
                signingConfig = signingConfigs.getByName("release")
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

dependencies {
    // Core library desugaring for flutter_local_notifications (S03-5), the
    // version its Android setup names.
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}
