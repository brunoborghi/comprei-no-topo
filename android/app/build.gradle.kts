import java.util.Properties
import java.io.FileInputStream

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}

val devKeystoreProperties = Properties()
val devKeystorePropertiesFile = rootProject.file("dev-key.properties")
if (devKeystorePropertiesFile.exists()) {
    devKeystoreProperties.load(FileInputStream(devKeystorePropertiesFile))
}

val releaseStoreFile = keystoreProperties.getProperty("storeFile") ?: System.getenv("ANDROID_KEYSTORE_PATH")
val releaseStorePassword = keystoreProperties.getProperty("storePassword") ?: System.getenv("ANDROID_KEYSTORE_PASSWORD")
val releaseKeyAlias = keystoreProperties.getProperty("keyAlias") ?: System.getenv("ANDROID_KEY_ALIAS")
val releaseKeyPassword = keystoreProperties.getProperty("keyPassword") ?: System.getenv("ANDROID_KEY_PASSWORD")
val hasReleaseSigning = listOf(
    releaseStoreFile,
    releaseStorePassword,
    releaseKeyAlias,
    releaseKeyPassword
).all { !it.isNullOrBlank() }

val devStoreFile = devKeystoreProperties.getProperty("storeFile") ?: System.getenv("ANDROID_DEV_KEYSTORE_PATH")
val devStorePassword = devKeystoreProperties.getProperty("storePassword") ?: System.getenv("ANDROID_DEV_KEYSTORE_PASSWORD")
val devKeyAlias = devKeystoreProperties.getProperty("keyAlias") ?: System.getenv("ANDROID_DEV_KEY_ALIAS")
val devKeyPassword = devKeystoreProperties.getProperty("keyPassword") ?: System.getenv("ANDROID_DEV_KEY_PASSWORD")
val hasDevSigning = listOf(
    devStoreFile,
    devStorePassword,
    devKeyAlias,
    devKeyPassword
).all { !it.isNullOrBlank() }

android {
    namespace = "com.compreinotopo.app"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.compreinotopo.app"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Flutter adds an ABI-specific offset to split APK version codes.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        create("release") {
            if (hasReleaseSigning) {
                keyAlias = releaseKeyAlias
                keyPassword = releaseKeyPassword
                storeFile = file(releaseStoreFile!!)
                storePassword = releaseStorePassword
            }
        }
        create("dev") {
            if (hasDevSigning) {
                keyAlias = devKeyAlias
                keyPassword = devKeyPassword
                storeFile = file(devStoreFile!!)
                storePassword = devStorePassword
            }
        }
    }

    buildTypes {
        debug {
            // Development installs are a separate app and can coexist with production.
            applicationIdSuffix = ".dev"
            versionNameSuffix = "-dev"
            // If the stable DEV keystore is configured, CI and local DEV APKs remain
            // update-compatible. Otherwise Android's machine-local debug key is used.
            if (hasDevSigning) {
                signingConfig = signingConfigs.getByName("dev")
            }
        }
        release {
            // Release builds must never fall back to the Android debug signing key.
            // Without a configured keystore, Gradle fails the release packaging task.
            signingConfig = signingConfigs.getByName("release")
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
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}
