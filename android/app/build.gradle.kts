import java.util.Base64
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Push notifications need the Firebase config from the Firebase console
// (Project settings -> Your apps -> google-services.json). Until that file is
// added the app still builds; it simply runs without push.
if (file("google-services.json").exists()) {
    apply(plugin = "com.google.gms.google-services")
}

// Upload key for Google Play. android/key.properties (never committed) holds:
//   storeFile=upload-keystore.jks   (path relative to android/app/)
//   storePassword=...
//   keyAlias=upload
//   keyPassword=...
// See PLAY_STORE.md for how it was made and why it must be backed up.
val keystorePropertiesFile = rootProject.file("key.properties")
val keystoreProperties = Properties().apply {
    if (keystorePropertiesFile.exists()) {
        keystorePropertiesFile.inputStream().use { load(it) }
    }
}
val hasUploadKey = keystorePropertiesFile.exists()

android {
    namespace = "com.khidmahapp.volunteer"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // Permanent once the app is on Google Play: never change it after the
        // first upload.
        applicationId = "com.khidmahapp.volunteer"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        create("release") {
            if (hasUploadKey) {
                storeFile = file(keystoreProperties.getProperty("storeFile"))
                storePassword = keystoreProperties.getProperty("storePassword")
                keyAlias = keystoreProperties.getProperty("keyAlias")
                keyPassword = keystoreProperties.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            // Without key.properties, release APKs fall back to the debug key so
            // `flutter run --release` still works on a test phone. A Play
            // bundle without the upload key is refused below.
            signingConfig = if (hasUploadKey) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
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

// Flutter hands --dart-define / --dart-define-from-file values to Gradle as a
// comma-separated list of base64 "KEY=VALUE" strings.
val dartDefines: Map<String, String> =
    (project.findProperty("dart-defines") as String?)
        ?.split(",")
        ?.mapNotNull { encoded ->
            runCatching { String(Base64.getDecoder().decode(encoded)) }.getOrNull()
        }
        ?.mapNotNull { pair ->
            val parts = pair.split("=", limit = 2)
            if (parts.size == 2) parts[0] to parts[1] else null
        }
        ?.toMap()
        ?: emptyMap()

// A release built without the Supabase config opens on a "Missing Supabase
// config" screen, and a Play bundle signed with the debug key is rejected by
// the Play Console. Stop both before they happen.
gradle.taskGraph.whenReady {
    val releaseTasks = allTasks.filter {
        it.project == project &&
            it.name.endsWith("Release") &&
            (it.name.startsWith("assemble") || it.name.startsWith("bundle"))
    }
    if (releaseTasks.isEmpty()) return@whenReady

    if (dartDefines["SUPABASE_URL"].isNullOrBlank() ||
        dartDefines["SUPABASE_ANON_KEY"].isNullOrBlank()
    ) {
        throw GradleException(
            "Release build without the Supabase config. Build with " +
                "--dart-define-from-file=lib/core/config/env.json " +
                "(or run ./build_release.ps1).",
        )
    }
    if (!hasUploadKey && releaseTasks.any { it.name.startsWith("bundle") }) {
        throw GradleException(
            "android/key.properties is missing, so this Play bundle would be " +
                "signed with the debug key and rejected. See PLAY_STORE.md.",
        )
    }
}
