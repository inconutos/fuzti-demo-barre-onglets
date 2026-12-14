# Parité iPhone | Android | Site

`parite.py` (Python + Pillow) assemble, pour chaque état, les captures iOS (`demo.yml`), Android (`android-demo.yml`)
et site (`web-demo.yml`) côte à côte, à 1200 px de haut, avec le nom de chaque plateforme et le titre de l'état :
`parite-repos.png` (Au repos), `parite-clavier.png` (Clavier ouvert), `parite-configurer.png` (Feuille Configurer),
`parite-stop-file.png` (Réponse + Stop + file), et `parite-toutes.png` (tous les états l'un sous l'autre, à 50 %).
Une capture absente devient « capture absente ».

| État | iOS | Android | Site |
|---|---|---|---|
| repos | 00-accueil.png | android-repos.png | site-repos.png |
| clavier | 12-clavier-ouvert.png | android-clavier.png | site-clavier.png |
| configurer | 13a-feuille-configurer.png | android-configurer.png | site-configurer.png |
| stop-file | 13e-message-en-file.png | android-stop-file.png | site-stop-file.png |

`telecharger.sh` récupère les artefacts d'un commit avec `gh` (attend la fin des runs Android et site du même commit ;
artefact iOS du même commit, sinon du plus récent run terminé de `demo.yml` qui l'a encore).

```sh
REPO=inconutos/fuzti-demo-barre-onglets SHA=<commit> bash parite/telecharger.sh
python3 parite/parite.py --ios entree/ios --android entree/android --site entree/site --sortie parite-sortie
```

CI : `.github/workflows/parite.yml` (artefact `parite`).
