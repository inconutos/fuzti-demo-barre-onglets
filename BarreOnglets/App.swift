import SwiftUI
import UIKit

/// Mini-démo autonome : la barre d'onglets OFFICIELLE d'Apple (TabView + API `Tab`). Compilée avec le SDK iOS 26,
/// c'est la vraie barre Liquid Glass avec sa lentille native. Aucune personnalisation de la barre : ni fond, ni teinte,
/// ni calque, ni option de compatibilité de l'ancien design dans l'Info.plist.
@main
struct BarreOngletsApp: App {
    var body: some Scene {
        WindowGroup {
            RacineOnglets()
                .preferredColorScheme(.dark)
        }
    }
}

enum Onglet: String, Hashable, CaseIterable {
    case accueil, bureau, messages, wallet, profil

    var titre: String {
        switch self {
        case .accueil: "Accueil"
        case .bureau: "Bureau"
        case .messages: "Messages"
        case .wallet: "Wallet"
        case .profil: "Profil"
        }
    }

    var symbole: String {
        switch self {
        case .accueil: "house"
        case .bureau: "briefcase"
        case .messages: "bubble.left"
        case .wallet: "wallet.bifold"
        case .profil: "person.crop.circle"
        }
    }
}

struct RacineOnglets: View {
    @State private var onglet: Onglet = .accueil
    /// Messages non lus (valeur fixe de démonstration).
    private let nonLus = 3

    var body: some View {
        TabView(selection: $onglet) {
            ForEach(Onglet.allCases, id: \.self) { o in
                Tab(o.titre, systemImage: o.symbole, value: o) {
                    NavigationStack {
                        ecran(o)
                            .toolbar(.hidden, for: .navigationBar)
                    }
                }
                .badge(o == .messages ? nonLus : 0)
            }
        }
    }

    @ViewBuilder private func ecran(_ o: Onglet) -> some View {
        switch o {
        case .accueil: AccueilDemo()
        default: EcranTitre(titre: o.titre)
        }
    }
}

/// Onglet Accueil : l'image `terrasse.png` en plein écran (fond sombre si elle est absente) et la barre
/// « Parle à Fuzti » posée juste au-dessus de la TabView.
///
/// Une seule source de vérité pour la position de la barre de prompt : `SuiviClavier` et la hauteur de la barre
/// d'onglets. Le contenu ignore TOUTES les zones sûres (barre d'onglets et clavier, tous les bords) : SwiftUI ne le
/// décale jamais lui-même, il n'y a donc ni double décalage ni position restée accrochée. La barre est placée depuis
/// le bas de l'écran : juste au-dessus de la barre d'onglets clavier fermé, collée au clavier clavier ouvert.
struct AccueilDemo: View {
    @State private var saisie = ""
    @FocusState private var focus: Bool
    @State private var clavier = SuiviClavier()
    /// Haut de la barre d'onglets système depuis le bas de l'écran, relevé seulement clavier fermé.
    @State private var basOnglets: CGFloat = AccueilDemo.basEstime
    /// Dernière mesure lue, appliquée quand le clavier est complètement refermé.
    @State private var derniereMesure: CGFloat = 0

    private static let image: UIImage? = UIImage(named: "terrasse")

    private static var fenetre: CGRect {
        UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first?.keyWindow?.bounds ?? UIScreen.main.bounds
    }

    private static var basEstime: CGFloat {
        let s = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
        return (s?.keyWindow?.safeAreaInsets.bottom ?? 34) + 49
    }

    /// Distance du bas de l'écran au bas de la barre de prompt.
    private var basPrompt: CGFloat { clavier.hauteur > 0 ? clavier.hauteur + 8 : basOnglets + 8 }

    var body: some View {
        ZStack {
            // Mesure seulement : un calque vide qui respecte la zone sûre de la barre d'onglets et ignore le clavier.
            // Son bas est le haut de la barre d'onglets (lu dans le repère de la fenêtre, pas dans les zones sûres).
            GeometryReader { g in
                let bas = g.frame(in: .global).maxY
                Color.clear
                    .onAppear { mesurer(Self.fenetre.maxY - bas) }
                    .onChange(of: bas) { _, y in mesurer(Self.fenetre.maxY - y) }
            }
            .ignoresSafeArea(.keyboard)
            .allowsHitTesting(false)
            .accessibilityHidden(true)

            // Le contenu : plein écran, aucune zone sûre.
            ZStack(alignment: .bottom) {
                fond
                    .contentShape(Rectangle())
                    .onTapGesture { focus = false }
                    .accessibilityIdentifier("accueil-fond")
                BarrePrompt(saisie: $saisie, focus: $focus)
                    .padding(.horizontal, 12)
                    .padding(.bottom, basPrompt)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
            .ignoresSafeArea()
        }
        .ignoresSafeArea(.keyboard)
        .onChange(of: clavier.enCours) { _, enCours in
            if !enCours { mesurer(derniereMesure) }
        }
    }

    /// La barre d'onglets se masque quand le clavier s'ouvre : sa hauteur n'est jamais relue à ce moment-là.
    private func mesurer(_ h: CGFloat) {
        derniereMesure = h
        guard !clavier.enCours, clavier.hauteur == 0, h > 0, h < 160, abs(h - basOnglets) > 0.5 else { return }
        basOnglets = h
    }

    @ViewBuilder private var fond: some View {
        if let image = Self.image {
            GeometryReader { g in
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .frame(width: g.size.width, height: g.size.height)
                    .clipped()
            }
        } else {
            LinearGradient(colors: [Color(red: 0.02, green: 0.04, blue: 0.12), Color(red: 0.06, green: 0.09, blue: 0.2)],
                           startPoint: .top, endPoint: .bottom)
        }
    }
}

/// Les autres onglets : un simple titre sur fond sombre.
struct EcranTitre: View {
    let titre: String
    var body: some View {
        ZStack {
            Color(red: 0.05, green: 0.06, blue: 0.1).ignoresSafeArea()
            Text(titre)
                .font(.largeTitle.weight(.semibold))
                .foregroundStyle(.white)
                .accessibilityIdentifier("titre-" + titre)
        }
    }
}
