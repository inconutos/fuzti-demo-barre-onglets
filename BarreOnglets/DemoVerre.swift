import SwiftUI
import UIKit

/// Onglet Messages de la démo : le fond de la vraie page, et en bas de la liste un bouton de verre système qui ouvre
/// l'écran « Composants en verre ».
struct MessagesDemo: View {
    var body: some View {
        // L'entrée est posée en bas de la liste, juste au-dessus de la barre d'onglets (zone sûre), alignée à droite :
        // elle ne cache plus la première conversation.
        EcranFond(titre: "Messages", image: "fond-messages")
            .safeAreaInset(edge: .bottom, spacing: 0) {
                HStack {
                    Spacer(minLength: 0)
                    NavigationLink {
                        DemoVerre()
                    } label: {
                        Label("Composants en verre", systemImage: "sparkles")
                            .font(.subheadline.weight(.semibold))
                    }
                    .boutonVerre()
                    .accessibilityIdentifier("ouvrir-demo-verre")
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 10)
            }
    }
}

/// Le rendu à filmer : des sélecteurs segmentés système et des boutons en verre système, posés sur le même fond
/// que l'onglet Messages. Aucune imitation : `Picker` `.segmented`, `.buttonStyle(.glass)`, `.glassProminent`
/// (accent cyan, seulement l'action principale) et le bouton retour de la barre de navigation système.
struct DemoVerre: View {
    @State private var page = 0
    @State private var dossier = "tout"

    private static let fond: UIImage? = UIImage(named: "fond-messages")

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                Picker("Page", selection: $page) {
                    Text("Discussions").tag(0)
                    Text("Appels").tag(1)
                }
                .pickerStyle(.segmented)
                .controlSize(.large)
                .accessibilityIdentifier("demo-pages")

                Picker("Dossier", selection: $dossier) {
                    Text("Tout").tag("tout")
                    Text("Achats").tag("achats")
                    Text("Ventes").tag("ventes")
                    Text("Services").tag("services")
                }
                .pickerStyle(.segmented)
                .controlSize(.large)
                .accessibilityIdentifier("demo-dossiers")

                HStack(spacing: 12) {
                    Button {} label: {
                        Label("Contacts", systemImage: "person.2")
                    }
                    .boutonVerre()
                    .accessibilityIdentifier("demo-contacts")

                    Button {} label: {
                        Image(systemName: "plus")
                            .font(.body.weight(.semibold))
                    }
                    .boutonVerre(forme: .cercle)
                    .accessibilityLabel("Ajouter une catégorie")
                    .accessibilityIdentifier("demo-plus")
                }

                Button {} label: {
                    Label("Nouvelle conversation", systemImage: "square.and.pencil")
                }
                .boutonVerre()
                .accessibilityIdentifier("demo-nouvelle")

                Button {} label: {
                    Text("Me connecter")
                        .font(.body.weight(.semibold))
                        .padding(.horizontal, 8)
                }
                .boutonVerre(principal: true)
                .accessibilityIdentifier("demo-principal")
            }
            .padding(.horizontal, 20)
            .padding(.top, 16)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background {
            Group {
                if let image = Self.fond {
                    GeometryReader { g in
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFill()
                            .frame(width: g.size.width, height: g.size.height, alignment: .top)
                            .clipped()
                    }
                } else {
                    LinearGradient(colors: [Color(red: 0.30, green: 0.42, blue: 0.82), Color(red: 0.98, green: 0.84, blue: 0.84)],
                                   startPoint: .top, endPoint: .bottom)
                }
            }
            .ignoresSafeArea()
        }
        .navigationTitle("Composants en verre")
        .navigationBarTitleDisplayMode(.inline)
        // La barre de navigation système (bouton retour en verre sur iOS 26), masquée seulement à la racine des onglets.
        .toolbar(.visible, for: .navigationBar)
    }
}
