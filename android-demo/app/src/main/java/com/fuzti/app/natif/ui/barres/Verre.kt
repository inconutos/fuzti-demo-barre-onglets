package com.fuzti.app.natif.ui.barres

import android.os.Build
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.composed
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.draw.drawWithContent
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.BlurEffect
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.ColorFilter
import androidx.compose.ui.graphics.ColorMatrix
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.Shape
import androidx.compose.ui.graphics.TileMode
import androidx.compose.ui.graphics.addOutline
import androidx.compose.ui.graphics.drawOutline
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.drawscope.clipPath
import androidx.compose.ui.graphics.drawscope.translate
import androidx.compose.ui.graphics.layer.GraphicsLayer
import androidx.compose.ui.graphics.layer.drawLayer
import androidx.compose.ui.graphics.rememberGraphicsLayer
import androidx.compose.ui.layout.onGloballyPositioned
import androidx.compose.ui.layout.positionInRoot
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.IntSize
import androidx.compose.ui.unit.dp
import kotlin.math.roundToInt

/*
 * Le verre des deux barres, reporté de l'iOS validé (verre liquide d'iOS 26 : la barre d'onglets et « Parle à Fuzti… »)
 * et identique au site (theme-tokens.css › --fz-verre-*) : le décor passé derrière la barre, flouté (22 dp) et saturé
 * (×1,8), sous une teinte graphite rgba(30,32,38,.46) éclaircie en haut, avec un filet blanc de 0,5 dp et une ombre douce.
 * Android n'a pas de matériau système équivalent : le décor est capturé dans un GraphicsLayer (Compose 1.7) puis
 * redessiné flouté sous la barre. Le flou demande Android 12 (API 31, RenderEffect) ; en dessous, la teinte devient plus
 * opaque (comme « Réduire la transparence » sur iOS et sur le site), sans rien inventer.
 */

/** Le décor capturé que les barres en verre floutent, et sa position dans la fenêtre. */
class FondVerre internal constructor(internal val couche: GraphicsLayer) {
    internal var origine by mutableStateOf(Offset.Zero)
}

@Composable
fun rememberFondVerre(): FondVerre {
    val couche = rememberGraphicsLayer()
    return remember(couche) { FondVerre(couche) }
}

/** Capture ce qui est dessiné ici (le décor) pour les barres en verre posées par-dessus, sans le changer à l'écran. */
fun Modifier.capturerFond(fond: FondVerre): Modifier = this
    .onGloballyPositioned { fond.origine = it.positionInRoot() }
    .drawWithContent {
        fond.couche.record { this@drawWithContent.drawContent() }
        drawLayer(fond.couche)
    }

/** Mesures et teintes communes (theme-tokens.css du site, VerreSysteme.swift et Accueil.swift d'iOS). */
object VerreFuzti {
    val margeBarre: Dp = 21.dp
    val hauteurOnglets: Dp = 62.dp
    val hauteurPrompt: Dp = 48.dp
    val ecart: Dp = 8.dp
    val flou: Dp = 22.dp
    val graphite = Color(0xFF1E2026).copy(alpha = 0.46f)
    /** Repli sans flou (API < 31) : la même teinte, opaque (--fz-verre-opaque du site). */
    val opaque = Color(0xFF26282E)
    val filet = Color.White.copy(alpha = 0.24f)
    val accent = Color(0xFF55E2F8)
    val flouDisponible: Boolean get() = Build.VERSION.SDK_INT >= Build.VERSION_CODES.S
}

private val saturation = ColorFilter.colorMatrix(ColorMatrix().apply { setToSaturation(1.8f) })
private val reflet = Brush.verticalGradient(
    0f to Color.White.copy(alpha = 0.10f),
    0.55f to Color.White.copy(alpha = 0.03f),
    1f to Color.Black.copy(alpha = 0.06f),
)

/** Le verre graphite des barres : décor flouté, teinte, reflet, filet et ombre, découpés à la forme donnée. */
fun Modifier.verreGraphite(fond: FondVerre?, forme: Shape): Modifier = composed {
    val flou = rememberGraphicsLayer()
    var origine by remember { mutableStateOf(Offset.Zero) }
    val avecFlou = fond != null && VerreFuzti.flouDisponible
    this
        .shadow(elevation = 12.dp, shape = forme, clip = false, ambientColor = Color.Black.copy(alpha = 0.35f), spotColor = Color.Black.copy(alpha = 0.45f))
        .onGloballyPositioned { origine = it.positionInRoot() }
        .drawBehind {
            val contour = forme.createOutline(size, layoutDirection, this)
            val chemin = Path().apply { addOutline(contour) }
            clipPath(chemin) {
                if (avecFlou && fond != null) {
                    val r = VerreFuzti.flou.toPx()
                    flou.renderEffect = BlurEffect(r, r, TileMode.Clamp)
                    flou.colorFilter = saturation
                    val dx = fond.origine.x - origine.x
                    val dy = fond.origine.y - origine.y
                    flou.record(size = IntSize(size.width.roundToInt(), size.height.roundToInt())) {
                        translate(dx, dy) { drawLayer(fond.couche) }
                    }
                    drawLayer(flou)
                    drawRect(VerreFuzti.graphite)
                } else {
                    drawRect(VerreFuzti.opaque)
                }
                drawRect(reflet)
                drawLine(Color.White.copy(alpha = 0.16f), Offset(size.height / 2f, 0.5f), Offset(size.width - size.height / 2f, 0.5f), strokeWidth = 1.dp.toPx())
            }
            drawOutline(contour, VerreFuzti.filet, style = Stroke(width = 0.5.dp.toPx()))
        }
}
