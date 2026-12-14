package com.fuzti.app.natif.ui.barres

import android.content.Context

/*
 * Les réglages de la conversation avec Fuzti, reportés de l'iOS validé (BarreSaisie.swift › ReglagesFuzti) : gardés
 * sur l'appareil (SharedPreferences) et partagés par l'Accueil et le chat de Fuzti. Mêmes clés, mêmes valeurs et mêmes
 * défauts qu'iOS ; les anciennes valeurs de la réflexion (normal, poussee) sont ramenées à celles du chat.
 */
object ReglagesFuzti {
    /** Le fichier de préférences déjà utilisé par l'ancienne barre (« modele », « effort »). */
    const val PREFS = "fuzti-chat"
    const val cleModele = "fz.chat.modele"
    const val cleEffort = "fz.effort"
    const val cleVitesse = "fz.chat.vitesse"

    /** Clés de l'ancienne barre Android, relues une fois si les nouvelles sont absentes. */
    private const val ancienneCleModele = "modele"
    private const val ancienneCleEffort = "effort"

    const val modeleDefaut = "fuzti-auto"
    const val effortDefaut = "equilibre"
    const val vitesseDefaut = "standard"

    data class Option(val id: String, val nom: String, val aide: String? = null)

    /** Les trois réglages courants. */
    data class Valeurs(
        val modele: String = modeleDefaut,
        val effort: String = effortDefaut,
        val vitesse: String = vitesseDefaut,
    )

    /** Le menu « Auto » de prod (reglages.ts › IA_MODEL_LABEL du site). */
    val modeles: List<Option> = listOf(
        Option("fuzti-auto", "Fuzti Auto", "par défaut"),
        Option("chatgpt", "GPT"),
        Option("claude", "Claude"),
        Option("grok", "Grok"),
        Option("gemini", "Gemini"),
        Option("deepseek", "DeepSeek"),
    )

    /** La réflexion de prod (chat-prefs.ts › EFFORTS du site). */
    val efforts: List<Option> = listOf(
        Option("rapide", "Rapide"),
        Option("equilibre", "Équilibré"),
        Option("approfondi", "Approfondi"),
    )

    val vitesses: List<Option> = listOf(
        Option("standard", "Standard", "Usage normal"),
        Option("rapide", "Rapide", "Usage accru"),
    )

    fun nom(id: String, options: List<Option>): String =
        options.firstOrNull { it.id == id }?.nom ?: options.firstOrNull()?.nom.orEmpty()

    /** Le modèle sur la puce : « Auto » pour Fuzti Auto, sinon son nom. */
    fun modeleCourt(id: String): String = if (id == modeleDefaut) "Auto" else nom(id, modeles)

    /** Anciennes valeurs de la réflexion (normal, poussee) ramenées à celles du chat (effortNormalise d'iOS). */
    fun effortNormalise(id: String): String = when (id) {
        "rapide" -> "rapide"
        "approfondi", "poussee" -> "approfondi"
        else -> "equilibre"
    }

    /** Lecture sans Android (testable) : `lecture` rend la valeur d'une clé, ou null si elle est absente. */
    fun lire(lecture: (String) -> String?): Valeurs {
        val modele = lecture(cleModele) ?: lecture(ancienneCleModele) ?: modeleDefaut
        val effort = lecture(cleEffort) ?: lecture(ancienneCleEffort) ?: effortDefaut
        val vitesse = lecture(cleVitesse) ?: vitesseDefaut
        return Valeurs(
            modele = if (modeles.any { it.id == modele }) modele else modeleDefaut,
            effort = effortNormalise(effort),
            vitesse = if (vitesses.any { it.id == vitesse }) vitesse else vitesseDefaut,
        )
    }

    fun lire(context: Context): Valeurs {
        val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        return lire { cle -> prefs.getString(cle, null) }
    }

    fun ecrire(context: Context, valeurs: Valeurs) {
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit()
            .putString(cleModele, valeurs.modele)
            .putString(cleEffort, valeurs.effort)
            .putString(cleVitesse, valeurs.vitesse)
            .apply()
    }
}
