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
        jetons.append(centre.addObserver(forName: UIResponder.keyboardWillChangeFrameNotification, object: nil, queue: .main) { [weak self] n in
            let fin = (n.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? NSValue)?.cgRectValue
            let animation = SuiviClavier.animation(n)
            MainActor.assumeIsolated { self?.poser(SuiviClavier.recouvrement(fin), animation) }
        })
        // Fermeture : remise à zéro avec la même animation que le clavier, quoi que dise le dernier cadre reçu.
        jetons.append(centre.addObserver(forName: UIResponder.keyboardWillHideNotification, object: nil, queue: .main) { [weak self] n in
            let animation = SuiviClavier.animation(n)
            MainActor.assumeIsolated { self?.poser(0, animation) }
        })
        // Filet de sécurité : clavier caché, la hauteur est à zéro (sans animation si elle ne l'était pas encore).
        jetons.append(centre.addObserver(forName: UIResponder.keyboardDidHideNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.poser(0, nil)
                self?.enCours = false
            }
        })
    }

    private func poser(_ h: CGFloat, _ animation: Animation?) {
        guard abs(h - hauteur) > 0.5 else { return }
        withAnimation(animation) { hauteur = h }
    }

    /// Hauteur du clavier qui recouvre la fenêtre, depuis son bas : 0 si le cadre de fin est hors de la fenêtre
    /// (clavier fermé, flottant ou caché), jamais une hauteur négative ni plus grande que la fenêtre.
    static func recouvrement(_ fin: CGRect?) -> CGFloat {
        guard let fin, fin.height > 0, fin.width > 0 else { return 0 }
        let fenetre = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first?.keyWindow?.bounds
            ?? UIScreen.main.bounds
        let commun = fenetre.intersection(fin)
        guard !commun.isNull, commun.height > 0 else { return 0 }
        return max(0, fenetre.maxY - commun.minY)
    }

    /// L'animation du clavier, lue dans sa notification : sa durée, et pour la courbe propre au clavier (7) une courbe
    /// de Bézier qui l'approche (départ rapide, arrivée très douce) ; sinon un ease-in-out de même durée.
    nonisolated static func animation(_ n: Notification) -> Animation? {
        let duree = (n.userInfo?[UIResponder.keyboardAnimationDurationUserInfoKey] as? NSNumber)?.doubleValue ?? 0.25
        let courbe = (n.userInfo?[UIResponder.keyboardAnimationCurveUserInfoKey] as? NSNumber)?.intValue ?? 7
        guard duree > 0 else { return nil }
        if courbe == 7 { return .timingCurve(0.38, 0.7, 0.125, 1, duration: duree) }
        return .easeInOut(duration: duree)
    }
}
