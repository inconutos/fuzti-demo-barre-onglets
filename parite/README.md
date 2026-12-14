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
| bureau (si l'une des captures existe) | 08-bureau.png (captures-rapides.yml) | android-bureau.png | site-bureau.png |
| bureau-bas (idem) | 13-bureau-bas.png (captures-rapides.yml) | android-bureau-bas.png | site-bureau-bas.png |
| clair (si site-clair.png existe) | 01-onglet-bureau.png, sinon « pas de capture iOS pour cet état » | « pas d'état clair sur Android » | site-clair.png |

L'état `clair` (page claire du site, verre blanc laiteux) donne `parite-clair.png` seulement si `site-clair.png`
existe. Les composables Android recopiés n'ont pas de variante claire : la colonne Android le dit.

Les captures iPhone du Bureau viennent de l'artefact `captures-rapides-barre-onglets` (workflow
`captures-rapides.yml`, `-FZEtat bureau` et `bureau-bas`), rangé par `telecharger.sh` dans `entree/ios/rapides/` :
→ `parite-bureau.png`, `parite-bureau-bas.png`.

`telecharger.sh` récupère les artefacts d'un commit avec `gh` (attend la fin des runs Android et site du même commit ;
artefact iOS du même commit, sinon du plus récent run terminé de `demo.yml` qui l'a encore — sans jamais attendre
iOS). La colonne iPhone porte le sha court du run iOS utilisé et, s'il n'est pas celui du commit, « (capture iOS d'un
commit précédent) ». Quand le run iOS du commit se termine (`workflow_run`, fichier sur `main`), la parité est refaite
avec ses captures ; ce run-là a son propre groupe de concurrence, aucun run Android/site ne l'annule.

```sh
REPO=inconutos/fuzti-demo-barre-onglets SHA=<commit> bash parite/telecharger.sh
python3 parite/parite.py --ios entree/ios --android entree/android --site entree/site --sortie parite-sortie \
  --sha <commit> --ios-sha <commit du run iOS (IOS_SHA affiché par telecharger.sh)>
```

CI : `.github/workflows/parite.yml` (artefact `parite`).
