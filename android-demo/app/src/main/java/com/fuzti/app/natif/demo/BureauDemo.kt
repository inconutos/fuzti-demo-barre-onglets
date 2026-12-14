package com.fuzti.app.natif.demo

import android.graphics.BitmapFactory
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.statusBars
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyListState
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.DropdownMenu
import androidx.compose.material3.DropdownMenuItem
import androidx.compose.material3.Icon
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.derivedStateOf
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.ImageBitmap
import androidx.compose.ui.graphics.SolidColor
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.StrokeJoin
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.graphics.vector.addPathNodes
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.fuzti.app.natif.ui.barres.hautBarreOnglets

/*
 * Le Bureau de la démo, à l'identique de la page native iOS (BarreOnglets/Bureau.swift) : mêmes ordre, libellés,
 * tailles, rayons et couleurs, en Compose Material 3.
 * - grand titre « Bureau » (34 sp gras) sur le fond groupé clair d'iOS (#F2F2F7) ; une fois défilé, petit titre centré ;
 * - section 1 : l'illustration de Fuzty à son bureau (bureau-fuzty.jpg, 206 dp, rien posé dessus), puis
 *   « Transactions » (accent #0058B8, point rouge : une action attend, chevron) ;
 * - section 2 : les étagères du site (Mes biens … Coffre-fort), compteur gris à droite, chevron ;
 * - section 3 : « Mes conversations » + le tri « Récentes » (menu des options réelles), lignes vignette 44 dp
 *   (rayon 10 = rayon de section 26 − marge 16), titre, « Ouvert le … · Nature ».
 * La liste passe sous la barre d'onglets ; sa marge du bas laisse la dernière ligne entièrement visible au-dessus.
 * Les images sont lues comme assets depuis BarreOnglets/Resources (comme terrasse.png).
 */

private object BureauCouleurs {
    val fond = Color(0xFFF2F2F7)
    val carte = Color.White
    val encre = Color(0xFF000000)
    val secondaire = Color(0x993C3C43)
    val tertiaire = Color(0x4D3C3C43)
    val filet = Color(0x4A3C3C43)
    val accent = Color(0xFF0058B8)
    val rouge = Color(0xFFFF3B30)
    val tuile = Color(0x1F767680)
}

private val RAYON_SECTION = 26.dp
private val MARGE = 16.dp
private val RAYON_VIGNETTE = RAYON_SECTION - MARGE

private fun trait(nom: String, vararg traces: String, epaisseur: Float = 1.7f): ImageVector =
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

/** Les glyphes des SF Symbols de la page iOS, en traits 24 × 24 (mêmes tracés que web-demo/src/bureau.tsx). */
private object IconesBureau {
    val transactions = trait("arrow.left.arrow.right", "M4 8h15", "M15 4l4 4-4 4", "M20 16H5", "M9 12l-4 4 4 4", epaisseur = 2f)
    val house = trait("house", "M3 10.5 12 3l9 7.5", "M5 9.5V20h14V9.5", "M10 20v-5h4v5")
    val doc = trait("doc", "M14 3H7a2 2 0 0 0-2 2v14a2 2 0 0 0 2 2h10a2 2 0 0 0 2-2V8z", "M14 3v5h5")
    val cube = trait("cube", "M12 3 20 7.5v9L12 21l-8-4.5v-9z", "M4 7.5 12 12l8-4.5", "M12 12v9")
    val star = trait("star", "M12 3.5l2.6 5.3 5.9.9-4.3 4.1 1 5.8L12 16.9 6.8 19.6l1-5.8L3.5 9.7l5.9-.9z")
    val checklist = trait("checklist", "M10 6h10", "M10 12h10", "M10 18h10", "M3.5 6l1.5 1.5L7.5 5", "M3.5 12l1.5 1.5L7.5 11", "M3.5 18l1.5 1.5L7.5 17")
    val archive = trait("archivebox", "M3 4h18v4H3z", "M5 8v11a1 1 0 0 0 1 1h12a1 1 0 0 0 1-1V8", "M10 12h4")
    val lock = trait("lock", "M7 11h10a1 1 0 0 1 1 1v8a1 1 0 0 1-1 1H7a1 1 0 0 1-1-1v-8a1 1 0 0 1 1-1z", "M8 11V7a4 4 0 0 1 8 0v4")
    val chevron = trait("chevron.right", "M9 5l7 7-7 7", epaisseur = 2.6f)
    val haut_bas = trait("chevron.up.chevron.down", "M8 9l4-4 4 4", "M8 15l4 4 4-4", epaisseur = 2.2f)
    val bulle = trait("bubble.left", "M4 5h16v11H9l-5 4z")
    val epingle = trait("pin", "M12 17v5", "M8 3h8l-1 6 3 3v2H6v-2l3-3z", epaisseur = 2f)
}

private data class Etagere(val id: String, val titre: String, val icone: ImageVector, val compteur: String)

/** MENU du site (même ordre) et ses compteurs (shelfSubs). */
private val ETAGERES = listOf(
    Etagere("biens", "Mes biens", IconesBureau.house, ""),
    Etagere("fichiers", "Fichiers", IconesBureau.doc, "10 fichiers"),
    Etagere("creations", "Créations de Fuzti", IconesBureau.cube, "9 créations"),
    Etagere("favoris", "Favoris", IconesBureau.star, "5 favoris"),
    Etagere("taches", "Tâches planifiées", IconesBureau.checklist, "4 tâches"),
    Etagere("archives", "Archives", IconesBureau.archive, "Archivées auto · 1"),
    Etagere("coffre", "Coffre-fort", IconesBureau.lock, "Face ID · 6"),
)

/** Les options réelles du tri « Récentes ▾ » (filterOptions du site). */
enum class TriBureau(val libelle: String) {
    RECENTES("Récentes"), EPINGLEES("Épinglées"), A_TOI("À toi de répondre"),
    MAISON("Maison"), ARGENT("Argent"), VOYAGE("Voyage"), VOITURE("Voiture"), PAPIERS("Papiers"), DIVERS("Divers"),
}

private data class Conversation(
    val id: String, val titre: String, val ouvert: String, val nature: String, val vignette: String?,
    val epinglee: Boolean, val aToi: Boolean, val categorie: TriBureau,
)

/** DRAWERS du site (sans ceux archivés automatiquement), dans l'ordre « Récentes » : épinglés, puis les plus récents. */
private val CONVERSATIONS = listOf(
    Conversation("maison", "Comment acheter une maison sans risque ?", "Ouvert le 20 oct.", "Transaction", "villa", true, true, TriBureau.MAISON),
    Conversation("papiers", "Quels papiers pour renouveler mon passeport ?", "Ouvert le 12 oct.", "Papiers", "notaire", true, false, TriBureau.PAPIERS),
    Conversation("paiement", "Comment payer un fournisseur à l’étranger ?", "Ouvert le 19 oct.", "Transaction", "change", false, false, TriBureau.ARGENT),
    Conversation("assurance", "Quelle assurance choisir ?", "Ouvert le 19 oct.", "Transaction", null, false, true, TriBureau.PAPIERS),
    Conversation("annonce", "Aide-moi à écrire une annonce", "Ouvert le 18 oct.", "Transaction", "prado", false, false, TriBureau.VOITURE),
    Conversation("voiture", "Quelle voiture fiable pour moins de 4 millions ?", "Ouvert le 18 oct.", "Transaction", "3008", false, false, TriBureau.VOITURE),
    Conversation("restaurant", "Quel matériel pour ouvrir un petit restaurant ?", "Ouvert le 16 oct.", "Transaction", null, false, false, TriBureau.DIVERS),
    Conversation("voyage", "Idées pour un week-end à petit prix", "Ouvert le 14 oct.", "Voyage", "billet", false, true, TriBureau.VOYAGE),
)

private fun conversations(tri: TriBureau): List<Conversation> = when (tri) {
    TriBureau.RECENTES -> CONVERSATIONS
    TriBureau.EPINGLEES -> CONVERSATIONS.filter { it.epinglee }
    TriBureau.A_TOI -> CONVERSATIONS.filter { it.aToi }
    else -> CONVERSATIONS.filter { it.categorie == tri }
}

@Composable
private fun imageAsset(nom: String): ImageBitmap? {
    val context = LocalContext.current
    return remember(nom) {
        runCatching { context.assets.open(nom).use { BitmapFactory.decodeStream(it)?.asImageBitmap() } }.getOrNull()
    }
}

@Composable
fun BureauDemo(modifier: Modifier = Modifier, etatListe: LazyListState = rememberLazyListState()) {
    var tri by remember { mutableStateOf(TriBureau.RECENTES) }
    val densite = LocalDensity.current
    // Barre d'état simulée par le test (62 dp, comme l'iPhone) ; 0 si les marges ne sont pas transmises.
    val haut = with(densite) { WindowInsets.statusBars.getTop(densite).toDp() }
    val lignes = conversations(tri)
    val defile by remember { derivedStateOf { etatListe.firstVisibleItemIndex > 0 } }

    Box(modifier.fillMaxSize().background(BureauCouleurs.fond).testTag("bureau")) {
        LazyColumn(
            state = etatListe,
            modifier = Modifier.fillMaxSize().testTag("bureau-liste"),
            contentPadding = PaddingValues(top = haut, bottom = hautBarreOnglets() + 20.dp),
        ) {
            item(key = "titre") {
                Text(
                    "Bureau",
                    color = BureauCouleurs.encre,
                    fontSize = 34.sp,
                    lineHeight = 41.sp,
                    fontWeight = FontWeight.Bold,
                    modifier = Modifier.padding(start = MARGE, end = MARGE, top = 52.dp, bottom = 8.dp).testTag("bureau-titre"),
                )
            }
            item(key = "principal") {
                Section {
                    val bandeau = imageAsset("bureau-fuzty.jpg")
                    Box(
                        Modifier.fillMaxWidth().height(206.dp).background(Color(0xFFDCDCE2))
                            .semantics { contentDescription = "Fuzti à son bureau" }
                            .testTag("bureau-illustration"),
                    ) {
                        if (bandeau != null) {
                            Image(bandeau, contentDescription = null, contentScale = ContentScale.Crop, modifier = Modifier.fillMaxSize())
                        }
                    }
                    Ligne(
                        hauteurMin = 52.dp,
                        description = "Transactions — une action t’attend",
                        modifier = Modifier.testTag("bureau-transactions"),
                    ) {
                        IconeLigne(IconesBureau.transactions)
                        Spacer(Modifier.width(12.dp))
                        Text("Transactions", color = BureauCouleurs.encre, fontSize = 17.sp, fontWeight = FontWeight.SemiBold, modifier = Modifier.weight(1f))
                        Box(Modifier.size(9.dp).background(BureauCouleurs.rouge, CircleShape))
                        Spacer(Modifier.width(12.dp))
                        Chevron()
                    }
                }
            }
            item(key = "etageres") {
                Section(Modifier.padding(top = 20.dp)) {
                    ETAGERES.forEachIndexed { i, e ->
                        if (i > 0) Filet(debut = MARGE + 28.dp + 12.dp)
                        Ligne(hauteurMin = 52.dp, description = e.titre, modifier = Modifier.testTag("bureau-" + e.id)) {
                            IconeLigne(e.icone)
                            Spacer(Modifier.width(12.dp))
                            Text(e.titre, color = BureauCouleurs.encre, fontSize = 17.sp, maxLines = 1, overflow = TextOverflow.Ellipsis, modifier = Modifier.weight(1f))
                            if (e.compteur.isNotEmpty()) {
                                Text(e.compteur, color = BureauCouleurs.secondaire, fontSize = 17.sp, maxLines = 1)
                                Spacer(Modifier.width(8.dp))
                            }
                            Chevron()
                        }
                    }
                }
            }
            item(key = "conversations-entete") {
                EnTeteConversations(tri, choisir = { tri = it })
            }
            item(key = "conversations") {
                Section(Modifier.testTag("bureau-conversations")) {
                    if (lignes.isEmpty()) {
                        Ligne(hauteurMin = 44.dp, description = null) {
                            Text("Aucune conversation ici pour l’instant.", color = BureauCouleurs.secondaire, fontSize = 17.sp)
                        }
                    }
                    lignes.forEachIndexed { i, c ->
                        if (i > 0) Filet(debut = MARGE + 44.dp + 12.dp)
                        LigneConversation(c)
                    }
                }
            }
        }

        // Défilé : le grand titre est parti, le petit titre centré prend sa place (barre de navigation iOS).
        if (defile) {
            Box(
                Modifier.fillMaxWidth().background(BureauCouleurs.fond.copy(alpha = 0.94f)).padding(top = haut).height(44.dp),
                contentAlignment = Alignment.Center,
            ) {
                Text("Bureau", color = BureauCouleurs.encre, fontSize = 17.sp, fontWeight = FontWeight.SemiBold)
            }
        }
    }
}

@Composable
private fun Section(modifier: Modifier = Modifier, contenu: @Composable () -> Unit) {
    Column(
        modifier
            .padding(horizontal = MARGE)
            .fillMaxWidth()
            .clip(RoundedCornerShape(RAYON_SECTION))
            .background(BureauCouleurs.carte),
    ) { contenu() }
}

@Composable
private fun Ligne(
    hauteurMin: Dp,
    description: String?,
    modifier: Modifier = Modifier,
    contenu: @Composable androidx.compose.foundation.layout.RowScope.() -> Unit,
) {
    Row(
        modifier
            .fillMaxWidth()
            .heightIn(min = hauteurMin)
            .clickable(role = Role.Button, onClick = {})
            .then(if (description != null) Modifier.semantics(mergeDescendants = true) { contentDescription = description } else Modifier)
            .padding(horizontal = MARGE),
        verticalAlignment = Alignment.CenterVertically,
        content = contenu,
    )
}

/** L'icône d'une ligne : glyphe de 22 dp centré dans une colonne de 28 dp (accent). */
@Composable
private fun IconeLigne(icone: ImageVector) {
    Box(Modifier.width(28.dp), contentAlignment = Alignment.Center) {
        Icon(icone, contentDescription = null, tint = BureauCouleurs.accent, modifier = Modifier.size(22.dp))
    }
}

@Composable
private fun Filet(debut: Dp) {
    Box(Modifier.padding(start = debut).fillMaxWidth().height(0.5.dp).background(BureauCouleurs.filet))
}

@Composable
private fun Chevron() {
    Icon(IconesBureau.chevron, contentDescription = null, tint = BureauCouleurs.tertiaire, modifier = Modifier.size(14.dp))
}

/** En-tête « Mes conversations » et le sélecteur de tri (menu des options réelles, comme le Picker .menu d'iOS). */
@Composable
private fun EnTeteConversations(tri: TriBureau, choisir: (TriBureau) -> Unit) {
    var ouvert by remember { mutableStateOf(false) }
    Row(
        Modifier.fillMaxWidth().padding(start = MARGE + MARGE, end = MARGE + 4.dp, top = 28.dp, bottom = 6.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Text("Mes conversations", color = BureauCouleurs.encre, fontSize = 20.sp, fontWeight = FontWeight.SemiBold, modifier = Modifier.weight(1f))
        Box {
            Row(
                Modifier
                    .heightIn(min = 44.dp)
                    .clip(RoundedCornerShape(22.dp))
                    .clickable(role = Role.DropdownList, onClick = { ouvert = true })
                    .semantics(mergeDescendants = true) { contentDescription = "Afficher : " + tri.libelle }
                    .padding(horizontal = 8.dp)
                    .testTag("bureau-tri"),
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(4.dp),
            ) {
                Text(tri.libelle, color = BureauCouleurs.accent, fontSize = 17.sp)
                Icon(IconesBureau.haut_bas, contentDescription = null, tint = BureauCouleurs.accent, modifier = Modifier.size(14.dp))
            }
            DropdownMenu(expanded = ouvert, onDismissRequest = { ouvert = false }) {
                TriBureau.entries.forEach { t ->
                    DropdownMenuItem(
                        text = { Text(t.libelle, fontWeight = if (t == tri) FontWeight.SemiBold else FontWeight.Normal) },
                        onClick = { choisir(t); ouvert = false },
                    )
                }
            }
        }
    }
}

@Composable
private fun LigneConversation(c: Conversation) {
    Ligne(hauteurMin = 64.dp, description = (if (c.epinglee) "Épinglée, " else "") + c.titre + ", " + c.ouvert + " · " + c.nature, modifier = Modifier.testTag("conversation-" + c.id)) {
        val forme = RoundedCornerShape(RAYON_VIGNETTE)
        val image = c.vignette?.let { imageAsset("bureau-vignette-$it.jpg") }
        if (image != null) {
            Image(image, contentDescription = null, contentScale = ContentScale.Crop, modifier = Modifier.size(44.dp).clip(forme))
        } else {
            Box(Modifier.size(44.dp).background(BureauCouleurs.tuile, forme), contentAlignment = Alignment.Center) {
                Icon(IconesBureau.bulle, contentDescription = null, tint = BureauCouleurs.secondaire, modifier = Modifier.size(20.dp))
            }
        }
        Spacer(Modifier.width(12.dp))
        Column(Modifier.weight(1f).padding(vertical = 10.dp), verticalArrangement = Arrangement.spacedBy(2.dp)) {
            Row(verticalAlignment = Alignment.CenterVertically) {
                if (c.epinglee) {
                    Icon(IconesBureau.epingle, contentDescription = null, tint = BureauCouleurs.secondaire, modifier = Modifier.size(13.dp))
                    Spacer(Modifier.width(4.dp))
                }
                Text(c.titre, color = BureauCouleurs.encre, fontSize = 17.sp, maxLines = 1, overflow = TextOverflow.Ellipsis)
            }
            Text(c.ouvert + " · " + c.nature, color = BureauCouleurs.secondaire, fontSize = 15.sp, maxLines = 1, overflow = TextOverflow.Ellipsis)
        }
        Spacer(Modifier.width(8.dp))
        Chevron()
    }
}
