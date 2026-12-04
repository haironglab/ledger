import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val releaseKeyFile = rootProject.file("key.properties")
val releaseKey = if (releaseKeyFile.isFile) {
    Properties().apply { releaseKeyFile.inputStream().use { load(it) } }
} else {
    null
}

android {
    namespace = "com.hairong.qingji"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.hairong.qingji"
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
    }

    val releaseSigning = releaseKey?.let { key ->
        signingConfigs.create("release") {
            fun value(name: String): String = requireNotNull(
                key.getProperty(name)?.takeIf { it.isNotBlank() }
            ) { "Missing $name in android/key.properties" }

            storeFile = rootProject.file(value("storeFile"))
            storePassword = value("storePassword")
            keyAlias = value("keyAlias")
            keyPassword = value("keyPassword")
        }
    }

    buildTypes {
        release {
            // Without a local key, leave the artifact unsigned for external signing.
            signingConfig = releaseSigning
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
