# Démo — barre d'onglets officielle iOS 26 (TabView Liquid Glass)

Mini-app SwiftUI autonome (iOS 18+, `com.fuzti.demo.barre`). Elle n'a aucune dépendance et aucun secret. Elle montre la **vraie** barre d'onglets d'Apple : `TabView` et API `Tab`, sans aucune personnalisation de la barre.

- Cinq onglets : Accueil `house`, Bureau `briefcase`, Messages `bubble.left` (badge 3), Wallet `wallet.bifold` et Profil `person.crop.circle`.
- Bureau : une vraie page native (`BarreOnglets/Bureau.swift`) : grand titre système, illustration de Fuzti à son bureau (`Resources/bureau-fuzty.jpg`) et « Transactions » (point rouge), étagères en liste groupée, « Mes conversations » avec le tri système « Récentes » (vignettes `Resources/bureau-vignette-*.jpg`). États rapides : `-FZEtat bureau` et `-FZEtat bureau-bas`.
- Messages, Wallet, Profil : image de fond de la vraie page en plein écran (`fond-messages.png`, `fond-wallet.png`, `fond-profil.png`), fond sombre si elle manque.
- Messages : par-dessus le fond, le bouton « Composants en verre » ouvre un écran de démonstration du verre liquide officiel d’Apple : deux sélecteurs `Picker` `.segmented` (Discussions / Appels, Tout / Achats / Ventes / Services) et des boutons `.buttonStyle(.glass)` (Contacts, +, Nouvelle conversation) et `.glassProminent` à l’accent cyan #55E2F8 (Me connecter, seule action principale), l'entrée est dans la barre du haut : un rond de verre de 36 pt dessiné dans une cible tactile de 44 × 44 pt ; retour par la barre de navigation système (`BarreOnglets/DemoVerre.swift`, `VerreSysteme.swift`). Repli système avant iOS 26.
- Accueil : l'image `terrasse.png` en plein écran, ou un fond sombre si elle est absente. Pour l'image, déposez `terrasse.png` dans `BarreOnglets/Resources/`. Au-dessus de la barre d'onglets se trouve la barre « Parle à Fuzti » : bouton + et ses options, indice vivant, micro, même verre Liquid Glass natif, même capsule et même longueur que la barre d’onglets ; clavier fermé, une seule ligne (+, indice vivant, micro). Clavier ouvert, la même capsule passe en deux rangées : en haut le champ « Écris à Fuzti… » ; en bas le +, la puce « Auto Équilibré » (modèle puis réflexion en gris) et le micro. Le rond d'envoi cyan n'apparaît qu'avec du texte saisi. Pas de bouton d’appel.
- Feuille « Configurer » : la puce ouvre une feuille système compacte en verre, avec poignée. Elle contient une liste groupée : Modèle (Fuzti Auto, GPT, Claude, Grok, Gemini, DeepSeek), Réflexion (Rapide, Équilibré, Approfondi) et Vitesse (Standard « Usage normal », Rapide « Usage accru »). Chaque ligne ouvre un menu système avec coche. Suivent « Réinitialiser » et le bouton capsule « Terminé ». La feuille est présentée dès le tap et le clavier rendu dans le même tour de boucle. Un voile opaque, de la couleur de la feuille, couvre aussitôt le bas de l'écran (au-dessus de la barre d'onglets, sous le clavier qui descend et sous la feuille qui monte) : la Terrasse comme la barre d'onglets ne sont jamais révélées entre le clavier et la feuille.
- Réponse simulée : un envoi fait écrire une réponse fictive, mot à mot (~34 s), dans une carte. Tant qu'elle s'écrit et que le champ est vide, le rond devient Stop. Un message envoyé pendant la réponse ne la coupe pas : il va dans la file d'attente, en petites lignes AU-DESSUS de la réponse (croix pour annuler ; identifiants `file-attente`, `file-message`, `file-annuler`, distincts de `carte-reponse`). Il part tout seul à la fin de la réponse. Stop arrête la réponse et garde la file ; on touche alors une ligne pour l'envoyer tout de suite.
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

- Il tourne sur des runners macos-26 avec Xcode 26.x, en deux jobs.
- Job `compile` : `xcodebuild build-for-testing -destination 'generic/platform=iOS Simulator'`, sans simulateur. Une erreur de compilation arrête la suite. XcodeGen (version épinglée) et DerivedData sont en cache.
- Job `demo` : le simulateur iPhone 17 Pro sous iOS 26.x démarre en tâche de fond pendant la récupération des produits du build, puis `test-without-building` les exécute.
- Le build n'est pas signé.
- Une capture est prise par état. La vidéo n'est enregistrée que si `film` vaut `true` (entrée de `workflow_dispatch`, vraie par défaut ; toujours vraie sur `push` pour l'instant).
- Le test `DemoBarreOngletsUITests` est filmé avec `xcrun simctl io <simulateur> recordVideo --codec h264`. Il touche chaque onglet, fait un appui long suivi d'un glissé de l'Accueil au Profil puis retour (la loupe Liquid Glass suit le doigt), puis ouvre le clavier dans la barre de prompt. Il tape un message, ouvre la puce, puis la feuille « Configurer » et son menu Réflexion (choix Approfondi). Il envoie le message et montre la réponse simulée avec Stop. Il met un second message en file, appuie sur Stop (la file reste), puis annule le message en file (captures 13a à 13g).
- La vidéo `.mp4` (si filmée) et les captures PNG sont publiées dans l'artefact `demo-barre-onglets-ios26`.

## Captures rapides (`-FZEtat`)

`xcrun simctl launch <simulateur> com.fuzti.demo.barre -FZEtat <état>` ouvre l'app directement dans un état : `accueil`, `clavier`, `texte`, `configurer`, `reflexion` (menu ouvert par `performPrimaryAction`, à vérifier sur la capture), `reponse` (réponse figée en cours, Stop), `file` (même réponse et deux messages en file), `bureau`, `messages`, `wallet`, `profil`, `verre` (page « Composants en verre » poussée). Sans argument, le comportement est identique (le test XCUITest n'en passe aucun).

Le workflow `.github/workflows/captures-rapides.yml` (un job macos-26, sans XCUITest ni vidéo, ~5 min) construit l'app pour le simulateur et publie une capture PNG par état dans l'artefact `captures-rapides-barre-onglets`. Les deux workflows ont un groupe de concurrence par commit, sans annulation.
