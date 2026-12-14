package com.fuzti.app.natif.ui.ecrans

import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.lifecycle.viewmodel.compose.viewModel
import com.fuzti.app.natif.data.api.FuztiApiClient
import com.fuzti.app.natif.data.api.Lecture
import com.fuzti.app.natif.data.auth.AuthRepository
import com.fuzti.app.natif.data.config.AppConfigRepository
import com.fuzti.app.natif.data.messages.Fil
import com.fuzti.app.natif.i18n.Langue
import com.fuzti.app.natif.ui.barres.BarrePrompt
import com.fuzti.app.natif.ui.barres.LocalBasOnglets
import com.fuzti.app.natif.ui.barres.VerreFuzti
import com.fuzti.app.natif.ui.barres.capturerFond
import com.fuzti.app.natif.ui.barres.rememberFondVerre
import kotlinx.coroutines.launch

/** Accueil : compteur « Mes recherches · N », accès au Marché et chaînes TV pilotées par GET /api/personal/app-config. */
@Composable
fun AccueilEcran(client: FuztiApiClient, configuration: AppConfigRepository = AppConfigRepository.partage, ouvrirMarche: (String) -> Unit) {
    val vm: EcranViewModel = viewModel(key = "accueil") { EcranViewModel { client.statutAccueil() } }
    val etatConfig by configuration.etat.collectAsState()
    // 14/12 (report de l'iOS validé) : « Parle à Fuzti… » flotte au-dessus de la barre d'onglets, dans le même verre.
    // Le décor de l'Accueil est capturé à part (le verre ne peut pas se flouter lui-même) ; le clavier ne pousse que
    // la barre : la télé et la page ne bougent pas.
    val fond = rememberFondVerre()
    Box(Modifier.fillMaxSize()) {
        Box(Modifier.fillMaxSize().capturerFond(fond)) {
            CompositionLocalProvider(LocalBasOnglets provides LocalBasOnglets.current + VerreFuzti.hauteurPrompt + VerreFuzti.ecart) {
                EcranMince(Langue.t("Accueil", "Home"), vm, entete = {
                    BoutonMarine(Langue.t("Trouver sur le Marché", "Find on the Market"), action = { ouvrirMarche("") })
                    ChainesTv(client, etatConfig.config.tvChannels, ouvrirMarche)
                }) { o ->
                    val n = Lecture.nombreRecherches(o)
                    val t = Langue.t("Mes recherches", "My searches")
                    CarteFuzti { Text(if (n != null) "$t · $n" else t, style = MaterialTheme.typography.titleMedium) }
                }
            }
        }
        // Aucune réponse de Fuzti ne s'écrit sur l'Accueil (l'envoi ouvre la conversation du site) : pas de Stop ni de file.
        BarrePrompt(fond = fond, ouvrirMarche = ouvrirMarche, modifier = Modifier.align(Alignment.BottomStart), reponseEnCours = false)
    }
}

/** Bureau : les tiroirs réels (GET /personal/lowkey/tiroirs). */
@Composable
fun BureauEcran(client: FuztiApiClient) {
    val vm: EcranViewModel = viewModel(key = "bureau") { EcranViewModel { client.tiroirs() } }
    EcranMince("Bureau", vm) { o -> ListeSimple(Lecture.tiroirs(o), "Aucun tiroir pour le moment.") }
}

/** Messages : la liste réelle des fils (GET /personal/messages/fils) ; le tap ouvre le fil (lecture et envoi). */
@Composable
fun MessagesEcran(client: FuztiApiClient, ouvrirFil: (Fil) -> Unit = {}) {
    ListeFils(client, ouvrirFil)
}

/** Wallet : l'aperçu du solde (POST /personal/paiements/solde {devise}), lecture seule. */
@Composable
fun WalletEcran(client: FuztiApiClient) {
    val vm: EcranViewModel = viewModel(key = "wallet") { EcranViewModel { client.walletApercu("XOF") } }
    EcranMince("Wallet", vm) { o ->
        CarteFuzti {
            o.keys.sorted().take(8).forEach { cle -> Text(cle, style = MaterialTheme.typography.bodyMedium) }
        }
    }
}

/** Profil : prénom, nom, devise, pays, ville (GET /personal/accueil/profil), puis connexion ou déconnexion. */
@Composable
fun ProfilEcran(client: FuztiApiClient, auth: AuthRepository = AuthRepository.partage) {
    val vm: EcranViewModel = viewModel(key = "profil") { EcranViewModel { client.profil() } }
    val session by auth.etat.collectAsState()
    val portee = rememberCoroutineScope()
    var erreur by remember { mutableStateOf<String?>(null) }
    EcranMince(Langue.t("Profil", "Profile"), vm, entete = {
        if (session.connecte) {
            BoutonMarine(Langue.t("Se déconnecter", "Sign out")) {
                portee.launch {
                    erreur = if (auth.deconnecter()) null else Langue.t("La déconnexion n’a pas abouti. Réessaie.", "Sign-out did not complete. Try again.")
                }
            }
        } else {
            BoutonMarine(Langue.t("Se connecter", "Sign in")) { auth.demanderConnexion() }
        }
        erreur?.let { Text(it, color = Color.White) }
    }) { o ->
        val nom = listOfNotNull(Lecture.texte(o, "prenom"), Lecture.texte(o, "nom")).joinToString(" ")
        val lieu = listOfNotNull(Lecture.texte(o, "ville"), Lecture.texte(o, "pays")).joinToString(", ")
        CarteFuzti {
            Text(nom.ifBlank { Langue.t("Mon compte", "My account") }, style = MaterialTheme.typography.titleMedium)
            if (lieu.isNotBlank()) Text(lieu, style = MaterialTheme.typography.bodyMedium)
            Lecture.texte(o, "devise")?.let { Text(Langue.t("Devise : ", "Currency: ") + it, style = MaterialTheme.typography.bodyMedium) }
        }
    }
}

/** Marché : recherche réelle (GET /api/coeur/recherche), filtres d'app-config, fiches titre, prix, ville, photo. */
@Composable
fun MarcheEcran(client: FuztiApiClient, configuration: AppConfigRepository = AppConfigRepository.partage, qInitial: String = "") {
    MarcheInteractif(client, configuration, qInitial)
}
