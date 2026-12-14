package com.fuzti.app.natif.demo

import android.view.ViewGroup
import androidx.activity.ComponentActivity
import androidx.compose.ui.test.assert
import androidx.compose.ui.test.assertCountEquals
import androidx.compose.ui.test.assertIsFocused
import androidx.compose.ui.test.hasAnyAncestor
import androidx.compose.ui.test.hasContentDescription
import androidx.compose.ui.test.hasTestTag
import androidx.compose.ui.test.hasText
import androidx.compose.ui.test.junit4.createAndroidComposeRule
import androidx.compose.ui.test.onAllNodesWithTag
import androidx.compose.ui.test.onNodeWithContentDescription
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performScrollToIndex
import androidx.compose.ui.test.performTextInput
import androidx.compose.ui.unit.dp
import androidx.core.graphics.Insets
import androidx.core.view.ViewCompat
import androidx.core.view.WindowCompat
import androidx.core.view.WindowInsetsCompat
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.fuzti.app.natif.ui.theme.FuztiTheme
import com.github.takahirom.roborazzi.ExperimentalRoborazziApi
import com.github.takahirom.roborazzi.captureScreenRoboImage
import java.io.File
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.annotation.Config
import org.robolectric.annotation.GraphicsMode

/**
 * Les quatre états des barres, comme le test XCUITest iOS (00-accueil, 12-clavier-ouvert, 13a-feuille-configurer,
 * 13e-message-en-file), menés par les vrais composables et de vraies interactions (clic, saisie) :
 * android-repos.png, android-clavier.png, android-configurer.png, android-stop-file.png.
 * Même suite d'interactions que le test iOS : « Bonjour Fuzti » tapé, puce → feuille Configurer (capture), puis
 * Réflexion « Approfondi » et Terminé avant la réponse (la puce montre « Auto Approfondi »), envoi de « Bonjour Fuzti »,
 * puis « Et pour demain ? » mis en file pendant la réponse (capture).
 * Et le Bureau (page native BureauDemo, comme Bureau.swift) : android-bureau.png (haut de page) et
 * android-bureau-bas.png (défilé jusqu'à la dernière conversation).
 * Écran 402 × 874 dp à 3× (1206 × 2622 px, comme l'iPhone 17 Pro), mode sombre.
 */
@RunWith(AndroidJUnit4::class)
@GraphicsMode(GraphicsMode.Mode.NATIVE)
@Config(sdk = [34], qualifiers = "w402dp-h874dp-port-night-xxhdpi")
@OptIn(ExperimentalRoborazziApi::class)
class CapturesBarresTest {
    @get:Rule
    val compose = createAndroidComposeRule<ComponentActivity>()

    private val dossier = File(System.getProperty("fz.captures") ?: "build/captures").apply { mkdirs() }

    private fun demarrer() {
        compose.runOnUiThread { WindowCompat.setDecorFitsSystemWindows(compose.activity.window, false) }
        compose.setContent { FuztiTheme { DemoBarres(clavierSimule = CLAVIER, ecritureMs = null) } }
        simulerBarresSysteme()
        compose.waitForIdle()
    }

    /**
     * Les barres système de l'iPhone (barre d'état 62, indicateur d'accueil 34) : la barre d'onglets se pose alors à
     * max(8, 34 − 13) = 21 dp du bas, comme sur iOS. Sans effet si Robolectric ne transmet pas les marges.
     */
    private fun simulerBarresSysteme() {
        compose.runOnUiThread {
            runCatching {
                val contenu = compose.activity.findViewById<ViewGroup>(android.R.id.content)
                val vue = contenu.getChildAt(0) ?: return@runCatching
                val d = vue.resources.displayMetrics.density
                val marges = WindowInsetsCompat.Builder()
                    .setInsets(WindowInsetsCompat.Type.statusBars(), Insets.of(0, (62 * d).toInt(), 0, 0))
                    .setInsets(WindowInsetsCompat.Type.navigationBars(), Insets.of(0, 0, 0, (34 * d).toInt()))
                    .build()
                ViewCompat.dispatchApplyWindowInsets(vue, marges)
            }
        }
    }

    private fun capturer(etat: String) {
        simulerBarresSysteme()
        compose.waitForIdle()
        captureScreenRoboImage(File(dossier, "android-$etat.png").path)
    }

    private fun ouvrirClavierEtTaper() {
        val champ = compose.onNodeWithTag("champ-prompt")
        champ.performClick()
        compose.waitForIdle()
        champ.performTextInput("Bonjour Fuzti")
        compose.waitForIdle()
        compose.onNodeWithTag("puce-modele").assertExists()
        compose.onNodeWithTag("bouton-envoyer").assertExists()
    }

    @Test
    fun repos() {
        demarrer()
        compose.onAllNodesWithTag("puce-modele").assertCountEquals(0)
        capturer("repos")
    }

    @Test
    fun clavier() {
        demarrer()
        ouvrirClavierEtTaper()
        compose.onNodeWithTag("clavier-simule").assertExists()
        capturer("clavier")
    }

    @Test
    fun configurer() {
        demarrer()
        ouvrirClavierEtTaper()
        compose.onNodeWithTag("puce-modele").performClick()
        compose.waitForIdle()
        compose.mainClock.advanceTimeBy(1_000)
        compose.onNodeWithTag("feuille-configurer").assertExists()
        compose.onNodeWithTag("reglages-termine").assertExists()
        for (id in listOf("reglage-modele", "reglage-reflexion", "reglage-vitesse", "reglages-reinitialiser")) {
            compose.onNodeWithTag(id).assertExists()
        }
        capturer("configurer")
    }

    /** Comme iOS (13b, 13c) : la ligne Réflexion ouvre son menu, « Approfondi » est choisi, puis Terminé. */
    private fun reflexionApprofondi() {
        compose.onNodeWithTag("puce-modele").performClick()
        compose.waitForIdle()
        compose.onNodeWithTag("feuille-configurer").assertExists()
        compose.onNodeWithTag("reglage-reflexion").performClick()
        compose.waitForIdle()
        compose.onNodeWithText("Approfondi").performClick()
        compose.waitForIdle()
        compose.onNodeWithTag("reglage-reflexion").assert(hasText("Approfondi", substring = true))
        compose.onNodeWithTag("reglages-termine").performClick()
        compose.waitForIdle()
        compose.mainClock.advanceTimeBy(1_000)
        compose.onAllNodesWithTag("feuille-configurer").assertCountEquals(0)
        compose.onNodeWithTag("puce-modele").assert(hasContentDescription("Approfondi", substring = true))
    }

    @Test
    fun stopFile() {
        demarrer()
        ouvrirClavierEtTaper()
        reflexionApprofondi()
        // iOS : `if !clavier.exists { champ.tap() }` (ici le champ reprend normalement le focus après Terminé).
        val champ = compose.onNodeWithTag("champ-prompt")
        if (runCatching { champ.assertIsFocused() }.isFailure) champ.performClick()
        compose.waitForIdle()
        champ.assert(hasText("Bonjour Fuzti"))
        compose.onNodeWithTag("bouton-envoyer").performClick()
        compose.waitForIdle()
        compose.onNodeWithTag("bouton-stop").assertExists()
        compose.onNodeWithTag("champ-prompt").performTextInput("Et pour demain ?")
        compose.waitForIdle()
        compose.onNodeWithTag("bouton-envoyer").performClick()
        compose.waitForIdle()
        compose.onNodeWithTag("file-message").assertExists()
        compose.onNodeWithContentDescription("En attente : Et pour demain ?").assertExists()
        compose.onNode(hasText("Bonjour Fuzti") and hasAnyAncestor(hasTestTag("carte-reponse"))).assertExists()
        compose.onNodeWithTag("bouton-stop").assertExists()
        capturer("stop-file")
    }

    /** Le Bureau, atteint par un vrai clic sur l'onglet (comme le test iOS) : page native, sans barre de prompt. */
    private fun ouvrirBureau() {
        demarrer()
        compose.onNodeWithContentDescription("Bureau").performClick()
        compose.waitForIdle()
        compose.onNodeWithTag("bureau").assertExists()
        compose.onNodeWithTag("bureau-titre").assertExists()
        compose.onNodeWithTag("bureau-transactions").assertExists()
        compose.onAllNodesWithTag("champ-prompt").assertCountEquals(0)
    }

    @Test
    fun bureau() {
        ouvrirBureau()
        for (id in listOf("bureau-illustration", "bureau-biens", "bureau-fichiers", "bureau-creations", "bureau-favoris")) {
            compose.onNodeWithTag(id).assertExists()
        }
        capturer("bureau")
    }

    /** Défilé jusqu'en bas : « Mes conversations », son tri et la dernière ligne au-dessus de la barre d'onglets. */
    @Test
    fun bureauBas() {
        ouvrirBureau()
        val liste = compose.onNodeWithTag("bureau-liste")
        // Élément 4 : la section des conversations ; la liste s'arrête à son bout (dernière ligne + marge du bas).
        liste.performScrollToIndex(4)
        compose.waitForIdle()
        compose.onNodeWithTag("bureau-tri").assertExists()
        compose.onNodeWithTag("conversation-voyage").assertExists()
        capturer("bureau-bas")
    }

    private companion object {
        /** La hauteur du clavier de l'iPhone 17 Pro (suggestions comprises), en dp. */
        val CLAVIER = 336.dp
    }
}
