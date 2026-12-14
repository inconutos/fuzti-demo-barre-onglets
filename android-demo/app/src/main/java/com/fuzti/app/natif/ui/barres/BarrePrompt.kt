package com.fuzti.app.natif.ui.barres

import android.content.Intent
import android.speech.RecognizerIntent
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.ime
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.LocalFocusManager
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.fuzti.app.natif.data.api.ApiConfig
import com.fuzti.app.natif.ui.ecrans.ouvrirDansNavigateur

/*
 * « Parle à Fuzti… » de l'Accueil, reporté de l'iOS validé (Accueil.swift, BarreSaisie.swift) et identique au site
 * (barres-ios26.css) : la barre de saisie commune (BarreSaisie.kt) :
 * - au repos, une seule ligne de 48 dp : +, le texte vivant, le micro ; pas de bouton d'appel ;
 * - pendant la saisie (champ focalisé, clavier sorti), la capsule s'agrandit en deux rangées : le champ, puis +, la
 *   puce « Auto Équilibré » (feuille « Configurer »), le micro et le rond d'envoi ;
 * - même verre et même longueur que la barre d'onglets (21 dp des bords), 8 dp au-dessus d'elle, ou 8 dp au-dessus du
 *   clavier : le clavier recouvre la barre d'onglets et ne fait rien sauter (imePadding natif, rien d'autre ne bouge).
 * L'app Android n'a pas encore le chat natif d'iOS : l'envoi ouvre la conversation de Fuzti du site
 * (/personal/lowkey?q=…, le lien déjà utilisé par les chaînes TV). Aucune réponse ne s'écrit donc sur l'Accueil :
 * `reponseEnCours` reste false. Les réglages (modèle, réflexion, vitesse) sont gardés sur l'appareil (ReglagesFuzti.kt).
 */

/** La conversation de Fuzti du site, avec la phrase tapée ou dictée. */
fun lienConversation(texte: String): String =
    ApiConfig.site.newBuilder().addPathSegments("personal/lowkey").addQueryParameter("q", texte).build().toString()

/** Distance entre le bas de l'écran et le bas de « Parle à Fuzti… » : 8 dp au-dessus du clavier ou de la barre d'onglets. */
@Composable
fun basBarrePrompt(): Dp {
    val densite = LocalDensity.current
    val clavier = with(densite) { WindowInsets.ime.getBottom(densite).toDp() }
    return maxOf(clavier, hautBarreOnglets()) + VerreFuzti.ecart
}

@Composable
fun BarrePrompt(fond: FondVerre?, ouvrirMarche: (String) -> Unit, modifier: Modifier = Modifier, reponseEnCours: Boolean = false) {
    val context = LocalContext.current
    val focus = LocalFocusManager.current
    var saisie by rememberSaveable { mutableStateOf("") }
    var plusOuvert by remember { mutableStateOf(false) }

    fun envoyer(texte: String) {
        val t = texte.trim()
        if (t.isEmpty()) return
        saisie = ""
        focus.clearFocus()
        ouvrirDansNavigateur(context, lienConversation(t))
    }

    // La dictée du système (comme la dictée d'iOS) ; sans reconnaissance vocale sur l'appareil, le micro reste inactif.
    val dictee = rememberLauncherForActivityResult(ActivityResultContracts.StartActivityForResult()) { r ->
        val dit = r.data?.getStringArrayListExtra(RecognizerIntent.EXTRA_RESULTS)?.firstOrNull()?.trim().orEmpty()
        if (dit.isNotEmpty()) envoyer(dit)
    }
    val intentionDictee = remember {
        Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH)
            .putExtra(RecognizerIntent.EXTRA_LANGUAGE_MODEL, RecognizerIntent.LANGUAGE_MODEL_FREE_FORM)
            .putExtra(RecognizerIntent.EXTRA_PROMPT, "Parle à Fuzti…")
    }
    val dicteeDisponible = remember { intentionDictee.resolveActivity(context.packageManager) != null }

    Column(modifier.fillMaxWidth().padding(bottom = basBarrePrompt())) {
        // Le menu + : au-dessus de la barre, à gauche, à 4 dp (fb-pop du site, menus d'Accueil.swift).
        if (plusOuvert) MenuVerre(fond) {
            LigneMenu("Connecteurs", "brancher tes apps et assistants") { plusOuvert = false; ouvrirDansNavigateur(context, ApiConfig.site.resolve("/personal/reglages/connecteurs").toString()) }
            LigneMenu("Plugins", "ajouter des fonctions toutes prêtes") { plusOuvert = false; ouvrirDansNavigateur(context, ApiConfig.site.resolve("/personal/reglages/connecteurs").toString()) }
            LigneMenu("Créer avec Fuzti", "images, vidéos, documents") { plusOuvert = false; envoyer("Crée avec moi") }
            LigneMenu("Trouver sur le Marché", null) { plusOuvert = false; ouvrirMarche("") }
        }
        BarreSaisieFuzti(
            saisie = saisie,
            changerSaisie = { saisie = it },
            fond = fond,
            envoyer = { envoyer(saisie) },
            modifier = Modifier.padding(horizontal = VerreFuzti.margeBarre),
            reponseEnCours = reponseEnCours,
            plusOuvert = plusOuvert,
            microDisponible = dicteeDisponible,
            plus = { plusOuvert = !plusOuvert },
            micro = { if (dicteeDisponible) runCatching { dictee.launch(intentionDictee) } },
        )
    }
}

@Composable
private fun MenuVerre(fond: FondVerre?, lignes: @Composable () -> Unit) {
    Column(
        Modifier
            .padding(start = VerreFuzti.margeBarre, bottom = 4.dp)
            .width(260.dp)
            .verreGraphite(fond, RoundedCornerShape(22.dp))
            .padding(vertical = 8.dp),
    ) { lignes() }
}

@Composable
private fun LigneMenu(titre: String, indice: String?, choisi: Boolean = false, action: () -> Unit) {
    Row(
        Modifier.fillMaxWidth().heightIn(min = 44.dp).clickable(onClick = action).padding(horizontal = 14.dp, vertical = 6.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Column(Modifier.weight(1f)) {
            Text(titre, color = Color.White, fontSize = 15.sp, fontWeight = FontWeight.Medium)
            if (indice != null) Text(indice, color = Color.White.copy(alpha = 0.6f), fontSize = 12.sp)
        }
        if (choisi) { Spacer(Modifier.width(8.dp)); Text("✓", color = VerreFuzti.accent, fontSize = 15.sp) }
    }
}
