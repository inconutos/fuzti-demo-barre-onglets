package com.fuzti.app.natif.ui.theme

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxScope
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.lightColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.unit.dp

/** Schéma Material 3 toujours clair (FuztiApp force le clair sur iOS ; le site n'a pas de mode sombre). */
private val SchemaFuzti = lightColorScheme(
    primary = Couleurs.encre,
    onPrimary = Color.White,
    secondary = Couleurs.accent,
    onSecondary = Color.White,
    tertiary = Couleurs.ongletActif,
    background = Couleurs.fond,
    onBackground = Couleurs.encre,
    surface = Couleurs.carte,
    onSurface = Couleurs.encre,
    onSurfaceVariant = Couleurs.doux,
    outline = Couleurs.trait,
)

/** Rayon de la carte en verre du site (coeur.css) et du bouton marine. */
object Formes {
    val carte = RoundedCornerShape(18.dp)
    val bouton = RoundedCornerShape(14.dp)
}

@Composable
fun FuztiTheme(contenu: @Composable () -> Unit) {
    MaterialTheme(colorScheme = SchemaFuzti, typography = TypographieFuzti, content = contenu)
}

/** Le lavis de fond des pages (FondFuzti sur iOS) : bleu pour Wallet, Profil, Bureau ; pâle ailleurs. */
@Composable
fun FondFuzti(pale: Boolean = false, modifier: Modifier = Modifier, contenu: @Composable BoxScope.() -> Unit) {
    Box(modifier = modifier.fillMaxSize().background(Couleurs.degrade(pale)), content = contenu)
}
