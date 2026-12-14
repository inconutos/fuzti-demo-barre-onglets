import SwiftUI
import UIKit

/// Mini-démo autonome : la barre d'onglets OFFICIELLE d'Apple (TabView + API `Tab`). Compilée avec le SDK iOS 26,
/// c'est la vraie barre Liquid Glass avec sa lentille native. Aucune personnalisation de la barre : ni fond, ni teinte,
/// ni calque, ni option de compatibilité de l'ancien design dans l'Info.plist.
@main
struct BarreOngletsApp: App {
    init() {
        // Captures rapides : réglages par défaut à chaque lancement (la puce affiche toujours « Auto Équilibré »).
        if EtatDemo.courant != nil {
            for cle in [ReglagesFuzti.cleModele, ReglagesFuzti.cleEffort, ReglagesFuzti.cleVitesse] {
                UserDefaults.standard.removeObject(forKey: cle)
            }
        }
    }

    var body: some Scene {
        WindowGroup {
            RacineOnglets()
                .preferredColorScheme(.dark)
        }
    }
}

/// Captures rapides : `xcrun simctl launch … com.fuzti.demo.barre -FZEtat <nom>` remplit le domaine d'arguments de
/// `UserDefaults` ; l'app s'ouvre directement dans cet état (workflow captures-rapides.yml). Sans argument (lancement
/// normal, test XCUITest) : `courant == nil` et le comportement est strictement identique.
enum EtatDemo: String, CaseIterable {
    case accueil, clavier, texte, configurer, reflexion, reponse, file, bureau, messages, wallet, profil, verre
    /// Bureau défilé jusqu'à la dernière conversation (Bureau.swift).
    case bureauBas = "bureau-bas"

    /// nil = lancement normal : aucun changement de comportement.
    static let courant: EtatDemo? = UserDefaults.standard.string(forKey: "FZEtat").flatMap(EtatDemo.init(rawValue:))

    /// L'onglet affiché au lancement.
    var onglet: Onglet {
        switch self {
        case .bureau, .bureauBas: .bureau
        case .messages, .verre: .messages
        case .wallet: .wallet
        case .profil: .profil
        default: .accueil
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
    @State private var onglet: Onglet = EtatDemo.courant?.onglet ?? .accueil
    /// Messages non lus (valeur fixe de démonstration).
    private let nonLus = 3

    var body: some View {
        TabView(selection: $onglet) {
            ForEach(Onglet.allCases, id: \.self) { o in
                Tab(o.titre, systemImage: o.symbole, value: o) {
                    NavigationStack {
                        // Barre du haut masquée, sauf sur Messages (entrée « Composants en verre ») et sur le Bureau
                        // (grand titre système « Bureau »).
                        ecran(o)
                            .toolbar(o == .messages || o == .bureau ? .visible : .hidden, for: .navigationBar)
                    }
                    // Le Bureau est une page claire, comme sur le site (la barre d'onglets n'est pas touchée).
                    .environment(\.colorScheme, o == .bureau ? .light : .dark)
                }
                .badge(o == .messages ? nonLus : 0)
            }
        }
    }

    @ViewBuilder private func ecran(_ o: Onglet) -> some View {
        switch o {
        case .accueil: AccueilDemo()
        // Messages : le fond de la page et, dans la barre du haut, l'entrée de l'écran « Composants en verre » (DemoVerre.swift).
        case .messages: MessagesDemo()
        // Bureau : la page native (Bureau.swift), plus l'image plate fond-bureau.png.
        case .bureau: BureauDemo()
        default: EcranFond(titre: o.titre, image: "fond-" + o.rawValue)
        }
    }
}

/// Onglet Accueil : l'image `terrasse.png` en plein écran (fond sombre si elle est absente) et la barre
/// « Parle à Fuzti » posée juste au-dessus de la TabView.
///
/// 100 % natif : la barre de prompt est posée par `.safeAreaInset(edge: .bottom)` sur le contenu de l'onglet. Clavier
/// fermé, elle est juste au-dessus de la barre d'onglets ; clavier ouvert, l'évitement du clavier de SwiftUI la
/// remonte juste au-dessus de lui, avec l'animation du système. Le fond ignore les zones sûres : il ne bouge jamais.
/// Aucun suivi manuel du clavier, aucune action sur la barre d'onglets (recouverte par le clavier, comportement système).
struct AccueilDemo: View {
    @State private var saisie = ""
    @FocusState private var focus: Bool
    /// Marges de la barre d'onglets système : la barre de prompt a exactement la même longueur.
    @State private var marges = MargesBarreOnglets.secours

    private static let image: UIImage? = UIImage(named: "terrasse")

    var body: some View {
        fond
            .ignoresSafeArea()
            .contentShape(Rectangle())
            .onTapGesture { focus = false }
            .accessibilityIdentifier("accueil-fond")
            .lireMargesBarreOnglets($marges)
            .safeAreaInset(edge: .bottom, spacing: 0) {
                BarrePrompt(saisie: $saisie, focus: $focus)
                    .padding(.leading, marges.gauche)
                    .padding(.trailing, marges.droite)
                    .padding(.bottom, 8)
            }
            .task {
                // Captures rapides : clavier ouvert (et texte saisi) après l'apparition. Le @FocusState n'a pas de valeur
                // initiale ; la fenêtre doit être clé, sinon le focus est ignoré.
                guard let e = EtatDemo.courant, [.clavier, .texte, .configurer, .reflexion].contains(e) else { return }
                if e == .texte { saisie = "Trouve-moi un trajet pour Lyon demain matin" }
                try? await Task.sleep(for: .milliseconds(400))
                focus = true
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

/// Les autres onglets : l'image de fond de la vraie page (`Resources/fond-<onglet>.png`) en plein écran, alignée en
/// haut ; si elle manque, un fond sombre avec le titre de l'onglet. Pas de barre de prompt sur ces onglets (l'app
/// n'en a pas).
struct EcranFond: View {
    let titre: String
    let image: String

    var body: some View {
        Group {
            if let ui = UIImage(named: image) {
                GeometryReader { g in
                    Image(uiImage: ui)
                        .resizable()
                        .scaledToFill()
                        .frame(width: g.size.width, height: g.size.height, alignment: .top)
                        .clipped()
                }
                .accessibilityLabel(titre)
            } else {
                ZStack {
                    Color(red: 0.05, green: 0.06, blue: 0.1)
                    Text(titre)
                        .font(.largeTitle.weight(.semibold))
                        .foregroundStyle(.white)
                }
            }
        }
        .ignoresSafeArea()
        .accessibilityIdentifier("titre-" + titre)
    }
}
