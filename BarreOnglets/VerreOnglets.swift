import SwiftUI
import UIKit

/// Le verre de la barre de prompt : le MÊME matériau Liquid Glass natif que la barre d'onglets système d'iOS 26
/// (`.glassEffect(.regular)`, sans teinte ni couleur ajoutée), sur la même forme de capsule (rayon = moitié de la
/// hauteur au repos ; les coins restent ceux de la capsule quand la puce Auto ajoute une ligne). Avant iOS 26, le
/// matériau système des barres (`.bar`), comme la barre d'onglets classique.
struct VerreBarreOnglets: ViewModifier {
    var rayon: CGFloat

    func body(content: Content) -> some View {
        let forme = RoundedRectangle(cornerRadius: rayon, style: .continuous)
        if #available(iOS 26.0, *) {
            content.glassEffect(.regular.interactive(), in: forme)
        } else {
            content.background(.bar, in: forme)
        }
    }
}

/// Marges gauche et droite de la barre d'onglets système, depuis les bords de la fenêtre : la barre de prompt prend
/// exactement la même longueur (bords alignés). Lues sur la vue UIKit de la barre (sa capsule de verre sur iOS 26) ;
/// à défaut, la marge habituelle.
struct MargesBarreOnglets: Equatable {
    var gauche: CGFloat
    var droite: CGFloat

    static var secours: MargesBarreOnglets {
        if #available(iOS 26.0, *) { return MargesBarreOnglets(gauche: 21, droite: 21) }
        return MargesBarreOnglets(gauche: 12, droite: 12)
    }

    @MainActor
    static func lire() -> MargesBarreOnglets? {
        guard let fenetre = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene })
                .flatMap(\.windows).first(where: \.isKeyWindow),
              let barre = premiereBarre(dans: fenetre), !barre.isHidden, barre.bounds.width > 0 else { return nil }
        let largeur = fenetre.bounds.width
        let cadreBarre = barre.convert(barre.bounds, to: fenetre)
        // La barre elle-même est déjà la capsule (plus étroite que la fenêtre).
        if cadreBarre.width < largeur - 4 { return MargesBarreOnglets(gauche: cadreBarre.minX, droite: largeur - cadreBarre.maxX) }
        // Sinon, la plus large vue intérieure plus étroite que la barre : la capsule de verre (iOS 26).
        var capsule: CGRect?
        for v in descendants(barre) where !v.isHidden && v.alpha > 0.01 {
            let r = v.convert(v.bounds, to: fenetre)
            guard r.height >= 40, r.width >= 150, r.width < cadreBarre.width - 4 else { continue }
            if capsule.map({ r.width > $0.width }) ?? true { capsule = r }
        }
        guard let c = capsule else { return nil }
        return MargesBarreOnglets(gauche: max(0, c.minX), droite: max(0, largeur - c.maxX))
    }

    private static func premiereBarre(dans v: UIView) -> UITabBar? {
        if let t = v as? UITabBar { return t }
        for s in v.subviews { if let t = premiereBarre(dans: s) { return t } }
        return nil
    }

    private static func descendants(_ v: UIView) -> [UIView] {
        v.subviews.flatMap { [$0] + descendants($0) }
    }
}

extension View {
    /// Lit les marges de la barre d'onglets système une fois qu'elle est affichée (quelques essais au départ).
    func lireMargesBarreOnglets(_ marges: Binding<MargesBarreOnglets>) -> some View {
        task { @MainActor in
            for _ in 0..<20 {
                if let m = MargesBarreOnglets.lire() {
                    if m != marges.wrappedValue { marges.wrappedValue = m }
                    return
                }
                try? await Task.sleep(for: .milliseconds(150))
            }
        }
    }
}
