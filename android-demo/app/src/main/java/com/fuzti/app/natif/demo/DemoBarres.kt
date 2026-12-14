package com.fuzti.app.natif.demo

import android.graphics.BitmapFactory
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.ime
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.focus.onFocusChanged
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.ImageBitmap
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.graphics.vector.addPathNodes
import androidx.compose.ui.graphics.SolidColor
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.StrokeJoin
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.fuzti.app.natif.navigation.Onglet
import com.fuzti.app.natif.ui.barres.BarreOngletsVerre
import com.fuzti.app.natif.ui.barres.BarreSaisieFuzti
import com.fuzti.app.natif.ui.barres.FileAttenteFuzti
import com.fuzti.app.natif.ui.barres.FileEnvoisFuzti
import com.fuzti.app.natif.ui.barres.FondVerre
import com.fuzti.app.natif.ui.barres.VerreFuzti
import com.fuzti.app.natif.ui.barres.capturerFond
import com.fuzti.app.natif.ui.barres.hautBarreOnglets
import com.fuzti.app.natif.ui.barres.rememberFondVerre
import com.fuzti.app.natif.ui.barres.verreGraphite
import kotlinx.coroutines.Job
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch

/*
 * L'écran de démo (propre à ce dépôt, pas une copie de l'app) : l'équivalent Android de l'Accueil de la démo iOS
 * (BarreOnglets/App.swift et BarrePrompt.swift) autour des composables recopiés à l'identique :
 * - le décor terrasse.png en plein écran (capturé pour le verre) ;
 * - BarreOngletsVerre (5 onglets, badge 3 sur Messages, comme la démo iOS) ; l'onglet Bureau affiche la page native
 *   BureauDemo (BureauDemo.kt, comme Bureau.swift), sans barre de prompt ;
 * - au-dessus, la carte de réponse simulée (démo seulement, comme carteReponse d'iOS), FileAttenteFuzti et
 *   BarreSaisieFuzti, posés comme BarrePrompt.kt : 8 dp au-dessus de la barre d'onglets ou du clavier ;
 * - une conversation simulée sans réseau (même règle que ConversationSimulee d'iOS), menée par FileEnvoisFuzti.
 * Sur la JVM il n'y a pas de clavier : `clavierSimule` dessine un clavier de cette hauteur tant que le champ a le focus
 * (il recouvre la barre d'onglets, comme iOS). Sur l'appareil, 0 dp : le vrai clavier (WindowInsets.ime) est utilisé.
 */

/** La phrase simulée de Fuzti (la même que la démo iOS). */
private const val TEXTE_REPONSE =
    "Avec plaisir ! Je regarde ça pour toi : je compare les meilleures options, je vérifie les prix et les délais, puis je te propose un récapitulatif clair. Tu pourras choisir en un geste."

/** Longueur du texte déjà écrit sur les captures fixes. */
const val ECRITURE_FIGEE = 60

/**
 * Conversation simulée : la réponse s'écrit lettre à lettre en `ecritureMs` puis se termine (la file part alors) ;
 * `ecritureMs = null` (captures JVM) : la réponse est figée en cours d'écriture (début du texte) et reste en cours
 * jusqu'à Stop, comme sur la capture iOS 13e-message-en-file.
 */
class ConversationDemo(private val ecritureMs: Long?) {
    var question by mutableStateOf<String?>(null)
        private set
    var reponse by mutableStateOf<String?>(null)
        private set
    private var tache: Job? = null
    private var portee: kotlinx.coroutines.CoroutineScope? = null

    val file = FileEnvoisFuzti(lancer = { t -> demarrer(t); true })

    internal fun attacher(p: kotlinx.coroutines.CoroutineScope) { portee = p }

    private fun demarrer(t: String) {
        question = t
        tache?.cancel()
        val duree = ecritureMs
        if (duree == null) {
            reponse = TEXTE_REPONSE.take(ECRITURE_FIGEE)
            return
        }
        reponse = ""
        tache = portee?.launch {
            delay(900)
            val pas = (duree / TEXTE_REPONSE.length).coerceAtLeast(10)
            for (i in 1..TEXTE_REPONSE.length) {
                reponse = TEXTE_REPONSE.substring(0, i)
                delay(pas)
            }
            file.finir()
        }
    }

    fun stopper() {
        tache?.cancel()
        tache = null
        file.arreter()
    }

    fun fermer() {
        stopper()
        file.reinitialiser()
        question = null
        reponse = null
    }
}

/** Le décor de l'Accueil de la démo iOS (assets/terrasse.png, lu depuis BarreOnglets/Resources), ou null. */
@Composable
private fun decorTerrasse(): ImageBitmap? {
    val context = LocalContext.current
    return remember {
        runCatching { context.assets.open("terrasse.png").use { BitmapFactory.decodeStream(it)?.asImageBitmap() } }.getOrNull()
    }
}

@Composable
fun DemoBarres(
    clavierSimule: Dp = 0.dp,
    ecritureMs: Long? = 9_000,
    /** Pour le film : démarre directement sur une réponse en cours avec un message en file. */
    etatInitial: String? = null,
) {
    val fond = rememberFondVerre()
    val decor = decorTerrasse()
    var actif by remember { mutableStateOf(Onglet.ACCUEIL) }
    var saisie by remember { mutableStateOf("") }
    var focalise by remember { mutableStateOf(false) }
    val portee = rememberCoroutineScope()
    val conversation = remember { ConversationDemo(ecritureMs).also { it.attacher(portee) } }
    LaunchedEffect(Unit) {
        if (etatInitial == "stop-file") {
            conversation.file.envoyer("Bonjour Fuzti")
            conversation.file.envoyer("Et pour demain ?")
        }
    }
    val etatFile by conversation.file.etat.collectAsState()

    val densite = LocalDensity.current
    val clavierReel = with(densite) { WindowInsets.ime.getBottom(densite).toDp() }
    val clavier = if (focalise && clavierSimule > 0.dp) clavierSimule else clavierReel
    // Comme basBarrePrompt() de BarrePrompt.kt : 8 dp au-dessus du clavier ou de la barre d'onglets.
    val basPrompt = maxOf(clavier, hautBarreOnglets()) + VerreFuzti.ecart

    Box(Modifier.fillMaxSize().background(Color(0xFF101114))) {
        Box(Modifier.fillMaxSize().capturerFond(fond)) {
            if (actif == Onglet.BUREAU) {
                // Le Bureau : la page native (BureauDemo.kt, comme Bureau.swift), capturée pour le verre des onglets.
                BureauDemo()
            } else if (decor != null) {
                Image(decor, contentDescription = null, contentScale = ContentScale.Crop, modifier = Modifier.fillMaxSize())
            } else {
                Box(Modifier.fillMaxSize().background(Brush.verticalGradient(listOf(Color(0xFF2A2F3A), Color(0xFF14161B)))))
            }
        }

        BarreOngletsVerre(
            onglets = Onglet.entries,
            actif = actif,
            nonLus = 3,
            fond = fond,
            choisir = { actif = it },
            modifier = Modifier.align(Alignment.BottomCenter),
        )

        // Comme la démo iOS : pas de barre « Parle à Fuzti » sur le Bureau.
        if (actif != Onglet.BUREAU && focalise && clavierSimule > 0.dp) {
            ClavierSimule(Modifier.align(Alignment.BottomCenter).fillMaxWidth().height(clavierSimule))
        }

        if (actif != Onglet.BUREAU) Column(
            Modifier
                .align(Alignment.BottomStart)
                .fillMaxWidth()
                .padding(bottom = basPrompt)
                .onFocusChanged { focalise = it.hasFocus },
            verticalArrangement = Arrangement.spacedBy(8.dp),
        ) {
            val reponse = conversation.reponse
            if (reponse != null) {
                CarteReponse(conversation.question.orEmpty(), reponse, fond, fermer = { conversation.fermer() })
            }
            if (etatFile.file.isNotEmpty()) {
                FileAttenteFuzti(
                    file = etatFile.file,
                    fond = fond,
                    reponseEnCours = etatFile.enCours,
                    annuler = { conversation.file.retirerDeFile(it) },
                    envoyerMaintenant = { conversation.file.envoyerMaintenant(it) },
                    modifier = Modifier.padding(horizontal = VerreFuzti.margeBarre + 4.dp),
                )
            }
            BarreSaisieFuzti(
                saisie = saisie,
                changerSaisie = { saisie = it },
                fond = fond,
                envoyer = {
                    val t = saisie.trim()
                    if (t.isNotEmpty()) {
                        saisie = ""
                        conversation.file.envoyer(t)
                    }
                },
                modifier = Modifier.padding(horizontal = VerreFuzti.margeBarre),
                inviteSaisie = if (conversation.reponse != null) "Continue avec Fuzti…" else "Écris à Fuzti…",
                reponseEnCours = etatFile.enCours,
                stop = { conversation.stopper() },
            )
        }
    }
}

private val iconeFermer: ImageVector =
    ImageVector.Builder(name = "x", defaultWidth = 24.dp, defaultHeight = 24.dp, viewportWidth = 24f, viewportHeight = 24f).apply {
        addPath(
            pathData = addPathNodes("M6 6l12 12M18 6 6 18"),
            stroke = SolidColor(Color.White),
            strokeLineWidth = 2f,
            strokeLineCap = StrokeCap.Round,
            strokeLineJoin = StrokeJoin.Round,
        )
    }.build()

/** La réponse simulée au-dessus de la barre (carteReponse de la démo iOS) : la question en petit, puis le texte. */
@Composable
private fun CarteReponse(question: String, reponse: String, fond: FondVerre?, fermer: () -> Unit) {
    Column(
        Modifier
            .padding(horizontal = VerreFuzti.margeBarre)
            .fillMaxWidth()
            .verreGraphite(fond, RoundedCornerShape(22.dp))
            .testTag("carte-reponse")
            .padding(start = 16.dp, end = 6.dp, top = 4.dp, bottom = 14.dp),
        verticalArrangement = Arrangement.spacedBy(6.dp),
    ) {
        Row(verticalAlignment = Alignment.CenterVertically) {
            Text(question, color = Color.White.copy(alpha = 0.6f), fontSize = 13.sp, maxLines = 1, modifier = Modifier.weight(1f))
            IconButton(onClick = fermer, modifier = Modifier.size(32.dp)) {
                Icon(iconeFermer, contentDescription = "Fermer la réponse", tint = Color.White.copy(alpha = 0.6f), modifier = Modifier.size(13.dp))
            }
        }
        Text(
            reponse.ifEmpty { "Fuzti réfléchit…" },
            color = Color.White,
            fontSize = 16.sp,
            lineHeight = 21.sp,
            maxLines = 6,
            modifier = Modifier.padding(end = 10.dp).testTag("reponse-simulee"),
        )
    }
}

/** Un clavier sombre dessiné (JVM seulement : Robolectric n'a pas de clavier). Il recouvre la barre d'onglets. */
@Composable
private fun ClavierSimule(modifier: Modifier) {
    Box(modifier.background(Color(0xFF2B2B2E)).testTag("clavier-simule")) {
        Canvas(Modifier.fillMaxSize().padding(horizontal = 3.dp, vertical = 8.dp)) {
            val rangees = listOf(10, 9, 7, 3)
            val hTouche = 42.dp.toPx()
            val ecartV = 11.dp.toPx()
            val ecartH = 6.dp.toPx()
            val l = size.width
            val touche = Color(0xFF6B6B6E)
            val speciale = Color(0xFF464649)
            val rayon = CornerRadius(5.dp.toPx())
            val wBase = (l - ecartH * 10) / 10f
            rangees.forEachIndexed { r, n ->
                val y = r * (hTouche + ecartV) + 2.dp.toPx()
                when (r) {
                    0, 1 -> {
                        val total = n * wBase + (n - 1) * ecartH
                        var x = (l - total) / 2f
                        repeat(n) { drawRoundRect(touche, Offset(x, y), Size(wBase, hTouche), rayon); x += wBase + ecartH }
                    }
                    2 -> {
                        val wMaj = wBase * 1.35f
                        drawRoundRect(speciale, Offset(ecartH / 2, y), Size(wMaj, hTouche), rayon)
                        drawRoundRect(speciale, Offset(l - wMaj - ecartH / 2, y), Size(wMaj, hTouche), rayon)
                        val total = n * wBase + (n - 1) * ecartH
                        var x = (l - total) / 2f
                        repeat(n) { drawRoundRect(touche, Offset(x, y), Size(wBase, hTouche), rayon); x += wBase + ecartH }
                    }
                    else -> {
                        val wCote = wBase * 2.4f
                        drawRoundRect(speciale, Offset(ecartH / 2, y), Size(wCote, hTouche), rayon)
                        drawRoundRect(touche, Offset(wCote + ecartH * 1.5f, y), Size(l - 2 * wCote - ecartH * 3, hTouche), rayon)
                        drawRoundRect(speciale, Offset(l - wCote - ecartH / 2, y), Size(wCote, hTouche), rayon)
                    }
                }
            }
        }
        Text(
            "clavier simulé",
            color = Color.White.copy(alpha = 0.35f),
            fontSize = 11.sp,
            fontWeight = FontWeight.Medium,
            modifier = Modifier.align(Alignment.BottomCenter).padding(bottom = 10.dp),
        )
    }
}
