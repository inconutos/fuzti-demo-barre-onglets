#!/usr/bin/env python3
"""Images de parité iPhone | Android | Site, une par état, et une planche de tous les états.

    python3 parite/parite.py --ios DOSSIER --android DOSSIER --site DOSSIER --sortie DOSSIER [--sha SHA --ios-sha SHA]

Les captures sont cherchées récursivement dans chaque dossier :
- iOS (artefact « demo-barre-onglets-ios26 ») : 00-accueil.png, 12-clavier-ouvert.png, 13a-feuille-configurer.png,
  13e-message-en-file.png ;
- Android : android-<état>.png ; site : site-<état>.png (état = repos, clavier, configurer, stop-file).
Une capture absente devient un rectangle gris « capture absente » : le script n'échoue pas pour autant.
État facultatif « clair » (page claire du site, data-fz-clair : verre blanc laiteux, encre sombre) : seulement si
site-clair.png existe → parite-clair.png. Colonne iPhone : 01-onglet-bureau.png (le Bureau, page claire) si l'artefact
iOS l'a, sinon « pas de capture iOS pour cet état » ; colonne Android : « pas d'état clair sur Android » (les
composables Android n'ont pas de variante claire).
États du Bureau (bureau, bureau-bas), si l'une des captures existe → parite-bureau.png, parite-bureau-bas.png :
iOS 08-bureau.png et 13-bureau-bas.png (artefact « captures-rapides-barre-onglets »), android-bureau(-bas).png,
site-bureau(-bas).png.
Avec --ios-sha (commit du run iOS utilisé), la colonne iPhone porte son sha court ; s'il diffère de --sha (le commit
de la parité), la mention « (capture iOS d'un commit précédent) » s'ajoute dessous, en gris.
Sortie : parite-<état>.png et parite-toutes.png. Seule dépendance : Pillow.
"""
from __future__ import annotations

import argparse
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ETATS = [
    ("repos", "Au repos", "00-accueil.png"),
    ("clavier", "Clavier ouvert", "12-clavier-ouvert.png"),
    ("configurer", "Feuille Configurer", "13a-feuille-configurer.png"),
    ("stop-file", "Réponse + Stop + file", "13e-message-en-file.png"),
]
# État propre au site, ajouté seulement si site-clair.png existe : (état, titre, capture iOS, texte si iOS absente,
# texte si Android absente).
ETAT_CLAIR = ("clair", "Page claire (Bureau) · verre laiteux", "01-onglet-bureau.png",
              "pas de capture iOS pour cet état", "pas d'état clair sur Android")
# États du Bureau (page native : Bureau.swift, BureauDemo.kt, web-demo/src/bureau.tsx), ajoutés seulement si l'une des
# trois captures existe. iOS : captures du workflow captures-rapides.yml (-FZEtat bureau / bureau-bas), rangées par
# telecharger.sh dans <ios>/rapides/.
ETATS_BUREAU = [
    ("bureau", "Bureau · haut de page", "08-bureau.png"),
    ("bureau-bas", "Bureau · Mes conversations (défilé)", "13-bureau-bas.png"),
]
COLONNES = [("ios", "iPhone (iOS 26)"), ("android", "Android"), ("site", "Site (Safari)")]

HAUTEUR = 1200          # hauteur de chaque capture dans l'image
LARGEUR_DEFAUT = 552    # 1206 × 2622 (iPhone 17 Pro à 3×) ramené à 1200 px de haut
MARGE = 48
ECART = 40
FOND = (24, 25, 29)
TEXTE = (236, 236, 240)
TEXTE_DOUX = (160, 162, 170)
GRIS = (58, 60, 66)

POLICES = [
    "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",
    "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf",
    "/usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf",
    "/Library/Fonts/Arial Unicode.ttf",
    "/System/Library/Fonts/Supplemental/Arial Bold.ttf",
]


def police(taille: int, grasse: bool = True) -> ImageFont.FreeTypeFont | ImageFont.ImageFont:
    for chemin in POLICES if grasse else POLICES[1:]:
        if Path(chemin).exists():
            return ImageFont.truetype(chemin, taille)
    try:
        return ImageFont.load_default(size=taille)
    except TypeError:  # Pillow < 10.1
        return ImageFont.load_default()


def trouver(dossier: Path | None, nom: str) -> Path | None:
    """Le fichier `nom` le moins profond sous `dossier` (l'artefact iOS a aussi des copies dans xcresult/)."""
    if dossier is None or not dossier.is_dir():
        return None
    candidats = sorted(dossier.rglob(nom), key=lambda p: (len(p.parts), str(p)))
    return candidats[0] if candidats else None


def centrer(dessin: ImageDraw.ImageDraw, x: int, y: int, largeur: int, texte: str, fonte, couleur) -> None:
    """Texte centré dans [x, x + largeur], sa ligne de base posée sur y."""
    try:
        dessin.text((x + largeur / 2, y), texte, font=fonte, fill=couleur, anchor="ms")
    except (ValueError, TypeError):  # police bitmap sans ancrage
        g, h, d, b = dessin.textbbox((0, 0), texte, font=fonte)
        dessin.text((x + (largeur - (d - g)) // 2 - g, y - b), texte, font=fonte, fill=couleur)


def capture(chemin: Path | None, absent: str = "capture absente") -> Image.Image:
    if chemin is not None:
        try:
            im = Image.open(chemin).convert("RGB")
            largeur = max(1, round(im.width * HAUTEUR / im.height))
            return im.resize((largeur, HAUTEUR), Image.LANCZOS)
        except Exception as erreur:  # image illisible : comme absente
            print(f"Illisible : {chemin} ({erreur})", file=sys.stderr)
    vide = Image.new("RGB", (LARGEUR_DEFAUT, HAUTEUR), GRIS)
    d = ImageDraw.Draw(vide)
    centrer(d, 0, HAUTEUR // 2 + 18, LARGEUR_DEFAUT, absent, police(34 if len(absent) <= 20 else 26), TEXTE_DOUX)
    return vide


def planche(titre: str, images: list[tuple[str, str | None, Image.Image, Path | None]]) -> Image.Image:
    """`images` : (libellé, sous-libellé en gris ou None, capture, fichier source)."""
    f_titre, f_col, f_src, f_sous = police(52), police(34), police(18, grasse=False), police(22, grasse=False)
    haut_titre, haut_col = 96, 96
    largeur = MARGE * 2 + sum(im.width for _, _, im, _ in images) + ECART * (len(images) - 1)
    hauteur = MARGE + haut_titre + haut_col + HAUTEUR + 40 + MARGE // 2
    page = Image.new("RGB", (largeur, hauteur), FOND)
    d = ImageDraw.Draw(page)
    centrer(d, 0, MARGE + 58, largeur, titre, f_titre, TEXTE)
    x = MARGE
    y = MARGE + haut_titre + haut_col
    for libelle, sous, im, source in images:
        centrer(d, x, y - 50, im.width, libelle, f_col, TEXTE)
        if sous:
            centrer(d, x, y - 16, im.width, sous, f_sous, TEXTE_DOUX)
        page.paste(im, (x, y))
        d.rounded_rectangle((x - 1, y - 1, x + im.width, y + HAUTEUR), radius=6, outline=(70, 72, 80), width=1)
        note = source.name if source else "—"
        centrer(d, x, y + HAUTEUR + 30, im.width, note, f_src, TEXTE_DOUX)
        x += im.width + ECART
    return page


def main() -> int:
    a = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    a.add_argument("--ios", type=Path)
    a.add_argument("--android", type=Path)
    a.add_argument("--site", type=Path)
    a.add_argument("--sortie", type=Path, default=Path("parite-sortie"))
    a.add_argument("--sha", default="", help="commit de la parité")
    a.add_argument("--ios-sha", default="", help="commit du run iOS dont viennent les captures iPhone")
    args = a.parse_args()
    args.sortie.mkdir(parents=True, exist_ok=True)

    libelles = dict(COLONNES)
    sous_libelles: dict[str, str | None] = {}
    if args.ios_sha:
        libelles["ios"] += f" · {args.ios_sha[:7]}"
        if args.sha and args.ios_sha != args.sha:
            sous_libelles["ios"] = "(capture iOS d'un commit précédent)"

    pages: list[Image.Image] = []
    etats = [(etat, titre, nom_ios, {}) for etat, titre, nom_ios in ETATS]
    if trouver(args.site, "site-clair.png") is not None:
        etat, titre, nom_ios, sans_ios, sans_android = ETAT_CLAIR
        etats.append((etat, titre, nom_ios, {"ios": sans_ios, "android": sans_android}))
    for etat, titre, nom_ios in ETATS_BUREAU:
        if any(trouver(d, n) is not None for d, n in ((args.ios, nom_ios), (args.android, f"android-{etat}.png"), (args.site, f"site-{etat}.png"))):
            etats.append((etat, titre, nom_ios, {}))
    for etat, titre, nom_ios, absents in etats:
        sources = {
            "ios": trouver(args.ios, nom_ios),
            "android": trouver(args.android, f"android-{etat}.png"),
            "site": trouver(args.site, f"site-{etat}.png"),
        }
        images = [(libelles[cle], sous_libelles.get(cle), capture(sources[cle], absents.get(cle, "capture absente")), sources[cle])
                  for cle, _ in COLONNES]
        page = planche(titre, images)
        chemin = args.sortie / f"parite-{etat}.png"
        page.save(chemin, optimize=True)
        pages.append(page)
        manque = [libelle for cle, libelle in COLONNES if sources[cle] is None]
        print(f"{chemin} ({page.width} × {page.height})" + (f" — absentes : {', '.join(manque)}" if manque else ""))

    largeur = max(p.width for p in pages)
    toutes = Image.new("RGB", (largeur, sum(p.height for p in pages)), FOND)
    y = 0
    for p in pages:
        toutes.paste(p, ((largeur - p.width) // 2, y))
        y += p.height
    # Planche complète réduite de moitié : elle reste lisible et légère.
    toutes = toutes.resize((toutes.width // 2, toutes.height // 2), Image.LANCZOS)
    toutes.save(args.sortie / "parite-toutes.png", optimize=True)
    print(f"{args.sortie / 'parite-toutes.png'} ({toutes.width} × {toutes.height})")
    return 0


if __name__ == "__main__":
    sys.exit(main())
