package com.fuzti.app.natif.data.api

import okhttp3.HttpUrl
import okhttp3.HttpUrl.Companion.toHttpUrl

/**
 * Bouchon minimal de l'ApiConfig privé (reference-prive/ApiConfig.kt) : la démo n'a que l'adresse du site, que
 * BarrePrompt.kt utilise pour ses liens. Aucun appel réseau n'est fait par la démo.
 */
object ApiConfig {
    val site: HttpUrl = "https://fuzti.com".toHttpUrl()
}
