import SwiftUI

// Copie de Fuzti/App/VerreSysteme.swift (app iOS) : le verre liquide officiel d'Apple (iOS 26) pour les boutons et les surfaces rondes, avec un repli système
// avant iOS 26. Aucune imitation : sur iOS 26, ce sont les styles et l'effet du système (`.glass`, `.glassProminent`,
// `.glassEffect`) ; avant, les styles système `.bordered` / `.borderedProminent` et un matériau système.
// Les sélecteurs de pages et les filtres, eux, sont des `Picker` `.segmented` : le système les dessine en verre sur
// iOS 26 et en contrôle segmenté classique avant.

extension Color {
    /// L'accent cyan de Fuzti (#55E2F8), seulement pour une action principale qui l'était déjà.
    static let accentFuzti = Color(red: 0x55 / 255, green: 0xE2 / 255, blue: 0xF8 / 255)
    /// Le texte posé sur l'accent cyan (contraste suffisant sur #55E2F8).
    static let encreSurAccent = Color(red: 0x0B / 255, green: 0x1A / 255, blue: 0x33 / 255)
}

/// Un bouton en verre système. `principal` : verre teinté de l'accent cyan (`.glassProminent`), réservé à l'action
/// principale d'un écran. `.large` garde une cible d'au moins 44 pt ; la police reste celle du système.
struct BoutonVerre: ViewModifier {
    enum Forme { case capsule, cercle }

    var principal = false
    var forme: Forme = .capsule

    private var bord: ButtonBorderShape { forme == .cercle ? .circle : .capsule }

    func body(content: Content) -> some View {
        if #available(iOS 26.0, *) {
            if principal {
                content
                    .buttonStyle(.glassProminent)
                    .tint(Color.accentFuzti)
                    .foregroundStyle(Color.encreSurAccent)
                    .buttonBorderShape(bord)
                    .controlSize(.large)
            } else {
                content
                    .buttonStyle(.glass)
                    .buttonBorderShape(bord)
                    .controlSize(.large)
            }
        } else {
            if principal {
                content
                    .buttonStyle(.borderedProminent)
                    .tint(Color.accentFuzti)
                    .foregroundStyle(Color.encreSurAccent)
                    .buttonBorderShape(bord)
                    .controlSize(.large)
            } else {
                content
                    .buttonStyle(.bordered)
                    .buttonBorderShape(bord)
                    .controlSize(.large)
            }
        }
    }
}

/// Une surface en verre système sous un contenu déjà dessiné (le rond d'une action du Wallet, la loupe du Bureau) :
/// `.glassEffect` interactif sur iOS 26, le matériau système fin avant.
struct VerreForme<S: Shape>: ViewModifier {
    let forme: S

    func body(content: Content) -> some View {
        if #available(iOS 26.0, *) {
            content.glassEffect(.regular.interactive(), in: forme)
        } else {
            content.background(.thinMaterial, in: forme)
        }
    }
}

extension View {
    /// Raccourci : `.boutonVerre()`, `.boutonVerre(principal: true)`, `.boutonVerre(forme: .cercle)`.
    func boutonVerre(principal: Bool = false, forme: BoutonVerre.Forme = .capsule) -> some View {
        modifier(BoutonVerre(principal: principal, forme: forme))
    }

    /// Raccourci : `.verre(Circle())`.
    func verre<S: Shape>(_ forme: S) -> some View {
        modifier(VerreForme(forme: forme))
    }
}
