plugins {
    alias(libs.plugins.android.application)
    alias(libs.plugins.kotlin.android)
    alias(libs.plugins.kotlin.compose)
    alias(libs.plugins.roborazzi)
}

// Même réglage que l'app privée (reference-prive/build.gradle.kts), sans les écrans réseau : seulement les barres.
android {
    namespace = "com.fuzti.app.natif"
    compileSdk = 35

    defaultConfig {
        applicationId = "com.fuzti.app.natif.demo"
        minSdk = 26
        targetSdk = 35
        versionCode = 1
        versionName = "0.1.0-demo"
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }
    kotlinOptions {
        jvmTarget = "17"
    }
    buildFeatures {
        compose = true
    }
    // Le décor de l'Accueil de la démo iOS (terrasse.png), lu tel quel depuis BarreOnglets/Resources : rien n'est copié.
    sourceSets["main"].assets.srcDir(rootProject.file("../BarreOnglets/Resources"))
    testOptions {
        unitTests.isReturnDefaultValues = true
        unitTests.isIncludeAndroidResources = true
        unitTests.all {
            it.maxHeapSize = "3g"
            // Rendu matériel des captures (RenderNode, RenderEffect) : le flou du verre apparaît comme sur l'appareil.
            it.systemProperty("robolectric.pixelCopyRenderMode", "hardware")
            it.systemProperty("fz.captures", rootProject.file("captures").absolutePath)
            // Les PNG (android-demo/captures) sont la sortie de ce test : déclarées comme telles, et le test toujours
            // rejoué (jamais « UP-TO-DATE » ni « FROM-CACHE ») — sinon le cache de Gradle en CI restaure le résultat
            // de la tâche sans écrire les captures (run 49272876155 : « ls: cannot access 'captures' »).
            it.outputs.dir(rootProject.file("captures"))
            it.outputs.upToDateWhen { false }
            it.outputs.cacheIf { false }
        }
    }
    packaging {
        resources.excludes += "/META-INF/{AL2.0,LGPL2.1}"
    }
}

dependencies {
    implementation(libs.androidx.core.ktx)
    implementation(libs.androidx.activity.compose)
    implementation(libs.androidx.lifecycle.runtime.ktx)
    implementation(platform(libs.androidx.compose.bom))
    implementation(libs.androidx.compose.ui)
    implementation(libs.androidx.compose.ui.graphics)
    implementation(libs.androidx.compose.material3)
    implementation(libs.androidx.compose.material.icons.core)
    implementation(libs.okhttp)
    implementation(libs.kotlinx.coroutines.android)
    debugImplementation(libs.androidx.compose.ui.test.manifest)

    testImplementation(libs.junit)
    testImplementation(libs.androidx.test.ext.junit)
    testImplementation(libs.robolectric)
    testImplementation(libs.roborazzi)
    testImplementation(platform(libs.androidx.compose.bom))
    testImplementation(libs.androidx.compose.ui.test.junit4)
}
