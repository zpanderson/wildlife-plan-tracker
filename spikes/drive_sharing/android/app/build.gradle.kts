plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// S03-27, the Drive sharing spike: a throwaway prototype, not the app.
android {
    namespace = "com.wildlifeplantracker.drivespike"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // Its own id, so it installs beside the app. The owner's Android
        // OAuth client is registered for this id and the debug key below.
        applicationId = "com.wildlifeplantracker.drivespike"
        minSdk = 24
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        // The repository's committed debug key (app/android/keystores/
        // debug.keystore), for every build of the spike, release included
        // (S03-27's note of 2026-12-12). The app's release builds never use it.
        create("spike") {
            storeFile = rootProject.file("../../../app/android/keystores/debug.keystore")
            storePassword = "android"
            keyAlias = "androiddebugkey"
            keyPassword = "android"
        }
    }

    buildTypes {
        debug {
            signingConfig = signingConfigs.getByName("spike")
        }
        release {
            signingConfig = signingConfigs.getByName("spike")
            // No shrinking: a spike has no use for it, and it keeps R8 from
            // removing the sign-in library's classes.
            isMinifyEnabled = false
            isShrinkResources = false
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
