package com.fuzti.app.natif.ui.theme

import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color

/**
 * Palette Fuzti, recopiée de code/app-native/ios-swiftui/Fuzti/App/Theme.swift (thème « Fuzti Bleu » de fuzti.com).
 * Couleurs FIXES : le site n'a pas de mode sombre.
 * Ces jetons seront remplacés par les fichiers générés depuis design/tokens/ (décision 0012, levier 2).
 */
object Couleurs {
    /** Encre marine de l'accueil et des boutons. */
    val encre = Color(0xFF1F2547)
    /** Titres de listes. */
    val marine = Color(0xFF0F1D4A)
    /** Texte secondaire. */
    val doux = Color(0xFF5D6788)
    /** Lieu des annonces. */
    val lieu = Color(0xFF6A7090)
    /** Bleu Fuzti (haut du dégradé, liens). */
    val accent = Color(0xFF4D6AD0)
    /** Onglet actif de la barre en verre. */
    val ongletActif = Color(0xFF9EEFFF)
    /** Bas du dégradé (pêche). */
    val fond = Color(0xFFFFE6D6)
    val fondHaut = Color(0xFF4D6AD0)
    /** Carte en verre blanc rgba(255,255,255,.86). */
    val carte = Color.White.copy(alpha = 0.86f)
    val bulleMoi = Color(0xFF1F2547)
    val bulleFuzti = Color.White.copy(alpha = 0.9f)
    /** Filet rgba(20,32,74,.08). */
    val trait = Color(0xFF14204A).copy(alpha = 0.08f)
    /** Bouton doré « Deal Rooms » du Bureau. */
    val or = listOf(Color(0xFFF7DC98), Color(0xFFE6B660), Color(0xFFCD963D))
    val encreOr = Color(0xFF2A1608)

    /** Arrêts du fond de page --pw-bg (Lavis.bleu sur iOS). */
    val degradeBleu: List<Pair<Float, Color>> = listOf(
        0.00f to Color(0xFF4D6AD0),
        0.10f to Color(0xFF7088E0),
        0.24f to Color(0xFFA9B1EE),
        0.38f to Color(0xFFD6CCF2),
        0.54f to Color(0xFFF0D3E6),
        0.68f to Color(0xFFFAD6D6),
        0.84f to Color(0xFFFFDCC8),
        1.00f to Color(0xFFFFE6D6),
    )

    /** Arrêts du lavis pâle (Fuzti, Réglages, Mon Fuzti). */
    val degradePale: List<Pair<Float, Color>> = listOf(
        0.00f to Color(0xFFCAD3F6),
        0.14f to Color(0xFFD2D4F4),
        0.32f to Color(0xFFDCCFF2),
        0.54f to Color(0xFFF0D3E6),
        0.68f to Color(0xFFFAD6D6),
        0.84f to Color(0xFFFFDCC8),
        1.00f to Color(0xFFFFE6D6),
    )

    fun degrade(pale: Boolean = false): Brush =
        Brush.verticalGradient(*(if (pale) degradePale else degradeBleu).toTypedArray())
}
