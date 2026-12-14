# Démo — barre d'onglets officielle iOS 26 (TabView Liquid Glass)

Mini-app SwiftUI autonome (iOS 18+, `com.fuzti.demo.barre`). Elle n'a aucune dépendance et aucun secret. Elle montre la **vraie** barre d'onglets d'Apple : `TabView` et API `Tab`, sans aucune personnalisation de la barre.

- Cinq onglets : Accueil `house`, Bureau `briefcase`, Messages `bubble.left` (badge 3), Wallet `wallet.bifold` et Profil `person.crop.circle`.
- Bureau, Messages, Wallet, Profil : image de fond de la vraie page en plein écran (`BarreOnglets/Resources/fond-bureau.png`, `fond-messages.png`, `fond-wallet.png`, `fond-profil.png`), fond sombre si elle manque.
- Accueil : l'image `terrasse.png` en plein écran, ou un fond sombre si elle est absente. Pour l'image, déposez `terrasse.png` dans `BarreOnglets/Resources/`. Au-dessus de la barre d'onglets se trouve la barre « Parle à Fuzti » : bouton + et ses options, indice vivant, micro, même verre Liquid Glass natif, même capsule et même longueur que la barre d’onglets ; puce Auto visible seulement pendant la saisie (menu des modèles Fuzti Auto, GPT, Claude, Grok, Gemini, DeepSeek et réflexion Rapide / Équilibré / Approfondi). Pas de bouton d’appel.
- Mode sombre forcé.

## Lancer en local

```bash
brew install xcodegen
```

```bash
xcodegen generate --spec project.yml
```

```bash
open BarreOnglets.xcodeproj
```

## CI

Le fichier `.github/workflows/demo.yml` se déclenche sur `push` et `workflow_dispatch`.

- Il tourne sur un runner macos-26 avec Xcode 26.x, sur un simulateur iPhone 17 Pro sous iOS 26.x.
- Le build n'est pas signé.
- Le test `DemoBarreOngletsUITests` est filmé avec `xcrun simctl io booted recordVideo --codec h264`. Il touche chaque onglet, fait un appui long suivi d'un glissé de l'Accueil au Profil puis retour (la loupe Liquid Glass suit le doigt), puis ouvre le clavier dans la barre de prompt.
- La vidéo `.mp4` et les captures PNG sont publiées dans l'artefact `demo-barre-onglets-ios26`.
