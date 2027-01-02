import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
    id("com.google.android.libraries.mapsplatform.secrets-gradle-plugin")
}

android {
    namespace = "com.kayuh.kayuh"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.kayuh.kayuh"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName

        val mapsProps = Properties()
        val secretsFile = rootProject.file("secrets.properties")
        val defaultsFile = rootProject.file("local.defaults.properties")
        if (secretsFile.exists()) {
            secretsFile.inputStream().use { mapsProps.load(it) }
        } else if (defaultsFile.exists()) {
            defaultsFile.inputStream().use { mapsProps.load(it) }
        }
        manifestPlaceholders["MAPS_API_KEY"] =
            mapsProps.getProperty("MAPS_API_KEY", "DEFAULT_API_KEY")
    }

    buildTypes {
        release {
            // TODO: Add your own signing config for the release build.
            // Signing with the debug keys for now, so `flutter run --release` works.
            signingConfig = signingConfigs.getByName("debug")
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

// Salin hasil build rilis menjadi build/app/outputs/flutter-apk/kayuah.apk
// sambil tetap mempertahankan app-release.apk agar CLI Flutter tidak error.
tasks.matching { it.name == "assembleRelease" }.configureEach {
    doLast {
        val src = layout.buildDirectory.file("outputs/apk/release/app-release.apk").get().asFile
        val outDir = rootProject.file("../build/app/outputs/flutter-apk")
        outDir.mkdirs()
        val dst = File(outDir, "kayuah.apk")
        if (src.exists()) {
            src.copyTo(dst, overwrite = true)
        }
    }
}
