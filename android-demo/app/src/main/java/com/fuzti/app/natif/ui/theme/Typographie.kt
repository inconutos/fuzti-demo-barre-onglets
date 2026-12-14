package com.fuzti.app.natif.ui.theme

import androidx.compose.material3.Typography
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.sp

/** Échelle typographique (police système, comme l'app iOS). Remplacée plus tard par design/tokens/. */
val TypographieFuzti = Typography(
    titleLarge = TextStyle(fontSize = 28.sp, fontWeight = FontWeight.Bold, color = Couleurs.marine),
    titleMedium = TextStyle(fontSize = 20.sp, fontWeight = FontWeight.SemiBold, color = Couleurs.marine),
    bodyLarge = TextStyle(fontSize = 17.sp, fontWeight = FontWeight.Normal, color = Couleurs.encre),
    bodyMedium = TextStyle(fontSize = 15.sp, fontWeight = FontWeight.Normal, color = Couleurs.doux),
    labelLarge = TextStyle(fontSize = 17.sp, fontWeight = FontWeight.Medium),
    labelSmall = TextStyle(fontSize = 11.sp, fontWeight = FontWeight.Medium),
)
