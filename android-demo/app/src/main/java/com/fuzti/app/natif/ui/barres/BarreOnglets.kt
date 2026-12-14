package com.fuzti.app.natif.ui.barres

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.navigationBars
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.selection.selectable
import androidx.compose.foundation.selection.selectableGroup
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Icon
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.compositionLocalOf
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.SolidColor
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.StrokeJoin
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.graphics.vector.addPathNodes
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.fuzti.app.natif.navigation.Onglet
import com.fuzti.app.natif.ui.theme.Couleurs

/*
 * La barre d'onglets en verre, reportée de l'iOS validé (TabView d'iOS 26) et identique au site (barres-ios26.css) :
 * une capsule flottante de 62 dp, à 21 dp des bords, posée à max(8 dp, barre système − 13 dp) du bas ; cinq onglets,
 * chacun une icône et son nom ; le badge rouge des messages non lus sur Messages. Le clavier la recouvre (comme iOS) :
 * elle ne monte pas avec lui.
 */

/** Hauteur à garder libre en bas des pages pour ne rien cacher sous la barre d'onglets (et sous « Parle à Fuzti… »). */
val LocalBasOnglets = compositionLocalOf { 0.dp }

/** Distance entre le bas de l'écran et le bas de la capsule : 8 dp, ou au-dessus de la barre système. */
@Composable
fun basBarreOnglets(): Dp {
    val densite = LocalDensity.current
    val systeme = with(densite) { WindowInsets.navigationBars.getBottom(densite).toDp() }
    return maxOf(8.dp, systeme - 13.dp)
}

/** Haut de la barre d'onglets, mesuré depuis le bas de l'écran. */
@Composable
fun hautBarreOnglets(): Dp = basBarreOnglets() + VerreFuzti.hauteurOnglets

/** Les tracés 24 × 24 des icônes du site (src/personal/icons.tsx), trait arrondi de 1,6. */
internal fun iconeTrait(nom: String, vararg traces: String, epaisseur: Float = 1.6f): ImageVector =
    ImageVector.Builder(name = nom, defaultWidth = 24.dp, defaultHeight = 24.dp, viewportWidth = 24f, viewportHeight = 24f).apply {
        traces.forEach { t ->
            addPath(
                pathData = addPathNodes(t),
                fill = null,
                stroke = SolidColor(Color.White),
                strokeLineWidth = epaisseur,
                strokeLineCap = StrokeCap.Round,
                strokeLineJoin = StrokeJoin.Round,
            )
        }
    }.build()

internal object IconesFuzti {
    val accueil = iconeTrait("accueil", "M3 10.5 12 3l9 7.5V20a1 1 0 0 1-1 1h-5v-6H9v6H4a1 1 0 0 1-1-1z")
    val bureau = iconeTrait("bureau", "M4.5 4h15A1.5 1.5 0 0 1 21 5.5v9a1.5 1.5 0 0 1-1.5 1.5h-15A1.5 1.5 0 0 1 3 14.5v-9A1.5 1.5 0 0 1 4.5 4zM12 16v4M8 20h8")
    val messages = iconeTrait("messages", "M12 4c4.97 0 9 3.36 9 7.5S16.97 19 12 19c-1.1 0-2.15-.16-3.12-.46L4 20l1.4-3.62C3.9 15.08 3 13.37 3 11.5 3 7.36 7.03 4 12 4zM8 11.5h.01M12 11.5h.01M16 11.5h.01")
    val wallet = iconeTrait("wallet", "M4 7a2 2 0 0 1 2-2h11a1 1 0 0 1 1 1v2M4 7v11a2 2 0 0 0 2 2h13a1 1 0 0 0 1-1v-3M4 7a2 2 0 0 0 2 2h13a1 1 0 0 1 1 1v3M20 13h-4a1.5 1.5 0 0 0 0 3h4z")
    val profil = iconeTrait("profil", "M12 12a4 4 0 1 0 0-8 4 4 0 0 0 0 8zM4.5 20.5c.9-3.6 3.9-5.5 7.5-5.5s6.6 1.9 7.5 5.5")
    val plus = iconeTrait("plus", "M12 5v14M5 12h14", epaisseur = 2f)
    val fermer = iconeTrait("fermer", "M6 6l12 12M18 6 6 18", epaisseur = 2f)
    val micro = iconeTrait("micro", "M12 15a3 3 0 0 0 3-3V6a3 3 0 0 0-6 0v6a3 3 0 0 0 3 3zM6 11a6 6 0 0 0 12 0M12 17v4", epaisseur = 1.8f)
    val envoyer = iconeTrait("envoyer", "M21 3 10.5 13.5M21 3l-6.5 18-4-7.5L3 9.5z", epaisseur = 2.1f)
    val etincelle = iconeTrait("etincelle", "M12 3l1.8 5.2L19 10l-5.2 1.8L12 17l-1.8-5.2L5 10l5.2-1.8zM18.5 15.5l.7 1.8 1.8.7-1.8.7-.7 1.8-.7-1.8-1.8-.7 1.8-.7z", epaisseur = 2f)
    /** Le rond d'envoi de la barre de saisie : une flèche vers le haut (arrow.up d'iOS), pas un avion en papier. */
    val flecheHaut = iconeTrait("fleche-haut", "M12 19V5M5.5 11.5 12 5l6.5 6.5", epaisseur = 2.6f)
    /** Stop pendant une réponse : un carré plein (stop.fill d'iOS). */
    val stop = iconePleine("stop", "M7 5h10a2 2 0 0 1 2 2v10a2 2 0 0 1-2 2H7a2 2 0 0 1-2-2V7a2 2 0 0 1 2-2z")
    val horloge = iconeTrait("horloge", "M12 21a9 9 0 1 0 0-18 9 9 0 0 0 0 18zM12 7v5l3 2", epaisseur = 2f)
    val flecheCercle = iconeTrait("fleche-cercle", "M12 21a9 9 0 1 0 0-18 9 9 0 0 0 0 18zM12 16V8M8.5 11.5 12 8l3.5 3.5", epaisseur = 2f)
    val chevronsHautBas = iconeTrait("chevrons", "M8 9.5 12 5.5l4 4M8 14.5l4 4 4-4", epaisseur = 2f)
    val ampoule = iconeTrait("ampoule", "M9 18h6M10 21h4M12 3a6 6 0 0 0-3.6 10.8c.7.5 1.1 1.3 1.1 2.2h5c0-.9.4-1.7 1.1-2.2A6 6 0 0 0 12 3z", epaisseur = 1.8f)
    val eclair = iconeTrait("eclair", "M13 3 5 14h6l-1 7 8-11h-6z", epaisseur = 1.8f)
}

/** Une icône pleine 24 × 24 (pour les rares symboles remplis d'iOS, comme stop.fill). */
internal fun iconePleine(nom: String, trace: String): ImageVector =
    ImageVector.Builder(name = nom, defaultWidth = 24.dp, defaultHeight = 24.dp, viewportWidth = 24f, viewportHeight = 24f).apply {
        addPath(pathData = addPathNodes(trace), fill = SolidColor(Color.White))
    }.build()

internal fun Onglet.icone(): ImageVector = when (this) {
    Onglet.ACCUEIL -> IconesFuzti.accueil
    Onglet.BUREAU -> IconesFuzti.bureau
    Onglet.MESSAGES -> IconesFuzti.messages
    Onglet.WALLET -> IconesFuzti.wallet
    Onglet.PROFIL -> IconesFuzti.profil
}

/** La capsule d'onglets en verre. `nonLus` : le badge de Messages (0 : pas de badge). */
@Composable
fun BarreOngletsVerre(
    onglets: List<Onglet>,
    actif: Onglet?,
    nonLus: Int,
    fond: FondVerre?,
    choisir: (Onglet) -> Unit,
    modifier: Modifier = Modifier,
) {
    val forme = RoundedCornerShape(50)
    Row(
        modifier
            .padding(horizontal = VerreFuzti.margeBarre)
            .padding(bottom = basBarreOnglets())
            .fillMaxWidth()
            .height(VerreFuzti.hauteurOnglets)
            .verreGraphite(fond, forme)
            .padding(horizontal = 6.dp, vertical = 4.dp)
            .selectableGroup(),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        onglets.forEach { o ->
            val choisi = o == actif
            val couleur = if (choisi) Couleurs.ongletActif else Color.White
            val badge = if (o == Onglet.MESSAGES && nonLus > 0) nonLus else 0
            val description = o.libelle + if (badge > 0) ", " + (if (badge == 1) "1 message non lu" else "$badge messages non lus") else ""
            Column(
                Modifier
                    .weight(1f)
                    .fillMaxHeight()
                    .background(if (choisi) Color.White.copy(alpha = 0.10f) else Color.Transparent, RoundedCornerShape(26.dp))
                    .selectable(selected = choisi, role = Role.Tab, onClick = { choisir(o) })
                    .semantics { contentDescription = description },
                horizontalAlignment = Alignment.CenterHorizontally,
                verticalArrangement = Arrangement.spacedBy(2.dp, Alignment.CenterVertically),
            ) {
                Box {
                    Icon(o.icone(), contentDescription = null, tint = couleur, modifier = Modifier.size(24.dp))
                    if (badge > 0) {
                        Box(
                            Modifier
                                .align(Alignment.TopEnd)
                                .offset(x = 10.dp, y = (-6).dp)
                                .height(18.dp)
                                .widthIn(min = 18.dp)
                                .background(Color(0xFFFF3B30), RoundedCornerShape(9.dp))
                                .padding(horizontal = 5.dp),
                            contentAlignment = Alignment.Center,
                        ) {
                            Text(if (badge > 99) "99+" else badge.toString(), color = Color.White, fontSize = 11.sp, fontWeight = FontWeight.SemiBold, lineHeight = 11.sp)
                        }
                    }
                }
                Text(o.libelle, color = couleur, fontSize = 10.5.sp, fontWeight = if (choisi) FontWeight.SemiBold else FontWeight.Medium, maxLines = 1)
            }
        }
    }
}
