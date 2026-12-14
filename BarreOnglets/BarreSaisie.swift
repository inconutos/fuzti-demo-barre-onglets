// Copie conforme de code/app-native/ios-swiftui/Fuzti/Features/BarreSaisie.swift (même barre que l'app).
import SwiftUI
import UIKit

// La barre de saisie de Fuzti, commune à l'Accueil et au grand chat (demande du fondateur, 14/12, sur le modèle des
// apps iOS de ChatGPT et Cursor) :
// - clavier fermé : une seule ligne, comme avant : +, l'invite, le micro ;
// - clavier ouvert : la même capsule de verre s'agrandit en deux rangées : en haut le champ (« Écris à Fuzti… », ou
//   « Continue avec Fuzti… » dans le chat après une réponse) ; en bas +, la puce « Auto Équilibré » (modèle, puis la
//   réflexion en gris), le micro, et le rond d'envoi (accent cyan) seulement quand du texte est saisi ;
// - pendant une réponse de Fuzti, champ vide : le rond devient Stop (carré). Un envoi pendant une réponse ne la coupe
//   jamais : le message rejoint la file d'attente, affichée en petites lignes au-dessus de la barre ;
// - la puce ouvre la feuille système « Configurer » (Modèle, Réflexion, Vitesse, Réinitialiser, Terminé).
// Uniquement des composants d'Apple : TextField, Button, Menu et Picker système, feuille à hauteur réduite avec sa
// poignée, verre Liquid Glass natif (`glassEffect`) sur iOS 26 et matériau système avant.

/// Les réglages de la conversation avec Fuzti, gardés sur l'appareil et partagés par l'Accueil et le grand chat.
enum ReglagesFuzti {
    static let cleModele = "fz.chat.modele"
    /// Lue à chaque envoi du grand chat (API+Chat.swift › corpsChat : « effort »), comme « + › Réflexion ».
    static let cleEffort = "fz.effort"
    static let cleVitesse = "fz.chat.vitesse"

    static let modeleDefaut = "fuzti-auto"
    static let effortDefaut = "equilibre"
    static let vitesseDefaut = "standard"

    struct Option: Identifiable, Hashable {
        let id: String
        let nom: String
        var aide: String? = nil
    }

    /// Le menu « Auto » de prod (reglages.ts › IA_MODEL_LABEL du site, menu des modèles de l'Accueil).
    static let modeles: [Option] = [
        Option(id: "fuzti-auto", nom: "Fuzti Auto", aide: "par défaut"),
        Option(id: "chatgpt", nom: "GPT"),
        Option(id: "claude", nom: "Claude"),
        Option(id: "grok", nom: "Grok"),
        Option(id: "gemini", nom: "Gemini"),
        Option(id: "deepseek", nom: "DeepSeek"),
    ]
    /// La réflexion de prod (« + › Réflexion » du chat, chat-prefs.ts › EFFORTS du site).
    static let efforts: [Option] = [
        Option(id: "rapide", nom: "Rapide"),
        Option(id: "equilibre", nom: "Équilibré"),
        Option(id: "approfondi", nom: "Approfondi"),
    ]
    static let vitesses: [Option] = [
        Option(id: "standard", nom: "Standard", aide: "Usage normal"),
        Option(id: "rapide", nom: "Rapide", aide: "Usage accru"),
    ]

    static func nom(_ id: String, _ options: [Option]) -> String {
        options.first { $0.id == id }?.nom ?? options.first?.nom ?? ""
    }

    /// Le modèle sur la puce : « Auto » pour Fuzti Auto, sinon son nom.
    static func modeleCourt(_ id: String) -> String { id == modeleDefaut ? "Auto" : nom(id, modeles) }

    /// Anciennes valeurs de la réflexion (menu Auto de l'Accueil : normal, poussee) ramenées à celles du chat.
    static func effortNormalise(_ id: String) -> String {
        switch id {
        case "rapide": "rapide"
        case "approfondi", "poussee": "approfondi"
        default: "equilibre"
        }
    }
}

/// Un message écrit pendant une réponse de Fuzti : il attend sa fin pour partir.
struct MessageEnFile: Identifiable, Equatable {
    let id = UUID()
    let texte: String
}

/// Identifiants d'accessibilité de la barre (les tests UI de l'Accueil et du chat gardent les leurs).
struct IdentifiantsBarre {
    var champ = "champ-prompt"
    var envoyer = "bouton-envoyer"
    var plus = "bouton-plus"
    var libelleChamp = "Parle à Fuzti"

    static let chat = IdentifiantsBarre(champ: "chat-champ", envoyer: "chat-envoyer", plus: "chat-ajouter", libelleChamp: "Ton message à Fuzti")
}

struct BarreSaisieFuzti: View {
    @Binding var saisie: String
    var focus: FocusState<Bool>.Binding
    /// Invite clavier fermé (une ligne) et clavier ouvert (deux rangées).
    var inviteRepos = "Parle à Fuzti…"
    var inviteSaisie = "Écris à Fuzti…"
    var dictee = false
    var entendu = ""
    /// Une réponse de Fuzti est en cours d'écriture.
    var reponseEnCours = false
    var plusOuvert = false
    var ids = IdentifiantsBarre()
    let plus: () -> Void
    let micro: () -> Void
    let envoyer: () -> Void
    var stop: () -> Void = {}

    @AppStorage(ReglagesFuzti.cleModele) private var modele = ReglagesFuzti.modeleDefaut
    @AppStorage(ReglagesFuzti.cleEffort) private var effort = ReglagesFuzti.effortDefaut
    @State private var configurer = false
    @State private var pouls = false
    @Namespace private var espace

    /// Hauteur au repos : une ligne de 36 pt et 6 pt de marge en haut et en bas (le sol de la scène de l'Accueil).
    static let hauteurRepos: CGFloat = 48
    /// Écart entre la barre et ce qui est dessous (barre d'onglets ou clavier).
    static let ecartBas: CGFloat = 8

    private var tape: Bool { !saisie.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    /// Clavier ouvert (champ actif), ou feuille « Configurer » ouverte par-dessus : deux rangées.
    private var deploye: Bool { (focus.wrappedValue || configurer) && !dictee }

    var body: some View {
        VStack(alignment: .leading, spacing: deploye ? 8 : 0) {
            // Le champ garde sa place dans l'arbre des vues d'un état à l'autre : le clavier ne se referme pas.
            HStack(alignment: .center, spacing: 6) {
                if !deploye { boutonPlus }
                champ
                if !deploye {
                    boutonMicro
                    rond
                }
            }
            .frame(minHeight: 36)
            if deploye {
                HStack(alignment: .center, spacing: 6) {
                    boutonPlus
                    puce
                    Spacer(minLength: 0)
                    boutonMicro
                    rond
                }
                .transition(.opacity.combined(with: .move(edge: .bottom)))
            }
        }
        .padding(.vertical, 6)
        .padding(.horizontal, 8)
        .animation(.smooth(duration: 0.25), value: deploye)
        .animation(.smooth(duration: 0.2), value: tape)
        .animation(.smooth(duration: 0.2), value: reponseEnCours)
        // Le verre Liquid Glass natif de la barre d'onglets ; une capsule au repos, un rectangle très arrondi ouvert.
        .modifier(VerreBarreOnglets(rayon: Self.hauteurRepos / 2))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("capsule-prompt")
        // Run 13 : la barre ne s'efface plus. Elle reste à la position du clavier tant que la feuille monte, et la
        // feuille la recouvre ; elle ne redescend qu'une fois cachée sous la feuille (voir ouvrirConfigurer).
    }

    // MARK: Le champ

    @ViewBuilder private var champ: some View {
        if dictee {
            HStack(spacing: 7) {
                Circle().fill(Color.red).frame(width: 8, height: 8).opacity(pouls ? 1 : 0.4)
                Text(entendu.isEmpty ? "Dictée en cours…" : entendu)
                    .font(.body)
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                    .truncationMode(.head)
            }
            .padding(.horizontal, 4)
            .frame(maxWidth: .infinity, minHeight: 30, alignment: .leading)
            .onAppear { withAnimation(.easeInOut(duration: 0.55).repeatForever(autoreverses: true)) { pouls = true } }
            .accessibilityElement(children: .combine)
        } else {
            // Invite au contraste système standard (secondaryLabel), sans l'atténuation de la vibrance du verre.
            TextField("", text: $saisie, prompt: Text(deploye ? inviteSaisie : inviteRepos).foregroundStyle(Color(uiColor: .secondaryLabel)),
                      axis: .vertical)
                .font(.body)
                .lineLimit(1...5)
                .foregroundStyle(.primary)
                .submitLabel(.send)
                .focused(focus)
                .onSubmit(envoyer)
                .padding(.vertical, 4)
                .padding(.horizontal, 4)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityLabel(ids.libelleChamp)
                .accessibilityIdentifier(ids.champ)
        }
    }

    // MARK: Les boutons

    private var boutonPlus: some View {
        Button(action: plus) {
            Image(systemName: plusOuvert ? "xmark" : "plus")
                .font(.system(size: 17, weight: .medium))
                .foregroundStyle(.primary)
                .frame(width: 36, height: 36)
                .background(.quaternary, in: Circle())
                .contentShape(Circle().inset(by: -4))
        }
        .buttonStyle(.plain)
        .matchedGeometryEffect(id: "plus", in: espace)
        .accessibilityLabel(plusOuvert ? "Fermer le menu" : "Ajouter")
        .accessibilityIdentifier(ids.plus)
    }

    /// La puce : le modèle, puis la réflexion en gris (« Auto Équilibré ») ; elle ouvre la feuille « Configurer ».
    private var puce: some View {
        let reflexion = ReglagesFuzti.nom(ReglagesFuzti.effortNormalise(effort), ReglagesFuzti.efforts)
        return Button(action: ouvrirConfigurer) {
            HStack(spacing: 5) {
                Text(ReglagesFuzti.modeleCourt(modele)).foregroundStyle(.primary)
                Text(reflexion).foregroundStyle(.secondary)
            }
            .font(.subheadline.weight(.medium))
            .lineLimit(1)
            .padding(.horizontal, 12)
            .frame(height: 32)
            .background(.quaternary, in: Capsule())
            .contentShape(Capsule().inset(by: -6))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Configurer : " + ReglagesFuzti.nom(modele, ReglagesFuzti.modeles) + ", " + reflexion)
        .accessibilityIdentifier("puce-modele")
    }

    /// Une seule transition (run 13 quater). Au run 13, la feuille était présentée clavier ouvert et le clavier n'était
    /// rendu que dans la complétion de `present`. Or UIKit, en présentant une feuille modale, retire lui-même le clavier
    /// au champ de la vue qui présente, alors que le `@FocusState` de SwiftUI restait à `true` : SwiftUI cherchait à
    /// redonner le focus au champ pendant que UIKit le lui retirait, la présentation restait suspendue (~45 s dans la
    /// vidéo du run 49277283650, Terrasse et barre d'onglets visibles), et la complétion qui devait fermer le clavier
    /// n'arrivait qu'à la fin de cette attente. Désormais, tout se fait dans le même tour de boucle, au tap : la feuille
    /// est présentée immédiatement, puis le focus SwiftUI est retiré et le clavier rendu aussitôt, d'accord avec UIKit ;
    /// le clavier descend pendant que la feuille monte. Rien n'attend une notification ni la fin d'une animation ; un
    /// seul secours à délai fixe court (0,25 s) rend le clavier si SwiftUI l'avait repris.
    private func ouvrirConfigurer() {
        configurer = true
        PresentateurFeuille.presenter { fermer in
            FeuilleConfigurer(fermer: fermer)
        } fermee: {
            withAnimation(.smooth(duration: 0.25)) { configurer = false }
            focus.wrappedValue = true
        }
        rendreClavier()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
            if configurer { rendreClavier() }
        }
    }

    /// Retire le focus du champ (SwiftUI) et rend le clavier (UIKit), sans attendre quoi que ce soit.
    private func rendreClavier() {
        focus.wrappedValue = false
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }

    private var boutonMicro: some View {
        Button(action: micro) {
            Image(systemName: dictee ? "mic.fill" : "mic")
                .font(.system(size: 17, weight: .medium))
                .foregroundStyle(dictee ? Color.white : Color.primary)
                .frame(width: 36, height: 36)
                .background(dictee ? AnyShapeStyle(Color.red) : AnyShapeStyle(Color.clear), in: Circle())
                .contentShape(Circle().inset(by: -4))
        }
        .buttonStyle(.plain)
        .matchedGeometryEffect(id: "micro", in: espace)
        .accessibilityLabel(dictee ? "Arrêter la dictée et envoyer" : "Micro : appui court pour dicter")
        .accessibilityIdentifier("micro")
    }

    /// Le rond d'envoi (seulement avec du texte), ou Stop pendant une réponse quand le champ est vide.
    @ViewBuilder private var rond: some View {
        if tape && !dictee {
            Button(action: envoyer) {
                Image(systemName: "arrow.up")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(Color.encreSurAccent)
                    .frame(width: 34, height: 34)
                    .background(Color.accentFuzti, in: Circle())
                    .contentShape(Circle().inset(by: -5))
            }
            .buttonStyle(.plain)
            .matchedGeometryEffect(id: "rond", in: espace)
            .transition(.scale(scale: 0.6).combined(with: .opacity))
            .accessibilityLabel(reponseEnCours ? "Mettre en file d’attente" : "Envoyer")
            .accessibilityIdentifier(ids.envoyer)
        } else if reponseEnCours && !dictee {
            Button(action: stop) {
                Image(systemName: "stop.fill")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(Color.encreSurAccent)
                    .frame(width: 34, height: 34)
                    .background(Color.accentFuzti, in: Circle())
                    .contentShape(Circle().inset(by: -5))
            }
            .buttonStyle(.plain)
            .matchedGeometryEffect(id: "rond", in: espace)
            .transition(.scale(scale: 0.6).combined(with: .opacity))
            .accessibilityLabel("Arrêter la réponse")
            .accessibilityIdentifier("bouton-stop")
        }
    }
}

// MARK: - La file d'attente (au-dessus de la barre)

/// Les messages en attente : une petite ligne de verre chacun, le texte tronqué et une croix pour l'annuler. Toucher
/// une ligne quand aucune réponse n'est en cours l'envoie tout de suite (après un Stop, la file attend).
struct FileAttenteFuzti: View {
    let file: [MessageEnFile]
    var reponseEnCours = false
    let annuler: (UUID) -> Void
    var envoyerMaintenant: (UUID) -> Void = { _ in }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            ForEach(file) { m in
                ligne(m)
                    .transition(.opacity.combined(with: .move(edge: .bottom)))
            }
        }
        .animation(.smooth(duration: 0.25), value: file)
        // Conteneur explicite : ses lignes et leurs boutons restent des éléments d'accessibilité distincts, jamais
        // fusionnés ni masqués, que la réponse soit en cours ou arrêtée (Stop).
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("file-attente")
    }

    /// Une ligne : le bouton du texte (file-message) et la croix (file-annuler), deux boutons frères. Le verre est dessiné
    /// en FOND de la ligne, pas autour d'elle (run 13) : au run 12, la ligne était enveloppée dans un `glassEffect`
    /// interactif et, après Stop (le contenu de la ligne change), XCUITest ne trouvait plus ses boutons alors qu'ils
    /// étaient affichés. Les boutons restent ainsi des vues SwiftUI ordinaires, hors de l'hôte du verre.
    private func ligne(_ m: MessageEnFile) -> some View {
        HStack(spacing: 8) {
            Button { if !reponseEnCours { envoyerMaintenant(m.id) } } label: {
                HStack(spacing: 8) {
                    Image(systemName: reponseEnCours ? "clock" : "arrow.up.circle")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .accessibilityHidden(true)
                    Text(m.texte)
                        .font(.footnote)
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                        .truncationMode(.tail)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .frame(minHeight: 34)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("En attente : " + m.texte)
            .accessibilityHint(reponseEnCours ? "Partira à la fin de la réponse" : "Toucher pour l’envoyer maintenant")
            .accessibilityIdentifier("file-message")
            Button { annuler(m.id) } label: {
                Image(systemName: "xmark")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .frame(width: 34, height: 34)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Retirer de la file d’attente")
            .accessibilityIdentifier("file-annuler")
        }
        .padding(.leading, 12)
        .padding(.trailing, 2)
        .frame(minHeight: 34)
        .background { FondVerreFile() }
        .accessibilityElement(children: .contain)
    }
}

/// Le fond de verre d'une ligne de la file : le même Liquid Glass natif que la barre, posé sous la ligne (non interactif,
/// il ne capte ni les touchers ni l'accessibilité) ; matériau des barres avant iOS 26.
private struct FondVerreFile: View {
    var body: some View {
        let forme = RoundedRectangle(cornerRadius: 17, style: .continuous)
        if #available(iOS 26.0, *) {
            Color.clear
                .glassEffect(.regular, in: forme)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        } else {
            forme.fill(.bar)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
    }
}

// MARK: - La feuille « Configurer »

/// Feuille système à hauteur réduite, avec sa poignée, sur le fond système opaque des feuilles à liste : une liste
/// groupée dont chaque ligne ouvre un menu système (pop-up en verre, coche sur le choix), « Réinitialiser » et
/// « Terminé ».
struct FeuilleConfigurer: View {
    @AppStorage(ReglagesFuzti.cleModele) private var modele = ReglagesFuzti.modeleDefaut
    @AppStorage(ReglagesFuzti.cleEffort) private var effort = ReglagesFuzti.effortDefaut
    @AppStorage(ReglagesFuzti.cleVitesse) private var vitesse = ReglagesFuzti.vitesseDefaut
    /// Ferme la feuille (présentée par UIKit, PresentateurFeuille).
    var fermer: () -> Void = {}

    var body: some View {
        VStack(spacing: 0) {
            Text("Configurer")
                .font(.headline)
                .padding(.top, 22)
                .padding(.bottom, 6)
                .accessibilityAddTraits(.isHeader)
            List {
                Section {
                    ligne("Modèle", "sparkles", ReglagesFuzti.modeles, $modele, id: "reglage-modele")
                    ligne("Réflexion", "brain", ReglagesFuzti.efforts, effortNormalise, id: "reglage-reflexion")
                    ligne("Vitesse", "hare", ReglagesFuzti.vitesses, $vitesse, id: "reglage-vitesse")
                }
                Section {
                    Button("Réinitialiser") {
                        modele = ReglagesFuzti.modeleDefaut
                        effort = ReglagesFuzti.effortDefaut
                        vitesse = ReglagesFuzti.vitesseDefaut
                    }
                    .foregroundStyle(Color.accentFuzti)
                    .accessibilityIdentifier("reglages-reinitialiser")
                }
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .scrollBounceBehavior(.basedOnSize)
            Button { fermer() } label: {
                Text("Terminé").font(.headline).frame(maxWidth: .infinity)
            }
            .modifier(BoutonTermine())
            .padding(.horizontal, 20)
            .padding(.bottom, 12)
            .accessibilityIdentifier("reglages-termine")
        }
        // Le fond système des feuilles à liste (comme Réglages) : opaque et lisible, rien ne transparaît derrière.
        .background(Color(uiColor: .systemGroupedBackground).ignoresSafeArea())
        // Le clavier ne pousse jamais la feuille : elle garde sa hauteur, ses lignes restent visibles.
        .ignoresSafeArea(.keyboard, edges: .bottom)
        // `.contain` : l'identifiant de la feuille ne remplace pas ceux de ses boutons (reglages-termine…).
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("feuille-configurer")
    }

    /// Les anciennes valeurs (normal, poussee) s'affichent et s'enregistrent sous celles du chat.
    private var effortNormalise: Binding<String> {
        Binding(get: { ReglagesFuzti.effortNormalise(effort) }, set: { effort = $0 })
    }

    private func ligne(_ titre: String, _ symbole: String, _ options: [ReglagesFuzti.Option], _ choix: Binding<String>, id: String) -> some View {
        Menu {
            Picker(titre, selection: choix) {
                ForEach(options) { o in
                    if let aide = o.aide {
                        // Dans un menu système, deux textes : le titre, puis l'aide en sous-titre.
                        VStack(alignment: .leading) {
                            Text(o.nom)
                            Text(aide)
                        }
                        .tag(o.id)
                    } else {
                        Text(o.nom).tag(o.id)
                    }
                }
            }
            .pickerStyle(.inline)
        } label: {
            HStack(spacing: 10) {
                Label(titre, systemImage: symbole).foregroundStyle(.primary)
                Spacer(minLength: 8)
                Text(ReglagesFuzti.nom(choix.wrappedValue, options)).foregroundStyle(.secondary)
                Image(systemName: "chevron.up.chevron.down")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
            .contentShape(Rectangle())
        }
        .accessibilityIdentifier(id)
    }
}

/// « Terminé » : la grande capsule du bas, en verre neutre clair (teinte blanche, texte noir), pas l'accent cyan.
private struct BoutonTermine: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 26.0, *) {
            content
                .buttonStyle(.glassProminent)
                .tint(Color.white.opacity(0.88))
                .foregroundStyle(Color.black)
                .buttonBorderShape(.capsule)
                .controlSize(.large)
        } else {
            content
                .buttonStyle(.borderedProminent)
                .tint(Color.white.opacity(0.9))
                .foregroundStyle(Color.black)
                .buttonBorderShape(.capsule)
                .controlSize(.large)
        }
    }
}

// MARK: - Présentation UIKit de la feuille

/// Présente une feuille système UIKit (pageSheet, hauteur moyenne, poignée) au-dessus de l'écran courant, tout de suite
/// (appel synchrone de `present`, sans attente). `presentee` est appelée une fois la feuille en place.
@MainActor
enum PresentateurFeuille {
    static func presenter<V: View>(_ contenu: (@escaping () -> Void) -> V, presentee: @escaping () -> Void = {},
                                   fermee: @escaping () -> Void) {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        guard let fenetre = scenes.flatMap(\.windows).first(where: \.isKeyWindow) ?? scenes.first?.windows.first,
              var haut = fenetre.rootViewController else { presentee(); fermee(); return }
        while let suivant = haut.presentedViewController { haut = suivant }
        let boite = BoiteFermeture()
        let hote = HoteFeuille(rootView: contenu({ boite.fermer() }))
        boite.fermer = { [weak hote] in hote?.dismiss(animated: true) }
        hote.fermee = fermee
        hote.modalPresentationStyle = .pageSheet
        hote.view.backgroundColor = .systemGroupedBackground
        if let feuille = hote.sheetPresentationController {
            feuille.detents = [.medium()]
            feuille.prefersGrabberVisible = true
            feuille.preferredCornerRadius = nil
        }
        // Présentée immédiatement, dans le tour de boucle du tap ; l'appelant rend le clavier juste après.
        haut.present(hote, animated: true, completion: presentee)
    }
}

@MainActor
private final class BoiteFermeture {
    var fermer: () -> Void = {}
}

/// L'hôte de la feuille : prévient à sa fermeture (Terminé, glissé vers le bas ou toucher hors de la feuille).
private final class HoteFeuille<V: View>: UIHostingController<V> {
    var fermee: (() -> Void)?

    override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        if isBeingDismissed || presentingViewController == nil {
            fermee?()
            fermee = nil
        }
    }
}
