package com.fuzti.app.natif.demo

import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.SystemBarStyle
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.compose.ui.unit.dp
import com.fuzti.app.natif.ui.theme.FuztiTheme

/**
 * L'écran de démo sur un appareil ou un émulateur (film de .github/workflows/android-demo.yml). Plein écran sous les
 * barres système, vrai clavier (adjustResize + WindowInsets.ime). Extra facultatif `etat` = « stop-file » : démarre
 * sur une réponse en cours avec un message en file (adb shell am start -n … --es etat stop-file).
 */
class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        enableEdgeToEdge(
            statusBarStyle = SystemBarStyle.dark(android.graphics.Color.TRANSPARENT),
            navigationBarStyle = SystemBarStyle.dark(android.graphics.Color.TRANSPARENT),
        )
        super.onCreate(savedInstanceState)
        val etat = intent?.getStringExtra("etat")
        setContent {
            FuztiTheme {
                DemoBarres(clavierSimule = 0.dp, ecritureMs = 9_000, etatInitial = etat)
            }
        }
    }
}
