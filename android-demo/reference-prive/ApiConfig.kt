package com.fuzti.app.natif.data.api

import com.fuzti.app.natif.BuildConfig
import okhttp3.HttpUrl
import okhttp3.HttpUrl.Companion.toHttpUrl
import okhttp3.HttpUrl.Companion.toHttpUrlOrNull

/**
 * Où l'app parle au serveur (APIConfig.swift) :
 * - site : les pages web ouvertes dans le navigateur (légal, inscription, mot de passe oublié) ;
 * - api : les routes JSON (aujourd'hui https://fuzti.com, demain un hôte dédié, décision 0011).
 * L'hôte d'API se règle par BuildConfig.FZ_API_BASE ; seules les adresses https de fuzti.com sont acceptées.
 */
object ApiConfig {
    val site: HttpUrl = "https://fuzti.com".toHttpUrl()

    val api: HttpUrl by lazy { valide(BuildConfig.FZ_API_BASE) ?: site }

    /** Garde-fou : https, hôte fuzti.com ou sous-domaine, sans chemin ni identifiants. */
    fun valide(brut: String?): HttpUrl? {
        val u = brut?.trim()?.toHttpUrlOrNull() ?: return null
        val h = u.host.lowercase()
        if (u.scheme != "https") return null
        if (h != "fuzti.com" && !h.endsWith(".fuzti.com")) return null
        if (u.username.isNotEmpty() || u.password.isNotEmpty()) return null
        if (u.encodedPath != "/" || u.port != 443) return null
        return ("https://" + h).toHttpUrl()
    }
}
