package com.fuzti.app.natif.ui.barres

import androidx.compose.animation.AnimatedContent
import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.animateContentSize
import androidx.compose.animation.expandHorizontally
import androidx.compose.animation.expandVertically
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.scaleIn
import androidx.compose.animation.scaleOut
import androidx.compose.animation.shrinkHorizontally
import androidx.compose.animation.shrinkVertically
import androidx.compose.animation.togetherWith
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.BasicTextField
import androidx.compose.foundation.text.KeyboardActions
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Check
import androidx.compose.material3.BottomSheetDefaults
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.DropdownMenu
import androidx.compose.material3.DropdownMenuItem
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.ModalBottomSheet
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.material3.rememberModalBottomSheetState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.key
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.focus.FocusRequester
import androidx.compose.ui.focus.focusRequester
import androidx.compose.ui.focus.onFocusChanged
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.SolidColor
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalFocusManager
import androidx.compose.ui.platform.LocalSoftwareKeyboardController
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.role
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch

/*
 * La barre de saisie de Fuzti, commune à l'Accueil et au chat de Fuzti, reportée à l'identique de l'iOS validé
 * (BarreSaisie.swift, demande du fondateur du 14/12, sur le modèle des apps de ChatGPT et Cursor) :
 * - clavier fermé : une seule ligne, comme avant : +, l'invite, le micro ;
 * - clavier ouvert : la même capsule de verre s'agrandit en deux rangées : en haut le champ (« Écris à Fuzti… », ou
 *   « Continue avec Fuzti… » dans le chat après une réponse) ; en bas +, la puce « Auto Équilibré » (modèle, puis la
 *   réflexion en gris), le micro, et le rond d'envoi (accent cyan, flèche vers le haut) seulement quand du texte est
 *   saisi ;
 * - pendant une réponse de Fuzti, champ vide : le rond devient Stop (carré). Un envoi pendant une réponse ne la coupe
 *   jamais : le message rejoint la file d'attente (FileEnvois.kt), affichée en petites lignes au-dessus de la barre ;
 * - la puce ferme le clavier et ouvre, dans le même geste, la feuille « Configurer » (Modèle, Réflexion, Vitesse,
 *   Réinitialiser, Terminé) ; la barre garde ses deux rangées tant que la feuille est ouverte, et le champ reprend le
 *   clavier à sa fermeture.
 * Pas de bouton d'appel. Composants Material 3 (ModalBottomSheet avec sa poignée, DropdownMenu avec la coche).
 */

/** Le cyan de Fuzti et l'encre posée dessus (accentFuzti et encreSurAccent d'iOS). */
private val accentFuzti = VerreFuzti.accent
private val encreSurAccent = Color(0xFF0B1A33)
/** Le contenu de la barre (blanc sur le verre graphite) et l'invite au contraste secondaire standard (60 %). */
private val contenu = Color.White
private val secondaire = Color.White.copy(alpha = 0.6f)
/** Les fonds discrets des boutons (quaternary d'iOS). */
private val fondDiscret = Color.White.copy(alpha = 0.12f)
/** La feuille : verre graphite translucide (une fenêtre à part ne peut pas flouter l'écran dessous). */
private val fondFeuille = Color(0xFF1E2026).copy(alpha = 0.94f)

/** Identifiants de test de la barre (l'Accueil et le chat gardent les leurs, comme sur iOS). */
data class IdentifiantsBarre(
    val champ: String = "champ-prompt",
    val envoyer: String = "bouton-envoyer",
    val plus: String = "bouton-plus",
    val libelleChamp: String = "Parle à Fuzti",
) {
    companion object {
        val chat = IdentifiantsBarre(champ = "chat-champ", envoyer = "chat-envoyer", plus = "chat-ajouter", libelleChamp = "Ton message à Fuzti")
    }
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun BarreSaisieFuzti(
    saisie: String,
    changerSaisie: (String) -> Unit,
    fond: FondVerre?,
    envoyer: () -> Unit,
    modifier: Modifier = Modifier,
    inviteRepos: String = "Parle à Fuzti…",
    inviteSaisie: String = "Écris à Fuzti…",
    /** Une réponse de Fuzti est en cours d'écriture. */
    reponseEnCours: Boolean = false,
    plusOuvert: Boolean = false,
    microDisponible: Boolean = true,
    ids: IdentifiantsBarre = IdentifiantsBarre(),
    plus: () -> Unit = {},
    micro: () -> Unit = {},
    stop: () -> Unit = {},
) {
    val context = LocalContext.current
    val gestionFocus = LocalFocusManager.current
    val clavier = LocalSoftwareKeyboardController.current
    val demandeFocus = remember { FocusRequester() }
    var focalise by remember { mutableStateOf(false) }
    var configurer by remember { mutableStateOf(false) }
    var reglages by remember { mutableStateOf(ReglagesFuzti.lire(context)) }
    var refocaliser by remember { mutableIntStateOf(0) }
    // Entre la fermeture de la feuille et le retour du focus : la barre garde ses deux rangées, elle ne clignote pas.
    var enRetour by remember { mutableStateOf(false) }

    val tape = saisie.isNotBlank()
    // Clavier ouvert (champ actif), ou feuille « Configurer » ouverte par-dessus : deux rangées.
    val deploye = focalise || configurer || enRetour
    val forme = RoundedCornerShape(24.dp)

    // À la fermeture de la feuille, le champ reprend le focus et le clavier (une fois la fenêtre de la feuille partie).
    LaunchedEffect(refocaliser) {
        if (refocaliser > 0) {
            delay(120)
            runCatching { demandeFocus.requestFocus() }
            clavier?.show()
            enRetour = false
        }
    }

    // Une seule transition : le clavier descend pendant que la feuille monte ; `configurer` maintient `deploye`, la
    // barre ne retombe pas en une ligne.
    fun ouvrirConfigurer() {
        configurer = true
        gestionFocus.clearFocus()
        clavier?.hide()
    }

    Column(
        modifier
            .fillMaxWidth()
            .heightIn(min = VerreFuzti.hauteurPrompt)
            .verreGraphite(fond, forme)
            .testTag("capsule-prompt")
            .animateContentSize()
            .padding(horizontal = 6.dp, vertical = 6.dp),
        verticalArrangement = Arrangement.spacedBy(8.dp),
    ) {
        // Le champ garde sa place dans la composition d'un état à l'autre (les boutons de la ligne apparaissent et
        // disparaissent autour de lui) : il garde le focus, le clavier ne se referme pas.
        Row(Modifier.fillMaxWidth().heightIn(min = 36.dp), verticalAlignment = Alignment.CenterVertically) {
            AnimatedVisibility(visible = !deploye, enter = fadeIn() + expandHorizontally(), exit = fadeOut() + shrinkHorizontally()) {
                BoutonPlus(plusOuvert, ids, plus, Modifier.padding(end = 4.dp))
            }
            BasicTextField(
                value = saisie,
                onValueChange = changerSaisie,
                textStyle = TextStyle(color = contenu, fontSize = 17.sp, lineHeight = 22.sp),
                cursorBrush = SolidColor(accentFuzti),
                maxLines = 5,
                keyboardOptions = KeyboardOptions(imeAction = ImeAction.Send),
                keyboardActions = KeyboardActions(onSend = { envoyer() }),
                modifier = Modifier
                    .weight(1f)
                    .padding(horizontal = 4.dp, vertical = 7.dp)
                    .focusRequester(demandeFocus)
                    .onFocusChanged { focalise = it.isFocused }
                    .testTag(ids.champ)
                    .semantics { contentDescription = ids.libelleChamp },
                decorationBox = { champ ->
                    Box(contentAlignment = Alignment.CenterStart) {
                        // Invite au contraste secondaire standard (60 % du contenu), pas plus pâle.
                        if (saisie.isEmpty()) Text(if (deploye) inviteSaisie else inviteRepos, color = secondaire, fontSize = 17.sp, maxLines = 1)
                        champ()
                    }
                },
            )
            AnimatedVisibility(visible = !deploye, enter = fadeIn() + expandHorizontally(), exit = fadeOut() + shrinkHorizontally()) {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    BoutonMicro(microDisponible, micro)
                    Rond(tape, reponseEnCours, ids, envoyer, stop)
                }
            }
        }
        AnimatedVisibility(visible = deploye, enter = fadeIn() + expandVertically(), exit = fadeOut() + shrinkVertically()) {
            Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                BoutonPlus(plusOuvert, ids, plus)
                Puce(reglages) { ouvrirConfigurer() }
                Spacer(Modifier.weight(1f))
                BoutonMicro(microDisponible, micro)
                Rond(tape, reponseEnCours, ids, envoyer, stop)
            }
        }
    }

    // Le clavier reste fermé tant que la feuille et ses menus sont ouverts (aucun champ dans la feuille) ; il revient à
    // sa fermeture.
    if (configurer) {
        FeuilleConfigurer(
            valeurs = reglages,
            changer = { v -> reglages = v; ReglagesFuzti.ecrire(context, v) },
            fermer = {
                if (configurer) {
                    enRetour = true
                    configurer = false
                    refocaliser++
                }
            },
        )
    }
}

// Les boutons

@Composable
private fun BoutonPlus(ouvert: Boolean, ids: IdentifiantsBarre, action: () -> Unit, modifier: Modifier = Modifier) {
    IconButton(onClick = action, modifier = modifier.size(36.dp).background(fondDiscret, CircleShape).testTag(ids.plus)) {
        Icon(if (ouvert) IconesFuzti.fermer else IconesFuzti.plus, contentDescription = if (ouvert) "Fermer le menu" else "Ajouter", tint = contenu, modifier = Modifier.size(20.dp))
    }
}

@Composable
private fun BoutonMicro(disponible: Boolean, action: () -> Unit) {
    IconButton(onClick = action, enabled = disponible, modifier = Modifier.size(36.dp).testTag("micro")) {
        Icon(IconesFuzti.micro, contentDescription = "Dicter à Fuzti", tint = contenu.copy(alpha = if (disponible) 1f else 0.4f), modifier = Modifier.size(18.dp))
    }
}

/** Le rond d'envoi (seulement avec du texte), ou Stop pendant une réponse quand le champ est vide. */
@Composable
private fun Rond(tape: Boolean, reponseEnCours: Boolean, ids: IdentifiantsBarre, envoyer: () -> Unit, stop: () -> Unit) {
    val mode = when {
        tape -> 1
        reponseEnCours -> 2
        else -> 0
    }
    AnimatedContent(
        targetState = mode,
        transitionSpec = { (scaleIn(initialScale = 0.6f) + fadeIn()) togetherWith (scaleOut(targetScale = 0.6f) + fadeOut()) },
        contentAlignment = Alignment.Center,
        label = "rond",
    ) { m ->
        when (m) {
            1 -> IconButton(
                onClick = envoyer,
                modifier = Modifier.padding(start = 4.dp).size(34.dp).background(accentFuzti, CircleShape).testTag(ids.envoyer),
            ) {
                Icon(IconesFuzti.flecheHaut, contentDescription = if (reponseEnCours) "Mettre en file d’attente" else "Envoyer", tint = encreSurAccent, modifier = Modifier.size(18.dp))
            }
            2 -> IconButton(
                onClick = stop,
                modifier = Modifier.padding(start = 4.dp).size(34.dp).background(accentFuzti, CircleShape).testTag("bouton-stop"),
            ) {
                Icon(IconesFuzti.stop, contentDescription = "Arrêter la réponse", tint = encreSurAccent, modifier = Modifier.size(13.dp))
            }
            else -> Spacer(Modifier.size(0.dp))
        }
    }
}

/** La puce : le modèle, puis la réflexion en gris (« Auto Équilibré ») ; elle ouvre la feuille « Configurer ». */
@Composable
private fun Puce(reglages: ReglagesFuzti.Valeurs, ouvrir: () -> Unit) {
    val reflexion = ReglagesFuzti.nom(ReglagesFuzti.effortNormalise(reglages.effort), ReglagesFuzti.efforts)
    val description = "Configurer : " + ReglagesFuzti.nom(reglages.modele, ReglagesFuzti.modeles) + ", " + reflexion
    Row(
        Modifier
            .height(32.dp)
            .clip(RoundedCornerShape(16.dp))
            .background(fondDiscret)
            .clickable(onClick = ouvrir)
            .semantics { contentDescription = description; role = Role.Button }
            .testTag("puce-modele")
            .padding(horizontal = 12.dp),
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = Arrangement.spacedBy(5.dp),
    ) {
        Text(ReglagesFuzti.modeleCourt(reglages.modele), color = contenu, fontSize = 15.sp, fontWeight = FontWeight.Medium, maxLines = 1)
        Text(reflexion, color = secondaire, fontSize = 15.sp, fontWeight = FontWeight.Medium, maxLines = 1)
    }
}

// La file d'attente (au-dessus de la barre)

/**
 * Les messages en attente : une petite ligne de verre chacun, le texte tronqué sur une ligne et une croix pour
 * l'annuler. Toucher une ligne quand aucune réponse n'est en cours l'envoie tout de suite (après un Stop, la file attend).
 */
@Composable
fun FileAttenteFuzti(
    file: List<MessageEnFile>,
    fond: FondVerre?,
    reponseEnCours: Boolean,
    annuler: (String) -> Unit,
    envoyerMaintenant: (String) -> Unit,
    modifier: Modifier = Modifier,
) {
    Column(modifier.fillMaxWidth().animateContentSize(), verticalArrangement = Arrangement.spacedBy(4.dp)) {
        file.forEach { m ->
            key(m.id) {
                Row(
                    Modifier
                        .fillMaxWidth()
                        .heightIn(min = 34.dp)
                        .verreGraphite(fond, RoundedCornerShape(17.dp))
                        .testTag("file-message")
                        .padding(start = 12.dp, end = 2.dp),
                    verticalAlignment = Alignment.CenterVertically,
                ) {
                    Row(
                        Modifier
                            .weight(1f)
                            .clickable(enabled = !reponseEnCours) { envoyerMaintenant(m.id) }
                            .semantics { contentDescription = "En attente : " + m.texte }
                            .padding(vertical = 8.dp),
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(8.dp),
                    ) {
                        Icon(if (reponseEnCours) IconesFuzti.horloge else IconesFuzti.flecheCercle, contentDescription = null, tint = secondaire, modifier = Modifier.size(14.dp))
                        Text(m.texte, color = contenu, fontSize = 13.sp, maxLines = 1, overflow = TextOverflow.Ellipsis)
                    }
                    IconButton(onClick = { annuler(m.id) }, modifier = Modifier.size(32.dp).testTag("file-annuler")) {
                        Icon(IconesFuzti.fermer, contentDescription = "Retirer de la file d’attente", tint = secondaire, modifier = Modifier.size(14.dp))
                    }
                }
            }
        }
    }
}

// La feuille « Configurer »

/**
 * Feuille Material 3 avec sa poignée, en verre graphite translucide : trois lignes dont chacune ouvre un menu (coche
 * sur le choix), « Réinitialiser » et « Terminé ». Aucun champ dedans : le clavier ne la pousse jamais, elle garde sa
 * hauteur.
 */
@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun FeuilleConfigurer(valeurs: ReglagesFuzti.Valeurs, changer: (ReglagesFuzti.Valeurs) -> Unit, fermer: () -> Unit) {
    val etatFeuille = rememberModalBottomSheetState(skipPartiallyExpanded = true)
    val portee = rememberCoroutineScope()
    ModalBottomSheet(
        onDismissRequest = fermer,
        sheetState = etatFeuille,
        containerColor = fondFeuille,
        contentColor = contenu,
        dragHandle = { BottomSheetDefaults.DragHandle(color = Color.White.copy(alpha = 0.35f)) },
    ) {
        Column(
            Modifier
                .fillMaxWidth()
                .testTag("feuille-configurer")
                .padding(horizontal = 20.dp)
                .padding(bottom = 12.dp),
            verticalArrangement = Arrangement.spacedBy(14.dp),
        ) {
            Text(
                "Configurer",
                color = contenu,
                fontSize = 17.sp,
                fontWeight = FontWeight.SemiBold,
                textAlign = TextAlign.Center,
                modifier = Modifier.fillMaxWidth().semantics { heading() },
            )
            Column(Modifier.fillMaxWidth().clip(RoundedCornerShape(14.dp)).background(Color.White.copy(alpha = 0.07f))) {
                LigneReglage("Modèle", IconesFuzti.etincelle, ReglagesFuzti.modeles, valeurs.modele, "reglage-modele") { changer(valeurs.copy(modele = it)) }
                HorizontalDivider(color = Color.White.copy(alpha = 0.08f), modifier = Modifier.padding(start = 46.dp))
                LigneReglage("Réflexion", IconesFuzti.ampoule, ReglagesFuzti.efforts, ReglagesFuzti.effortNormalise(valeurs.effort), "reglage-reflexion") { changer(valeurs.copy(effort = it)) }
                HorizontalDivider(color = Color.White.copy(alpha = 0.08f), modifier = Modifier.padding(start = 46.dp))
                LigneReglage("Vitesse", IconesFuzti.eclair, ReglagesFuzti.vitesses, valeurs.vitesse, "reglage-vitesse") { changer(valeurs.copy(vitesse = it)) }
            }
            Box(Modifier.fillMaxWidth().clip(RoundedCornerShape(14.dp)).background(Color.White.copy(alpha = 0.07f))) {
                TextButton(
                    onClick = { changer(ReglagesFuzti.Valeurs()) },
                    colors = ButtonDefaults.textButtonColors(contentColor = accentFuzti),
                    modifier = Modifier.padding(horizontal = 4.dp).testTag("reglages-reinitialiser"),
                ) { Text("Réinitialiser", fontSize = 16.sp) }
            }
            // « Terminé » : la grande capsule du bas, en verre neutre clair (blanc, texte noir), pas l'accent cyan.
            Button(
                onClick = { portee.launch { etatFeuille.hide() }.invokeOnCompletion { fermer() } },
                shape = RoundedCornerShape(50),
                colors = ButtonDefaults.buttonColors(containerColor = Color.White.copy(alpha = 0.88f), contentColor = Color.Black),
                modifier = Modifier.fillMaxWidth().height(52.dp).testTag("reglages-termine"),
            ) { Text("Terminé", fontSize = 17.sp, fontWeight = FontWeight.SemiBold) }
        }
    }
}

@Composable
private fun LigneReglage(
    titre: String,
    icone: ImageVector,
    options: List<ReglagesFuzti.Option>,
    choix: String,
    tag: String,
    choisir: (String) -> Unit,
) {
    var ouvert by remember { mutableStateOf(false) }
    Box {
        Row(
            Modifier
                .fillMaxWidth()
                .heightIn(min = 50.dp)
                .clickable { ouvert = true }
                .testTag(tag)
                .padding(horizontal = 14.dp, vertical = 10.dp),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            Icon(icone, contentDescription = null, tint = contenu, modifier = Modifier.size(20.dp))
            Spacer(Modifier.width(12.dp))
            Text(titre, color = contenu, fontSize = 16.sp, modifier = Modifier.weight(1f))
            Spacer(Modifier.width(8.dp))
            Text(ReglagesFuzti.nom(choix, options), color = secondaire, fontSize = 16.sp, maxLines = 1)
            Spacer(Modifier.width(6.dp))
            Icon(IconesFuzti.chevronsHautBas, contentDescription = null, tint = Color.White.copy(alpha = 0.35f), modifier = Modifier.size(14.dp))
        }
        DropdownMenu(expanded = ouvert, onDismissRequest = { ouvert = false }) {
            options.forEach { o ->
                DropdownMenuItem(
                    text = {
                        Column {
                            Text(o.nom, style = MaterialTheme.typography.bodyLarge)
                            o.aide?.let { Text(it, style = MaterialTheme.typography.bodySmall, color = MaterialTheme.colorScheme.onSurfaceVariant) }
                        }
                    },
                    onClick = { choisir(o.id); ouvert = false },
                    leadingIcon = {
                        Box(Modifier.size(20.dp)) {
                            if (o.id == choix) Icon(Icons.Filled.Check, contentDescription = "Choisi", modifier = Modifier.size(20.dp))
                        }
                    },
                )
            }
        }
    }
}
