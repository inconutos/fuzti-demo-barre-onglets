# Démo Android : les barres du bas de Fuzti (Compose)

Projet Gradle autonome qui héberge les composables recopiés **à l'identique** de l'app privée
(`app/src/main/java/com/fuzti/app/natif/ui/barres/` et `ui/theme/` : ne pas modifier) et en tire une capture par état
sur la JVM (Robolectric, rendu natif et matériel, Roborazzi) : `captures/android-repos.png`, `android-clavier.png`,
`android-configurer.png`, `android-stop-file.png`, et le Bureau (`demo/BureauDemo.kt`, page native comme `Bureau.swift`) : `android-bureau.png`, `android-bureau-bas.png` — écran 402 × 874 dp à 3× (1206 × 2622 px), mode sombre.

- Versions : celles de l'app privée (`gradle/libs.versions.toml` = `reference-prive/libs.versions.toml` + Robolectric
  4.14.1, Roborazzi 1.38.0) : AGP 8.7.3, Kotlin 2.0.21, Compose BOM 2024.12.01. Pas de wrapper Gradle : Gradle 8.11.1.
- Symboles absents de ce dépôt : `navigation/Onglet.kt` est la copie de `reference-prive/Onglet.kt` ;
  `data/api/ApiConfig.kt` (seulement `site`) et `ui/ecrans/Navigateur.kt` (`ouvrirDansNavigateur`) sont des bouchons
  minimaux.
- `demo/DemoBarres.kt` : l'écran de démo (équivalent de l'Accueil de la démo iOS) : décor `terrasse.png` (lu comme
  asset depuis `../BarreOnglets/Resources`), `BarreOngletsVerre`, la carte de réponse simulée, `FileAttenteFuzti` et
  `BarreSaisieFuzti` posés comme `BarrePrompt.kt`, et une conversation simulée menée par `FileEnvoisFuzti`. Sur la JVM
  il n'y a pas de clavier : un clavier dessiné de 336 dp apparaît tant que le champ a le focus.
- `demo/MainActivity.kt` : le même écran sur un appareil (vrai clavier), pour le film sur émulateur (`film.sh`).
- Les états sont atteints par de vraies interactions (`app/src/test/.../CapturesBarresTest.kt`) : clic sur le champ,
  saisie, clic sur la puce « Auto Équilibré », envoi, saisie et envoi pendant la réponse.

```sh
gradle :app:recordRoborazziDebug   # captures dans captures/
gradle :app:assembleDebug          # APK de la démo
```

CI : `.github/workflows/android-demo.yml` (artefacts `android-captures`, et `android-film` si lancé avec film = true).
