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
struct AccueilDemo: View {
    @State private var saisie = ""
    @FocusState private var focus: Bool

    private static let image: UIImage? = UIImage(named: "terrasse")

    var body: some View {
        ZStack(alignment: .bottom) {
            fond
                .ignoresSafeArea()
                .contentShape(Rectangle())
                .onTapGesture { focus = false }
                .accessibilityIdentifier("accueil-fond")
            // La barre respecte la zone sûre de l'onglet : elle reste au-dessus de la barre d'onglets système, et le
            // clavier la remonte sans déplacer l'image (qui ignore les zones sûres).
            BarrePrompt(saisie: $saisie, focus: $focus)
                .padding(.horizontal, 12)
                .padding(.bottom, 8)
        }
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
