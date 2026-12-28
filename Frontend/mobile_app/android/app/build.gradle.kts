import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// The Firebase project that brings notifications to the phone. It isn't in Git: see RELEASE.md.
// Without it the app works too, and looks for new messages itself.
if (file("google-services.json").exists()) apply(plugin = "com.google.gms.google-services")

fun properties(file: File) = Properties().apply { if (file.exists()) file.inputStream().use { load(it) } }

// The key that signs store releases. It isn't in Git: see RELEASE.md.
val signing = properties(rootProject.file("key.properties"))

android {
    namespace = "com.yourschool.classmaster"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // Can't be changed once the app is in a store.
        applicationId = "com.yourschool.classmaster"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (!signing.isEmpty) {
            create("release") {
                storeFile = rootProject.file(signing.getProperty("storeFile"))
                storePassword = signing.getProperty("storePassword")
                keyAlias = signing.getProperty("keyAlias")
                keyPassword = signing.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            // Without the key a release build still runs on your own phone, but stores refuse it.
            signingConfig = signingConfigs.getByName(if (signing.isEmpty) "debug" else "release")
        }
    }
}

// A build signed for the store must not point at a computer on the desk.
if (!signing.isEmpty && gradle.startParameter.taskNames.any { it.contains("Release") }) {
    val address = properties(rootProject.file("../.env")).getProperty("API_BASE_URL", "")
    require(address.startsWith("https://")) { "Set API_BASE_URL in .env to the https:// address of the API before a release. It is '$address'." }
}

// Without this Android only says that the person cancelled.
if (properties(rootProject.file("../.env")).getProperty("FIREBASE_SIGN_IN", "").trim() == "true") {
    val firebase = file("google-services.json")
    require(firebase.exists() && Regex("\"client_type\"\\s*:\\s*3").containsMatchIn(firebase.readText())) {
        "FIREBASE_SIGN_IN is on in .env, but google-services.json doesn't know Google sign-in. Turn on Google in the Firebase console and download the file again."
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
