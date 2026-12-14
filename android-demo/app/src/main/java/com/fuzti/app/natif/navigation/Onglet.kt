package com.fuzti.app.natif.navigation

/**
 * Les 5 onglets de la barre, dans l'ordre et avec les libellés de l'app iOS
 * (enum Onglet de code/app-native/ios-swiftui/Fuzti/App/FuztiApp.swift) et de fuzti.com/personal.
 */
enum class Onglet(val route: String, val libelle: String) {
    ACCUEIL("accueil", "Accueil"),
    BUREAU("bureau", "Bureau"),
    MESSAGES("messages", "Messages"),
    WALLET("wallet", "Wallet"),
    PROFIL("profil", "Profil");

    companion object {
        val parDefaut = ACCUEIL
        fun depuisRoute(route: String?): Onglet? = entries.firstOrNull { it.route == route }
    }
}

/** Écrans poussés au-dessus des onglets (pile de FuztiApp.swift : trouver, recherches, vendre…). */
object Destinations {
    /** Le Marché : recherche d'annonces (TrouverView sur iOS, /personal/marche sur le site). */
    const val TROUVER = "trouver"

    /** Le Marché avec une requête (chaîne TV, lien profond). */
    const val TROUVER_MODELE = "trouver?q={q}"

    /** Un fil de la messagerie ouvert. */
    const val FIL_MODELE = "fil/{id}?titre={titre}"

    /** Liens profonds acceptés, mêmes clés que FuztiApp.swift (fuzti://<clé>). */
    val liensProfonds: Map<String, String> = mapOf(
        "accueil" to Onglet.ACCUEIL.route,
        "bureau" to Onglet.BUREAU.route,
        "messages" to Onglet.MESSAGES.route,
        "wallet" to Onglet.WALLET.route,
        "profil" to Onglet.PROFIL.route,
        "trouver" to TROUVER,
    )
}
