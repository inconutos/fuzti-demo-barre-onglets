import SwiftUI
import UIKit

/// Onglet Messages de la démo : le fond de la vraie page et, dans la barre du haut (à droite), l'entrée de l'écran
/// « Composants en verre ». Elle ne flotte plus sur la liste et ne cache aucune ligne (run 11).
struct MessagesDemo: View {
    /// Page « Composants en verre » poussée ; déjà poussée au lancement pour la capture rapide -FZEtat verre.
    @State private var verreOuvert = EtatDemo.courant == .verre

    var body: some View {
        EcranFond(titre: "Messages", image: "fond-messages")
            .modifier(EntreeDemoVerre(ouvert: $verreOuvert))
            .navigationDestination(isPresented: $verreOuvert) { DemoVerre() }
            // Barre du haut transparente sur la racine : seul le bouton (verre système) est visible.
            .toolbarBackground(.hidden, for: .navigationBar)
            .navigationBarTitleDisplayMode(.inline)
    }
}

/// L'entrée « Composants en verre » dans la barre du haut (run 13) : le dessin reste un rond de verre de 36 pt, mais la
/// cible tactile et le cadre d'accessibilité font 44 × 44 pt (règle des 44 pt ; au run 12, le cadre mesuré était de
/// 36 × 36). Sur iOS 26, le fond partagé de la barre est masqué (`sharedBackgroundVisibility(.hidden)`) : sinon le
/// système dessinerait sa propre plaque de verre autour du cadre de 44 pt et le rond grossirait.
private struct EntreeDemoVerre: ViewModifier {
    @Binding var ouvert: Bool

    func body(content: Content) -> some View {
        if #available(iOS 26.0, *) {
            content.toolbar {
                ToolbarItem(placement: .topBarTrailing) { LienDemoVerre(ouvert: $ouvert) }
                    .sharedBackgroundVisibility(.hidden)
            }
        } else {
            content.toolbar {
                ToolbarItem(placement: .topBarTrailing) { LienDemoVerre(ouvert: $ouvert) }
            }
        }
    }
}

/// Un bouton (run 14) plutôt qu'un NavigationLink : la page est poussée par `navigationDestination(isPresented:)` sur
/// MessagesDemo, ce qui permet de l'ouvrir dès le lancement (capture rapide). Même dessin, même cible, même identifiant.
private struct LienDemoVerre: View {
    @Binding var ouvert: Bool

    var body: some View {
        Button {
            ouvert = true
        } label: {
            Image(systemName: "sparkles")
                .font(.system(size: 17, weight: .medium))
                .foregroundStyle(.primary)
                // Le dessin : 36 pt, centré.
                .frame(width: 36, height: 36)
                .verre(Circle())
                // La cible : 44 × 44 pt, toute la surface touchable.
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Composants en verre")
        .accessibilityIdentifier("ouvrir-demo-verre")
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
