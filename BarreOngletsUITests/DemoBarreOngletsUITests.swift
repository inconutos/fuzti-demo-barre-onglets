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
        let champ = app.textFields["champ-prompt"].exists ? app.textFields["champ-prompt"] : app.textViews["champ-prompt"]
        XCTAssertTrue(champ.waitForExistence(timeout: 10), "Champ « Parle à Fuzti » introuvable")
        if barre.exists {
            XCTAssertLessThanOrEqual(champ.frame.maxY, barre.frame.minY + 1, "La barre de prompt passe sous la barre d'onglets")
        }
        champ.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 10), "Le clavier ne s'est pas ouvert")
        pause(1)
        champ.typeText("Bonjour Fuzti")
        pause(1.5)
        capturer(app, "12-clavier-ouvert")
        XCTAssertLessThanOrEqual(champ.frame.maxY, app.keyboards.firstMatch.frame.minY + 1, "Le clavier cache la barre de prompt")
        pause(2)
        capturer(app, "13-fin")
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
