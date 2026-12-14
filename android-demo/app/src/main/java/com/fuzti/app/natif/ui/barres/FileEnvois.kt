package com.fuzti.app.natif.ui.barres

import java.util.UUID
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow

/** Un message écrit pendant une réponse de Fuzti : il attend sa fin pour partir. */
data class MessageEnFile(val texte: String, val id: String = UUID.randomUUID().toString())

/*
 * La file d'attente du chat de Fuzti, reportée de l'iOS validé (ChatViewModel.swift › file, retirerDeFile,
 * envoyerMaintenant, suivantDeFile, finir) : une réponse n'est jamais coupée par un envoi ; le message rejoint la file
 * et part tout seul à la fin de la réponse, l'un après l'autre. Seul Stop arrête la réponse ; la file reste alors en
 * attente jusqu'à la fin de la réponse suivante, ou jusqu'au toucher d'une ligne. Une nouvelle conversation (ou
 * l'ouverture d'une autre) vide la file.
 *
 * Sans Android ni Compose (testable en JVM). L'écran qui tient la conversation fournit `lancer` : il démarre le tour
 * (la requête vers Fuzti) et rend true si un tour a bien démarré ; il appelle `finir()` à la fin de la réponse et
 * `arreter()` sur Stop (après avoir annulé sa requête).
 */
class FileEnvoisFuzti(
    private val lancer: (String) -> Boolean,
    private val longueurMax: Int = 4000,
) {
    data class Etat(val enCours: Boolean = false, val file: List<MessageEnFile> = emptyList())

    private val etatInterne = MutableStateFlow(Etat())
    val etat: StateFlow<Etat> = etatInterne.asStateFlow()

    val enCours: Boolean get() = etatInterne.value.enCours
    val file: List<MessageEnFile> get() = etatInterne.value.file

    /** Envoie un message ; pendant une réponse, il va dans la file (jamais deux tours à la fois). */
    fun envoyer(brut: String) {
        val texte = brut.trim().take(longueurMax)
        if (texte.isEmpty()) return
        if (enCours) {
            etatInterne.value = etatInterne.value.copy(file = file + MessageEnFile(texte))
            return
        }
        etatInterne.value = etatInterne.value.copy(enCours = true)
        if (!lancer(texte)) etatInterne.value = etatInterne.value.copy(enCours = false)
    }

    /** Fin normale d'une réponse : le premier message de la file part. */
    fun finir() {
        etatInterne.value = etatInterne.value.copy(enCours = false)
        suivantDeFile()
    }

    /** Stop : la réponse s'arrête, la file reste en attente. */
    fun arreter() {
        etatInterne.value = etatInterne.value.copy(enCours = false)
    }

    /** La croix d'une ligne de la file. */
    fun retirerDeFile(id: String) {
        etatInterne.value = etatInterne.value.copy(file = file.filterNot { it.id == id })
    }

    /** Toucher une ligne : envoi tout de suite, seulement quand aucune réponse n'est en cours (après un Stop). */
    fun envoyerMaintenant(id: String) {
        if (enCours) return
        val m = file.firstOrNull { it.id == id } ?: return
        etatInterne.value = etatInterne.value.copy(file = file.filterNot { it.id == id })
        envoyer(m.texte)
    }

    /** Nouvelle conversation, ou ouverture d'une autre : plus de tour en cours, file vidée. */
    fun reinitialiser() {
        etatInterne.value = Etat()
    }

    private fun suivantDeFile() {
        if (enCours) return
        val m = file.firstOrNull() ?: return
        etatInterne.value = etatInterne.value.copy(file = file.drop(1))
        envoyer(m.texte)
    }
}
