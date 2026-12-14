import SwiftUI
import UIKit

/// Onglet Messages de la démo : le fond de la vraie page et, dans la barre du haut (à droite), l'entrée de l'écran
/// « Composants en verre ». Elle ne flotte plus sur la liste et ne cache aucune ligne (run 11).
struct MessagesDemo: View {
    var body: some View {
        EcranFond(titre: "Messages", image: "fond-messages")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    NavigationLink {
                        DemoVerre()
                    } label: {
                        Label("Composants en verre", systemImage: "sparkles")
                    }
                    .accessibilityIdentifier("ouvrir-demo-verre")
                }
            }
            // Barre du haut transparente sur la racine : seul le bouton (verre système) est visible.
            .toolbarBackground(.hidden, for: .navigationBar)
            .navigationBarTitleDisplayMode(.inline)
    }
}

/// Le rendu à filmer : des sélecteurs segmentés système et des boutons en verre système, sur une page poussée
/// (NavigationStack) au fond système opaque. Aucune imitation : `Picker` `.segmented`, `.buttonStyle(.glass)`, `.glassProminent`
/// (accent cyan, seulement l'action principale) et le bouton retour de la barre de navigation système.
struct DemoVerre: View {
    @State private var page = 0
    @State private var dossier = "tout"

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
        // Vraie page poussée sur fond système opaque : rien de l'onglet Messages ne transparaît derrière.
        .background(Color(uiColor: .systemGroupedBackground).ignoresSafeArea())
        .navigationTitle("Composants en verre")
        .navigationBarTitleDisplayMode(.inline)
        // La barre de navigation système (bouton retour en verre sur iOS 26), masquée seulement à la racine des onglets.
        .toolbar(.visible, for: .navigationBar)
        .toolbarBackground(.automatic, for: .navigationBar)
    }
}
