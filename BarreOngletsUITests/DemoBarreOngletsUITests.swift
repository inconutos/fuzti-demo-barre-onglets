import XCTest

/// Démo filmée : chaque onglet touché lentement, puis appui long + glissé sur la barre de l'Accueil au Profil et
/// retour (la loupe Liquid Glass suit le doigt), puis ouverture du clavier dans la barre « Parle à Fuzti » (deux
/// rangées, puce « Auto Équilibré » → feuille « Configurer » → menu Réflexion, réponse simulée avec Stop, message mis
/// en file d'attente puis annulé), puis
/// l'écran « Composants en verre » (onglet Messages) : sélecteurs segmentés et boutons en verre système.
/// Les captures sont jointes au résultat et, si `FZ_CAPTURES` est donné (`TEST_RUNNER_FZ_CAPTURES`), écrites en PNG.
final class DemoBarreOngletsUITests: XCTestCase {

    private let titres = ["Accueil", "Bureau", "Messages", "Wallet", "Profil"]
    /// Cible tactile minimale de 44 pt, à l'arrondi flottant près (43,99999999999999 pt mesuré pour un cadre de 44 pt).
    private let cibleMin: CGFloat = 44 - 0.001

    @MainActor
    func testDemoBarreOnglets() {
        // Démo : un écart est signalé, mais la vidéo va jusqu'au bout.
        continueAfterFailure = true
        let app = XCUIApplication()
        // Introduction du clavier « Glisser pour écrire » (« Speed up your typing… », bouton Continue) : refermée si
        // elle surgit par-dessus l'app. Le workflow la désactive déjà ; ceci est un filet de sécurité.
        addUIInterruptionMonitor(withDescription: "Introduction du clavier") { alerte in
            for libelle in ["Continue", "Continuer"] where alerte.buttons[libelle].exists {
                alerte.buttons[libelle].tap()
                return true
            }
            return false
        }
        app.launch()

        let barre = app.tabBars.firstMatch
        XCTAssertTrue(barre.waitForExistence(timeout: 30), "Barre d'onglets système introuvable")
        // La notification du simulateur « Ready for Apple Intelligence » peut couvrir le haut de l'écran : on la laisse
        // arriver, puis on la referme si elle est là.
        fermerNotifications()
        for t in titres { XCTAssertTrue(onglet(app, t).waitForExistence(timeout: 10), "Onglet absent : \(t)") }
        pause(2)
        capturer(app, "00-accueil")

        // 1. Chaque onglet touché lentement.
        for (i, t) in (titres.dropFirst() + ["Accueil"]).enumerated() {
            onglet(app, t).tap()
            pause(1.8)
            XCTAssertTrue(onglet(app, t).isSelected, "Onglet non sélectionné : \(t)")
            capturer(app, String(format: "%02d-onglet-%@", i + 1, t.lowercased()))
        }

        // 2. Appui long + glissé sur la barre : Accueil → Profil, puis retour.
        let depart = onglet(app, "Accueil").coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        let arrivee = onglet(app, "Profil").coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        depart.press(forDuration: 0.8, thenDragTo: arrivee, withVelocity: .slow, thenHoldForDuration: 1.0)
        pause(1.2)
        capturer(app, "10-glisse-vers-profil")
        XCTAssertTrue(onglet(app, "Profil").isSelected, "Le glissé ne s'est pas arrêté sur Profil")

        arrivee.press(forDuration: 0.8, thenDragTo: depart, withVelocity: .slow, thenHoldForDuration: 1.0)
        pause(1.2)
        capturer(app, "11-glisse-retour-accueil")
        XCTAssertTrue(onglet(app, "Accueil").isSelected, "Le glissé retour ne s'est pas arrêté sur Accueil")

        // 3. Clavier ouvert dans la barre de prompt.
        fermerNotifications(attente: 1)
        guard let champ = champPrompt(app) else {
            XCTFail("Champ « Parle à Fuzti » introuvable")
            capturer(app, "12-champ-introuvable")
            return
        }
        // Le bas de la capsule entière (rangée + / Auto comprise), pas celui du champ.
        let capsule = app.descendants(matching: .any).matching(identifier: "capsule-prompt").firstMatch
        XCTAssertTrue(capsule.waitForExistence(timeout: 5), "Capsule « capsule-prompt » introuvable")
        if barre.exists {
            let ecart = barre.frame.minY - capsule.frame.maxY
            XCTAssertGreaterThanOrEqual(ecart, -1, "La barre de prompt passe sous la barre d'onglets")
            XCTAssertLessThanOrEqual(ecart, 60, "La barre de prompt flotte au-dessus de la barre d'onglets (écart \(ecart) pt)")
        }
        // Au repos : une seule ligne, la puce du modèle n'est pas affichée.
        let puce = app.buttons["puce-modele"]
        XCTAssertFalse(puce.exists, "La puce Auto est affichée au repos (clavier fermé)")
        // Même longueur que la barre d'onglets : bords gauche et droit symétriques (et alignés sur la barre quand son
        // cadre d'accessibilité est celui de la capsule).
        let fenetre = app.windows.firstMatch.frame
        let c = capsule.frame, b = barre.frame
        print("CADRES capsule-prompt=\(c) barre-onglets=\(b) fenetre=\(fenetre)")
        XCTAssertLessThanOrEqual(abs((c.minX - fenetre.minX) - (fenetre.maxX - c.maxX)), 2, "Barre de prompt décentrée")
        if b.width < fenetre.width - 4 {
            XCTAssertLessThanOrEqual(abs(c.minX - b.minX), 2, "Bord gauche non aligné sur la barre d'onglets")
            XCTAssertLessThanOrEqual(abs(c.maxX - b.maxX), 2, "Bord droit non aligné sur la barre d'onglets")
        }
        champ.tap()
        let clavier = app.keyboards.firstMatch
        XCTAssertTrue(clavier.waitForExistence(timeout: 10), "Le clavier ne s'est pas ouvert")
        pause(1)
        champ.typeText("Bonjour Fuzti")
        fermerIntroClavier(app)
        // Clavier gardé ouvert 3 s : la puce Auto reste visible au-dessus du clavier.
        pause(3)
        capturer(app, "12-clavier-ouvert")
        XCTAssertTrue(puce.waitForExistence(timeout: 3), "La puce Auto n'apparaît pas clavier ouvert")
        if clavier.exists {
            let ecart = clavier.frame.minY - capsule.frame.maxY
            XCTAssertGreaterThanOrEqual(ecart, -1, "Le clavier cache la barre de prompt")
            XCTAssertLessThanOrEqual(ecart, 60, "La barre de prompt flotte au-dessus du clavier (écart \(ecart) pt)")
            if puce.exists {
                XCTAssertLessThanOrEqual(puce.frame.maxY, clavier.frame.minY + 1, "Le clavier cache la puce Auto")
            } else {
                XCTFail("Puce Auto introuvable avec le clavier ouvert")
            }
        }

        // 3 bis. Clavier ouvert : deux rangées dans la même capsule ; le rond d'envoi n'apparaît qu'avec du texte.
        print("CADRE capsule clavier ouvert=\(capsule.frame)")
        XCTAssertGreaterThanOrEqual(capsule.frame.height, 76, "Clavier ouvert : la barre ne passe pas en deux rangées")
        let envoyer = app.buttons["bouton-envoyer"]
        XCTAssertTrue(envoyer.waitForExistence(timeout: 3), "Rond d'envoi absent alors que du texte est saisi")
        if puce.exists, envoyer.exists {
            XCTAssertGreaterThan(envoyer.frame.minY, champ.frame.minY + 10, "Le rond d'envoi n'est pas sur la rangée basse")
            XCTAssertTrue(puce.label.contains("Équilibré") || puce.label.contains("Rapide") || puce.label.contains("Approfondi"),
                          "La puce ne montre pas la réflexion : \(puce.label)")
        }

        // 3 ter. La puce ouvre la feuille système « Configurer » ; la ligne Réflexion ouvre son menu système.
        puce.tap()
        // Run 14 : horodatage pris dès le retour de tap(), et non plus avant : la mesure n'inclut plus l'attente de
        // repos de l'app que XCUITest fait avant le geste (6,04 s mesurées au run 49280676496, dont cette attente).
        let apresTap = Date()
        // Par identifiant, ou à défaut par libellé (« Terminé »). Attendu tout de suite, avant toute capture : la
        // mesure s'arrête à l'apparition du bouton de la feuille.
        let termine = bouton(app, id: "reglages-termine", libelle: "Terminé")
        let ouverte = termine.waitForExistence(timeout: 10)
        let delaiFeuille = Date().timeIntervalSince(apresTap)
        XCTAssertTrue(ouverte, "Feuille « Configurer » non ouverte")
        // Run 13 : le tap avait mis ~48 s à rendre la main (présentation suspendue). La feuille doit venir vite.
        print("DELAI tap puce → feuille=\(delaiFeuille) s")
        XCTAssertLessThan(delaiFeuille, 8, "La feuille « Configurer » a mis \(delaiFeuille) s à apparaître après le tap")
        // Capture de la transition (la feuille vient de monter, voile du bas en place : ni Terrasse ni barre d'onglets
        // révélées, ni barre suspendue à mi-hauteur).
        capturer(app, "13-transition-feuille")
        pause(1.5)
        capturer(app, "13a-feuille-configurer")
        // Une seule transition : clavier fermé pendant toute la feuille.
        XCTAssertFalse(clavier.exists, "Le clavier reste ouvert par-dessus la feuille « Configurer »")
        let lignes = [("reglage-modele", "Modèle"), ("reglage-reflexion", "Réflexion"), ("reglage-vitesse", "Vitesse")]
        for (id, titre) in lignes {
            XCTAssertTrue(bouton(app, id: id, libelle: titre).waitForExistence(timeout: 3), "Ligne absente : \(titre)")
        }
        XCTAssertTrue(bouton(app, id: "reglages-reinitialiser", libelle: "Réinitialiser").exists, "« Réinitialiser » absent")
        let hautTermine = termine.frame.minY
        let reflexion = bouton(app, id: "reglage-reflexion", libelle: "Réflexion")
        if reflexion.exists {
            reflexion.tap()
            let approfondi = app.buttons["Approfondi"]
            XCTAssertTrue(approfondi.waitForExistence(timeout: 5), "Menu Réflexion non ouvert")
            pause(1.5)
            capturer(app, "13b-menu-reflexion")
            XCTAssertFalse(clavier.exists, "Le clavier réapparaît quand le menu Réflexion s'ouvre")
            if approfondi.exists { approfondi.tap() }
            pause(1)
        }
        capturer(app, "13c-reflexion-approfondi")
        // La feuille garde sa hauteur et ses lignes après le menu.
        XCTAssertFalse(clavier.exists, "Le clavier est revenu après le menu Réflexion")
        XCTAssertLessThanOrEqual(abs(termine.frame.minY - hautTermine), 2, "La feuille « Configurer » a changé de hauteur")
        for (id, titre) in lignes {
            XCTAssertTrue(bouton(app, id: id, libelle: titre).exists, "Ligne disparue après le menu : \(titre)")
        }
        termine.tap()
        let fermee = XCTWaiter().wait(for: [XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: termine)],
                                      timeout: 5)
        XCTAssertEqual(fermee, .completed, "La feuille « Configurer » ne s'est pas fermée")
        pause(1.2)
        XCTAssertTrue(puce.waitForExistence(timeout: 5) && puce.label.contains("Approfondi"),
                      "La puce ne reflète pas le choix « Approfondi »")

        // 3 quater. Réponse simulée : champ vide, le rond devient Stop. Un message envoyé pendant la réponse va dans la
        // file d'attente (la réponse n'est pas coupée) ; Stop arrête la réponse, la file reste ; la croix l'annule.
        if !clavier.exists { champ.tap() }
        if envoyer.waitForExistence(timeout: 3) { envoyer.tap() }
        let stop = app.buttons["bouton-stop"]
        XCTAssertTrue(stop.waitForExistence(timeout: 5), "Bouton Stop absent pendant la réponse")
        pause(2.5)
        capturer(app, "13d-reponse-stop")
        champ.typeText("Et pour demain ?")
        fermerIntroClavier(app)
        XCTAssertTrue(envoyer.waitForExistence(timeout: 3), "Le rond d'envoi ne revient pas pendant la réponse")
        XCTAssertFalse(stop.exists, "Stop reste affiché alors que du texte est saisi")
        envoyer.tap()
        // L'introduction du clavier apparaissait ici et masquait l'arbre d'accessibilité (file introuvable).
        fermerIntroClavier(app)
        // Identifiants portés par les boutons de la carte (texte et croix) : toujours exposés, réponse en cours ou non.
        // Recherchés par identifiant quel que soit le type d'élément (bouton, ou autre si le système le présente
        // autrement) : l'assertion porte sur la présence de la ligne et de sa croix, puis sur leur disparition.
        let enFile = parIdentifiant(app, "file-message")
        XCTAssertTrue(enFile.waitForExistence(timeout: 5), "Le message n'est pas mis en file d'attente")
        XCTAssertTrue(stop.waitForExistence(timeout: 3), "La réponse a été coupée par l'envoi")
        pause(2)
        capturer(app, "13e-message-en-file")
        stop.tap()
        pause(1.2)
        fermerIntroClavier(app)
        XCTAssertFalse(stop.exists, "Stop n'a pas arrêté la réponse")
        XCTAssertTrue(enFile.waitForExistence(timeout: 3), "La file d'attente a disparu après Stop")
        capturer(app, "13f-apres-stop-file-gardee")
        let annuler = parIdentifiant(app, "file-annuler")
        XCTAssertTrue(annuler.waitForExistence(timeout: 3), "La croix de la file d'attente est introuvable")
        if annuler.exists { annuler.tap() }
        _ = XCTWaiter().wait(for: [XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: enFile)],
                             timeout: 3)
        pause(0.5)
        XCTAssertFalse(enFile.exists, "La croix n'a pas retiré le message de la file")
        XCTAssertFalse(annuler.exists, "La carte de file reste affichée après la croix")
        capturer(app, "13g-file-annulee")

        // 4. Clavier fermé (toucher hors du champ, en haut de l'écran) : la barre de prompt revient juste au-dessus
        // de la barre d'onglets.
        app.windows.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.3)).tap()
        let ferme = XCTWaiter().wait(for: [XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: clavier)],
                                     timeout: 10)
        XCTAssertEqual(ferme, .completed, "Le clavier ne s'est pas refermé")
        pause(1.5)
        XCTAssertFalse(puce.exists, "La puce Auto reste affichée après la fermeture du clavier")
        capturer(app, "14-clavier-ferme")
        XCTAssertTrue(barre.waitForExistence(timeout: 5), "La barre d'onglets n'est pas revenue")
        if barre.exists {
            let ecart = barre.frame.minY - capsule.frame.maxY
            XCTAssertGreaterThanOrEqual(ecart, -1, "La barre de prompt passe sous la barre d'onglets après la fermeture")
            XCTAssertLessThanOrEqual(ecart, 60, "La barre de prompt est restée en l'air après la fermeture (écart \(ecart) pt)")
        }
        pause(2)
        capturer(app, "15-accueil-fin")

        // 5. Composants en verre système, depuis l'onglet Messages : sélecteurs segmentés et boutons `.glass` /
        // `.glassProminent`, cibles d'au moins 44 pt.
        onglet(app, "Messages").tap()
        pause(1.5)
        let entree = app.buttons["ouvrir-demo-verre"]
        guard entree.waitForExistence(timeout: 10) else {
            XCTFail("Bouton « Composants en verre » introuvable sur Messages")
            capturer(app, "16-entree-verre-introuvable")
            return
        }
        capturer(app, "16-messages-entree-verre")
        print("CADRE ouvrir-demo-verre=\(entree.frame)")
        XCTAssertGreaterThanOrEqual(entree.frame.height, cibleMin, "Cible trop petite : ouvrir-demo-verre (\(entree.frame.height) pt)")
        entree.tap()
        pause(2)
        capturer(app, "17-composants-verre")
        for id in ["demo-contacts", "demo-plus", "demo-nouvelle", "demo-principal"] {
            let b = app.buttons[id]
            if b.waitForExistence(timeout: 5) {
                print("CADRE \(id)=\(b.frame)")
                XCTAssertGreaterThanOrEqual(b.frame.height, cibleMin, "Cible trop petite : \(id) (\(b.frame.height) pt)")
            } else {
                XCTFail("Bouton absent : \(id)")
            }
        }
        for (i, segment) in ["Appels", "Ventes", "Discussions", "Services"].enumerated() {
            let s = app.buttons[segment]
            if s.waitForExistence(timeout: 5) {
                print("CADRE segment \(segment)=\(s.frame)")
                s.tap()
                pause(1.5)
                XCTAssertTrue(s.isSelected, "Segment non sélectionné : \(segment)")
                capturer(app, String(format: "%02d-segment-%@", 18 + i, segment.lowercased()))
            } else {
                XCTFail("Segment absent : \(segment)")
            }
        }
        // Appui long sur le bouton principal : la réaction interactive du verre est filmée.
        let principal = app.buttons["demo-principal"]
        if principal.exists {
            principal.press(forDuration: 1.2)
            pause(1)
            capturer(app, "22-bouton-principal")
        }
        // Retour par le bouton système de la barre de navigation.
        let retour = app.navigationBars.buttons.firstMatch
        if retour.waitForExistence(timeout: 5) {
            retour.tap()
            pause(1.5)
            XCTAssertTrue(entree.waitForExistence(timeout: 5), "Retour à Messages impossible")
        } else {
            XCTFail("Bouton retour introuvable")
        }
        pause(1.5)
        capturer(app, "23-fin")
    }

    /// Referme l'introduction « Glisser pour écrire » du clavier (bouton « Continue » / « Continuer ») si elle est
    /// affichée, dans l'app ou au niveau du système. Pas de `app.tap()` de réveil : il fermerait le clavier ou
    /// toucherait la carte de file ; le moniteur d'interruption se déclenche au geste suivant du test.
    @MainActor
    private func fermerIntroClavier(_ app: XCUIApplication) {
        let p = NSPredicate(format: "label == %@ OR label == %@", "Continue", "Continuer")
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        for source in [app, springboard] {
            let bouton = source.buttons.matching(p).firstMatch
            if bouton.waitForExistence(timeout: 0.5) {
                bouton.tap()
                pause(0.8)
                return
            }
        }
        // Rien de visible : on laisse le moniteur d'interruption traiter une éventuelle alerte au prochain geste.
    }

    /// Un élément par son identifiant d'accessibilité, quel que soit son type.
    @MainActor
    private func parIdentifiant(_ app: XCUIApplication, _ id: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: id).firstMatch
    }

    /// Un bouton par son identifiant d'accessibilité, ou à défaut par le début de son libellé.
    @MainActor
    private func bouton(_ app: XCUIApplication, id: String, libelle: String) -> XCUIElement {
        let p = NSPredicate(format: "identifier == %@ OR label == %@ OR label BEGINSWITH %@", id, libelle, libelle + ",")
        return app.buttons.matching(p).firstMatch
    }

    /// Le champ « Parle à Fuzti » : d'abord par identifiant, sinon par libellé ou texte d'invite. Seulement des
    /// `textFields` (un TextField SwiftUI, même `axis: .vertical`, est un champ de texte pour XCUITest).
    /// Isolée sur l'acteur principal, comme `pause` et les requêtes XCUI qu'elle appelle (Swift 6, Xcode 26).
    @MainActor
    private func champPrompt(_ app: XCUIApplication) -> XCUIElement? {
        let parIdentifiant = app.textFields["champ-prompt"]
        let parTexte = app.textFields.matching(NSPredicate(
            format: "label BEGINSWITH %@ OR placeholderValue BEGINSWITH %@", "Parle à Fuzti", "Parle à Fuzti")).firstMatch
        let fin = Date().addingTimeInterval(10)
        repeat {
            if parIdentifiant.exists { return parIdentifiant }
            if parTexte.exists { return parTexte }
            pause(0.5)
        } while Date() < fin
        return nil
    }

    /// Referme les bannières du simulateur (« Ready for Apple Intelligence »…) en les poussant vers le haut.
    @MainActor
    private func fermerNotifications(attente: TimeInterval = 4) {
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let banniere = springboard.descendants(matching: .any)
            .matching(NSPredicate(format: "label CONTAINS[c] %@ OR identifier == %@", "Apple Intelligence", "NotificationShortLookView"))
            .firstMatch
        guard banniere.waitForExistence(timeout: attente) else { return }
        let f = banniere.frame
        if f.width > 1, f.height > 1, f.minY.isFinite {
            let haut = springboard.coordinate(withNormalizedOffset: .zero)
            let depart = haut.withOffset(CGVector(dx: f.midX, dy: f.midY))
            depart.press(forDuration: 0.05, thenDragTo: haut.withOffset(CGVector(dx: f.midX, dy: max(0, f.minY - 120))))
        }
        pause(1)
    }

    @MainActor
    private func onglet(_ app: XCUIApplication, _ titre: String) -> XCUIElement {
        app.tabBars.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", titre)).firstMatch
    }

    @MainActor
    private func pause(_ s: TimeInterval) { RunLoop.current.run(until: Date().addingTimeInterval(s)) }

    @MainActor
    private func capturer(_ app: XCUIApplication, _ nom: String) {
        let image = app.screenshot()
        let piece = XCTAttachment(screenshot: image)
        piece.name = nom
        piece.lifetime = .keepAlways
        add(piece)
        if let dossier = ProcessInfo.processInfo.environment["FZ_CAPTURES"], !dossier.isEmpty {
            let url = URL(fileURLWithPath: dossier, isDirectory: true)
            try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
            try? image.pngRepresentation.write(to: url.appendingPathComponent(nom + ".png"))
        }
    }
}
