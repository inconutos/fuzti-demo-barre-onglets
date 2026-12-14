import SwiftUI
import UIKit

/// Onglet Bureau : une vraie page native (plus l'image plate `fond-bureau.png`), mêmes contenus et même logique que le
/// Bureau du site (code/web/src/demo/bureau-final.tsx, bureau-data.ts) :
/// - grand titre système « Bureau » (navigationTitle large), fond clair groupé du système, un seul accent #0058B8 ;
/// - en haut, l'illustration de Fuzty à son bureau (Resources/bureau-fuzty.jpg, recadrage de fuzty-bleu.jpg, apparence
///   inchangée) en tête d'une section, rien posé dessus, et juste dessous l'action principale « Transactions »
///   (point rouge quand une action attend, chevron système) ;
/// - les étagères du site (Mes biens, Fichiers, Créations de Fuzti, Favoris, Tâches planifiées, Archives, Coffre-fort)
///   dans une seule section groupée : SF Symbols, compteur en gris à droite, chevron système, 44 pt minimum ;
/// - « Mes conversations » : en-tête avec le tri en Picker système (menu natif « Récentes » et ses options réelles),
///   lignes vignette 44 pt (rayon 10 = rayon de la section 26 − marge 16), titre, « Ouvert le … · Nature ».
/// Données fictives de démonstration recopiées du site (aucune donnée réelle). La List passe sous la barre d'onglets
/// officielle (marge de sécurité native) : la dernière ligne reste entièrement visible au-dessus d'elle.
struct BureauDemo: View {
    /// L'unique accent de la page (palette 90/10 : neutres + #0058B8).
    static let accent = Color(red: 0, green: 0x58 / 255, blue: 0xB8 / 255)
    /// Rayon des sections groupées d'iOS 26 ; vignettes : 26 − 16 (marge de ligne) = 10.
    static let rayonSection: CGFloat = 26
    static let rayonVignette: CGFloat = rayonSection - 16

    @State private var tri: TriBureau = .recentes

    private static let imageBandeau: UIImage? = UIImage(named: "bureau-fuzty.jpg")

    var body: some View {
        ScrollViewReader { defilement in
            List {
                // 1. L'illustration en tête de section, puis l'action principale.
                Section {
                    bandeau
                        .listRowInsets(EdgeInsets())
                        .listRowSeparator(.hidden)
                    NavigationLink {
                        PageBureau(titre: "Transactions")
                    } label: {
                        LigneTransactions(actionEnAttente: true)
                    }
                    .accessibilityIdentifier("bureau-transactions")
                }

                // 2. Les étagères : une seule liste groupée.
                Section {
                    ForEach(EtagereBureau.toutes) { e in
                        NavigationLink {
                            PageBureau(titre: e.titre)
                        } label: {
                            LabeledContent {
                                Text(e.compteur)
                            } label: {
                                Label {
                                    Text(e.titre)
                                } icon: {
                                    Image(systemName: e.symbole).foregroundStyle(Self.accent)
                                }
                            }
                            .frame(minHeight: 44)
                        }
                        .accessibilityIdentifier("bureau-" + e.id)
                    }
                }

                // 3. Mes conversations, triées par le sélecteur système.
                Section {
                    let lignes = ConversationBureau.liste(tri)
                    if lignes.isEmpty {
                        Text("Aucune conversation ici pour l’instant.")
                            .foregroundStyle(.secondary)
                            .frame(minHeight: 44)
                    }
                    ForEach(lignes) { c in
                        NavigationLink {
                            PageBureau(titre: c.titre)
                        } label: {
                            LigneConversation(conversation: c)
                        }
                        .id(c.id)
                    }
                } header: {
                    HStack(alignment: .center) {
                        Text("Mes conversations")
                            .font(.title3.weight(.semibold))
                            .foregroundStyle(.primary)
                        Spacer(minLength: 8)
                        Picker("Afficher", selection: $tri) {
                            ForEach(TriBureau.allCases) { t in Text(t.libelle).tag(t) }
                        }
                        .pickerStyle(.menu)
                        .labelsHidden()
                        .frame(minHeight: 44)
                        .accessibilityIdentifier("bureau-tri")
                    }
                    .textCase(nil)
                    .accessibilityIdentifier("bureau-conversations")
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("Bureau")
            .navigationBarTitleDisplayMode(.large)
            .tint(Self.accent)
            .accessibilityIdentifier("titre-Bureau")
            .task {
                // Captures rapides : « bureau-bas » défile jusqu'à la dernière conversation (en-tête de la section et
                // dernière ligne visibles au-dessus de la barre d'onglets). Sans argument : rien.
                guard EtatDemo.courant == .bureauBas, let derniere = ConversationBureau.liste(tri).last else { return }
                try? await Task.sleep(for: .milliseconds(500))
                defilement.scrollTo(derniere.id, anchor: .bottom)
            }
        }
    }

    @ViewBuilder private var bandeau: some View {
        Group {
            if let ui = Self.imageBandeau {
                Image(uiImage: ui)
                    .resizable()
                    .scaledToFill()
            } else {
                LinearGradient(colors: [Color(white: 0.85), Color(white: 0.93)], startPoint: .top, endPoint: .bottom)
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: 206)
        .clipped()
        .accessibilityElement()
        .accessibilityLabel("Fuzti à son bureau")
        .accessibilityAddTraits(.isImage)
        .accessibilityIdentifier("bureau-illustration")
    }
}

/// « Transactions » : la première action du Bureau (les Deal Rooms en sont une étape). Pas de nombre, seulement un
/// point rouge quand quelque chose t'attend (comme le site).
private struct LigneTransactions: View {
    let actionEnAttente: Bool

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "arrow.left.arrow.right")
                .font(.body.weight(.semibold))
                .foregroundStyle(BureauDemo.accent)
                .frame(width: 28)
            Text("Transactions")
                .font(.body.weight(.semibold))
            Spacer(minLength: 8)
            if actionEnAttente {
                Circle()
                    .fill(Color.red)
                    .frame(width: 9, height: 9)
                    .accessibilityHidden(true)
            }
        }
        .frame(minHeight: 52)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(actionEnAttente ? "Transactions — une action t’attend" : "Transactions")
    }
}

/// Une conversation : vignette 44 pt (ou tuile neutre), titre, « Ouvert le … · Nature ». Rien à droite que le chevron.
private struct LigneConversation: View {
    let conversation: ConversationBureau

    var body: some View {
        HStack(spacing: 12) {
            vignette
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 4) {
                    if conversation.epinglee {
                        Image(systemName: "pin.fill")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .accessibilityLabel("Épinglée")
                    }
                    Text(conversation.titre)
                        .lineLimit(1)
                }
                Text(conversation.ouvert + " · " + conversation.nature)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
        }
        .padding(.vertical, 4)
        .frame(minHeight: 44)
    }

    @ViewBuilder private var vignette: some View {
        let forme = RoundedRectangle(cornerRadius: BureauDemo.rayonVignette, style: .continuous)
        if let nom = conversation.vignette, let ui = UIImage(named: "bureau-vignette-" + nom + ".jpg") {
            Image(uiImage: ui)
                .resizable()
                .scaledToFill()
                .frame(width: 44, height: 44)
                .clipShape(forme)
                .accessibilityHidden(true)
        } else {
            forme
                .fill(Color(.tertiarySystemFill))
                .frame(width: 44, height: 44)
                .overlay(Image(systemName: "bubble.left").foregroundStyle(.secondary))
                .accessibilityHidden(true)
        }
    }
}

/// La page ouverte par une ligne : simple écran de démo (la démo ne recopie pas les sous-pages du Bureau).
private struct PageBureau: View {
    let titre: String

    var body: some View {
        List {
            Text("Page non incluse dans cette démo.")
                .foregroundStyle(.secondary)
        }
        .listStyle(.insetGrouped)
        .navigationTitle(titre)
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - Données de démonstration (recopiées de bureau-data.ts et bureau-tiroir-ui.tsx, fictives)

/// Les étagères du Bureau (MENU du site, même ordre) et leurs compteurs (shelfSubs).
struct EtagereBureau: Identifiable {
    let id: String
    let titre: String
    let symbole: String
    let compteur: String

    static let toutes: [EtagereBureau] = [
        .init(id: "biens", titre: "Mes biens", symbole: "house", compteur: ""),
        .init(id: "fichiers", titre: "Fichiers", symbole: "doc", compteur: "10 fichiers"),
        .init(id: "creations", titre: "Créations de Fuzti", symbole: "cube", compteur: "9 créations"),
        .init(id: "favoris", titre: "Favoris", symbole: "star", compteur: "5 favoris"),
        .init(id: "taches", titre: "Tâches planifiées", symbole: "checklist", compteur: "4 tâches"),
        .init(id: "archives", titre: "Archives", symbole: "archivebox", compteur: "Archivées auto · 1"),
        .init(id: "coffre", titre: "Coffre-fort", symbole: "lock", compteur: "Face ID · 6"),
    ]
}

/// Les options réelles du tri « Récentes ▾ » (filterOptions du site : catégories présentes, dans l'ordre du site).
enum TriBureau: String, CaseIterable, Identifiable {
    case recentes, epinglees, aToi, maison, argent, voyage, voiture, papiers, divers

    var id: String { rawValue }

    var libelle: String {
        switch self {
        case .recentes: "Récentes"
        case .epinglees: "Épinglées"
        case .aToi: "À toi de répondre"
        case .maison: "Maison"
        case .argent: "Argent"
        case .voyage: "Voyage"
        case .voiture: "Voiture"
        case .papiers: "Papiers"
        case .divers: "Divers"
        }
    }
}

/// Un tiroir de « Mes conversations » (DRAWERS du site, sans ceux archivés automatiquement), dans l'ordre « Récentes » :
/// épinglés d'abord, puis du plus récemment ouvert au plus ancien.
struct ConversationBureau: Identifiable {
    let id: String
    let titre: String
    let ouvert: String
    /// « Transaction » quand la discussion en a fait naître une, sinon sa catégorie (natureOf du site).
    let nature: String
    let vignette: String?
    let epinglee: Bool
    let aToi: Bool
    let categorie: TriBureau

    static let toutes: [ConversationBureau] = [
        .init(id: "maison", titre: "Comment acheter une maison sans risque ?", ouvert: "Ouvert le 20 oct.", nature: "Transaction", vignette: "villa", epinglee: true, aToi: true, categorie: .maison),
        .init(id: "papiers", titre: "Quels papiers pour renouveler mon passeport ?", ouvert: "Ouvert le 12 oct.", nature: "Papiers", vignette: "notaire", epinglee: true, aToi: false, categorie: .papiers),
        .init(id: "paiement", titre: "Comment payer un fournisseur à l’étranger ?", ouvert: "Ouvert le 19 oct.", nature: "Transaction", vignette: "change", epinglee: false, aToi: false, categorie: .argent),
        .init(id: "assurance", titre: "Quelle assurance choisir ?", ouvert: "Ouvert le 19 oct.", nature: "Transaction", vignette: nil, epinglee: false, aToi: true, categorie: .papiers),
        .init(id: "annonce", titre: "Aide-moi à écrire une annonce", ouvert: "Ouvert le 18 oct.", nature: "Transaction", vignette: "prado", epinglee: false, aToi: false, categorie: .voiture),
        .init(id: "voiture", titre: "Quelle voiture fiable pour moins de 4 millions ?", ouvert: "Ouvert le 18 oct.", nature: "Transaction", vignette: "3008", epinglee: false, aToi: false, categorie: .voiture),
        .init(id: "restaurant", titre: "Quel matériel pour ouvrir un petit restaurant ?", ouvert: "Ouvert le 16 oct.", nature: "Transaction", vignette: nil, epinglee: false, aToi: false, categorie: .divers),
        .init(id: "voyage", titre: "Idées pour un week-end à petit prix", ouvert: "Ouvert le 14 oct.", nature: "Voyage", vignette: "billet", epinglee: false, aToi: true, categorie: .voyage),
    ]

    static func liste(_ tri: TriBureau) -> [ConversationBureau] {
        switch tri {
        case .recentes: toutes
        case .epinglees: toutes.filter(\.epinglee)
        case .aToi: toutes.filter(\.aToi)
        default: toutes.filter { $0.categorie == tri }
        }
    }
}
