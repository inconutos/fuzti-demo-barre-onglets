# Démo site : les barres du bas de fuzti.com dans WebKit

Rend les deux barres du bas du site (barre d'onglets en capsule de verre et « Parle à Fuzti ») au format de
l'iPhone 17 Pro (402 × 874, 3×, tactile, mode sombre) dans WebKit (Playwright), et en tire une capture par état :
`site-repos.png`, `site-clavier.png`, `site-configurer.png`, `site-stop-file.png`, `site-bureau.png`, `site-bureau-bas.png` (dossier `captures/` ; Bureau : `?bureau`, `src/bureau.tsx`, à l’identique de la page native iOS `Bureau.swift`), sur le
décor sombre de l'Accueil comme la démo iOS ; et `site-clair.png` : une page claire façon Bureau (`/?clair` :
`data-fz-clair` sur la racine `.dz`, comme le pose `shell.tsx` sur fuzti.com pour Bureau, Wallet, Profil), où
`barres-ios26.css` passe les deux barres au verre blanc laiteux, encre #1d1d1f et onglet actif #0058B8.

## Chemin retenu : les vrais composants, importés tels quels

Les fichiers de `verbatim/` sont des copies conformes du site privé ; ils ne sont pas modifiés. La page
(`src/main.tsx`) importe directement :

- `FzNavBar` de `verbatim/demo/nav-bar.tsx` (barre d'onglets, badge des non-lus, lentille de l'onglet actif) ;
- `VoiceComposer` de `verbatim/demo/voice-composer.tsx` en mode `barre` (la barre du grand chat, la même que l'Accueil
  dans barres-ios26.css), qui rend lui-même `ModelPill`, `ModelMenu` (feuille « Configurer »), `RondEnvoi`
  (envoi / Stop) et `FileAttente` de `verbatim/demo/barre-fuzty.tsx`, et les icônes de `verbatim/personal/icons.tsx` ;
- `verbatim/demo/i18n.ts` (vrai `useT`), `theme-tokens.css` et `barres-ios26.css` (chargée en dernier, comme sur le site).

Les modules privés que ces fichiers importent et qui ne sont pas ici sont remplacés par des **bouchons** (`stubs/`) :
`build.mjs` (esbuild) renvoie tout import relatif dont la cible n'existe pas vers le bouchon du même nom, et
`next/link` vers un simple `<a>`. Les bouchons rendent le même balisage que l'original quand il est visible
(`PlusButton` → `button.cp-plus`, lentille `.fz-lens-track > .fz-lens`, goutte `.fz-liquid`) ou une valeur neutre
(profil vide en français, réglages par défaut, aucun micro, aucun réseau ; 3 messages non lus comme la démo iOS).

Ce qui n'est pas une copie du site :

- `src/base.css` : le minimum que les feuilles générales du site (nav-bar.css, liquid-nav.css, grand-chat.css…, non
  recopiées) donnent aux éléments (position fixe de la barre d'onglets, colonnes des onglets, remise à zéro des
  boutons et du champ, fond de la puce, tuile de la lentille). Tout le dessin propre aux deux barres (géométrie, verre,
  deux rangées, puce, rond, file, feuille) vient des feuilles verbatim ;
- l'échafaudage : le décor `terrasse.png` (lu dans `../BarreOnglets/Resources` au build), la pile du bas posée 8 px
  au-dessus de la barre d'onglets ou du clavier, la carte de réponse simulée (comme la démo iOS) et un **clavier
  dessiné** de 336 px tant que le champ a le focus (WebKit sans écran n'a pas de clavier ; sur iPhone il recouvre la
  barre d'onglets) ;
- la conversation simulée (mêmes règles que l'app : un envoi pendant une réponse rejoint la file, Stop arrête la
  réponse). Avec `?test`, la réponse est figée en cours d'écriture pour des captures stables.

Les états sont atteints par de vraies interactions (`tests/captures.spec.mjs`) : toucher le champ, taper
« Bonjour Fuzti », toucher la puce, envoyer, taper « Et pour demain ? », envoyer pendant la réponse.

## Lancer

```sh
npm ci
npx playwright install --with-deps webkit
npm test            # build (esbuild) + Playwright ; captures dans captures/
npm run build && npm run serve   # la page sur http://127.0.0.1:4173/ (ajouter ?test pour figer la réponse)
```

CI : `.github/workflows/web-demo.yml` (artefact `web-captures`).
