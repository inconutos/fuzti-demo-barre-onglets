// Démo publique des barres du bas de Fuzti (Android) : héberge les composables recopiés à l'identique de l'app privée
// (app/src/main/java/com/fuzti/app/natif/ui/barres et ui/theme) et les capture sur la JVM (Robolectric + Roborazzi).
pluginManagement {
    repositories {
        google()
        mavenCentral()
        gradlePluginPortal()
    }
}
dependencyResolutionManagement {
    repositoriesMode.set(RepositoriesMode.FAIL_ON_PROJECT_REPOS)
    repositories {
        google()
        mavenCentral()
    }
}
rootProject.name = "fuzti-demo-barres-android"
include(":app")
