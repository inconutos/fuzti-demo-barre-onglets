Bouchons des modules privés que les fichiers de `../verbatim/` importent et qui ne sont pas dans ce dépôt.
`build.mjs` y renvoie tout import relatif d'un fichier verbatim dont la cible n'existe pas (même nom de fichier).
Chaque bouchon rend le même balisage (mêmes classes) que l'original, ou une valeur neutre (aucun réseau, aucun micro).
