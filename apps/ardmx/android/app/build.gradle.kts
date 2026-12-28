import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Release signing — key.properties (gitignored, see .gitignore) points at the
// upload keystore. Falls back to debug signing when it's missing (e.g. a
// fresh clone without the keystore) so `flutter run --release` still works.
val keystorePropertiesFile = rootProject.file("key.properties")
val keystoreProperties = Properties()
val hasReleaseSigning = keystorePropertiesFile.exists()
if (hasReleaseSigning) {
    keystoreProperties.load(keystorePropertiesFile.inputStream())
}

android {
    namespace = "com.xaviermila.ardmx"
    // flutter.compileSdkVersion (34, from this Flutter install) is too old
    // for flutter_plugin_android_lifecycle, a transitive dependency pulled
    // in by file_picker, which requires compiling against API 36+.
    compileSdk = 36
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.xaviermila.ardmx"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    // «prova» té un altre identificador i un altre nom: no substitueix l'app de
    // la Play Store. Per defecte es compila aquesta (default-flavor, pubspec).
    flavorDimensions += "canal"
    productFlavors {
        create("prova") {
            dimension = "canal"
            applicationIdSuffix = ".v3prova"
            manifestPlaceholders["nomApp"] = "ARDMX v3 prova"
        }
        create("botiga") {
            dimension = "canal"
            manifestPlaceholders["nomApp"] = "ARDMX"
        }
    }

    signingConfigs {
        if (hasReleaseSigning) {
            create("release") {
                storeFile = file(keystoreProperties.getProperty("storeFile"))
                storePassword = keystoreProperties.getProperty("storePassword")
                keyAlias = keystoreProperties.getProperty("keyAlias")
                keyPassword = keystoreProperties.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            signingConfig = if (hasReleaseSigning) {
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
