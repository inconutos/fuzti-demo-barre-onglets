package com.fuzti.app.natif.ui.ecrans

import android.content.Context
import android.content.Intent
import android.net.Uri

/** Bouchon minimal de ouvrirDansNavigateur (app privée, ui/ecrans) : ouvre l'adresse dans le navigateur, sans planter. */
fun ouvrirDansNavigateur(context: Context, url: String) {
    runCatching {
        context.startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(url)).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
    }
}
