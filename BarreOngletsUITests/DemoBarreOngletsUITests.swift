import XCTest

/// Démo filmée : chaque onglet touché lentement, puis appui long + glissé sur la barre de l'Accueil au Profil et
/// retour (la loupe Liquid Glass suit le doigt), puis ouverture du clavier dans la barre « Parle à Fuzti ».
/// Les captures sont jointes au résultat et, si `FZ_CAPTURES` est donné (`TEST_RUNNER_FZ_CAPTURES`), écrites en PNG.
final class DemoBarreOngletsUITests: XCTestCase {

    private let titres = ["Accueil", "Bureau", "Messages", "Wallet", "Profil"]

    @MainActor
    func testDemoBarreOnglets() {
        // Démo : un écart est signalé, mais la vidéo va jusqu'au bout.
        continueAfterFailure = true
        let app = XCUIApplication()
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
        capturer(app, "15-fin")
    }

    /// Le champ « Parle à Fuzti » : d'abord par identifiant, sinon par libellé ou texte d'invite. Seulement des
    /// `textFields` (un TextField SwiftUI, même `axis: .vertical`, est un champ de texte pour XCUITest).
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
