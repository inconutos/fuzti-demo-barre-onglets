import SwiftUI
import UIKit

/// Suit le clavier système : sa hauteur depuis le bas de l'écran, animée avec la durée et la courbe que donne la
/// notification du clavier, pour que ce qui est posé dessus monte et descend d'un seul mouvement, avec lui.
///
/// `enCours` est vrai de `keyboardWillShow` à `keyboardDidHide` : pendant ce temps la zone sûre basse change
/// (la barre d'onglets système se masque puis revient) et ne doit pas être relue.
@MainActor
@Observable
final class SuiviClavier {
    private(set) var hauteur: CGFloat = 0
    private(set) var enCours = false
    @ObservationIgnored private var jetons: [NSObjectProtocol] = []

    init() {
        let centre = NotificationCenter.default
        jetons.append(centre.addObserver(forName: UIResponder.keyboardWillShowNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.enCours = true }
        })
        jetons.append(centre.addObserver(forName: UIResponder.keyboardDidHideNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.hauteur = 0
                self?.enCours = false
            }
        })
        for nom in [UIResponder.keyboardWillChangeFrameNotification, UIResponder.keyboardWillHideNotification] {
            jetons.append(centre.addObserver(forName: nom, object: nil, queue: .main) { [weak self] n in
                let cache = n.name == UIResponder.keyboardWillHideNotification
                let fin = (n.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? NSValue)?.cgRectValue
                let duree = (n.userInfo?[UIResponder.keyboardAnimationDurationUserInfoKey] as? NSNumber)?.doubleValue ?? 0.25
                let courbe = (n.userInfo?[UIResponder.keyboardAnimationCurveUserInfoKey] as? NSNumber)?.intValue ?? 7
                MainActor.assumeIsolated { self?.changer(fin: cache ? nil : fin, duree: duree, courbe: courbe) }
            })
        }
    }

    private func changer(fin: CGRect?, duree: Double, courbe: Int) {
        let ecran = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first?.keyWindow?.bounds.height
            ?? UIScreen.main.bounds.height
        let h = fin.map { max(0, ecran - $0.minY) } ?? 0
        guard abs(h - hauteur) > 0.5 else { return }
        withAnimation(Self.animation(duree: duree, courbe: courbe)) { hauteur = h }
    }

    /// L'animation du clavier : sa durée, et pour la courbe propre au clavier (7) une courbe de Bézier qui
    /// l'approche (départ rapide, arrivée très douce) ; sinon un ease-in-out de même durée.
    static func animation(duree: Double, courbe: Int) -> Animation? {
        guard duree > 0 else { return nil }
        if courbe == 7 { return .timingCurve(0.38, 0.7, 0.125, 1, duration: duree) }
        return .easeInOut(duration: duree)
    }
}
