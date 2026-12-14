import SwiftUI
import Observation

/// La barre « Parle à Fuzti » de la démo : la barre de saisie de l'app (BarreSaisie.swift, copie conforme) avec, autour,
/// le menu +, l'invite vivante (elle change toutes les 3 s), une dictée simulée et une conversation simulée pour filmer :
/// - clavier fermé, une ligne (+, invite, micro) ; clavier ouvert, deux rangées (champ ; +, « Auto Équilibré », micro,
///   rond d'envoi cyan dès qu'il y a du texte) ;
/// - la puce ouvre la feuille système « Configurer » (Modèle, Réflexion, Vitesse) ;
/// - l'envoi lance une réponse simulée de Fuzti qui s'écrit mot à mot : champ vide, le rond devient Stop ; un
///   message envoyé pendant la réponse rejoint la file d'attente et part à sa fin. Pile du bas (run 14, comme le site et
///   Android) : la file d'attente EN HAUT, puis la réponse en cours, puis la barre. La file et la réponse sont deux
///   éléments distincts (file-attente / file-message / file-annuler, et carte-reponse).
struct BarrePrompt: View {
    @Binding var saisie: String
    var focus: FocusState<Bool>.Binding

    @State private var plusOuvert = false
    @State private var dictee = false
    @State private var indice = 0
    @State private var conversation = ConversationSimulee()

    /// L'état de capture rapide (-FZEtat), nil sans argument.
    private let etat = EtatDemo.courant

    private static let indices = ["Parle à Fuzti…", "Parle à Fuzti… un trajet ?", "Parle à Fuzti… une annonce ?",
                                  "Parle à Fuzti… un rappel ?"]

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if !conversation.file.isEmpty {
                FileAttenteFuzti(file: conversation.file, reponseEnCours: conversation.enCours,
                                 annuler: { id in conversation.retirer(id) },
                                 envoyerMaintenant: { id in conversation.envoyerMaintenant(id) })
                    .padding(.horizontal, 4)
            }
            if let reponse = conversation.reponse {
                carteReponse(question: conversation.question ?? "", reponse: reponse)
                    .transition(.opacity.combined(with: .move(edge: .bottom)))
            }
            if plusOuvert { menuPlus }
            BarreSaisieFuzti(saisie: $saisie, focus: focus,
                             inviteRepos: Self.indices[indice],
                             inviteSaisie: conversation.dejaRepondu ? "Continue avec Fuzti…" : "Écris à Fuzti…",
                             dictee: dictee,
                             reponseEnCours: conversation.enCours,
                             plusOuvert: plusOuvert,
                             plus: { plusOuvert.toggle() },
                             micro: { dictee.toggle() },
                             envoyer: envoyer,
                             stop: { conversation.stopper() },
                             ouvrirAuDemarrage: etat == .configurer || etat == .reflexion,
                             menuAuDemarrage: etat == .reflexion ? "reglage-reflexion" : nil)
        }
        .animation(.smooth(duration: 0.25), value: conversation.reponse == nil)
        .animation(.easeOut(duration: 0.2), value: plusOuvert)
        .onAppear {
            // Captures rapides (-FZEtat reponse / file) : réponse figée en cours, sans écriture (rendu stable).
            guard etat == .reponse || etat == .file, conversation.reponse == nil else { return }
            conversation.figer(question: "Trouve-moi un trajet pour Lyon",
                               reponse: String(ConversationSimulee.texte.prefix(80)),
                               file: etat == .file ? [MessageEnFile(texte: "Et pour le retour ?"),
                                                      MessageEnFile(texte: "Un hôtel près de la gare")] : [])
        }
        .task {
            // Captures rapides : invite fixe pour un rendu stable.
            guard etat == nil else { return }
            // Indice vivant : le texte d'invite change toutes les 3 s tant que le champ est vide et fermé.
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(3))
                if saisie.isEmpty && !focus.wrappedValue {
                    withAnimation(.easeInOut(duration: 0.3)) { indice = (indice + 1) % Self.indices.count }
                }
            }
        }
    }

    private func envoyer() {
        let t = saisie.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty else { return }
        saisie = ""
        plusOuvert = false
        conversation.envoyer(t)
    }

    /// La réponse simulée, au-dessus de la barre : la question en petit, puis le texte qui s'écrit.
    private func carteReponse(question: String, reponse: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Text(question).font(.footnote).foregroundStyle(.secondary).lineLimit(1)
                Spacer(minLength: 0)
                Button { conversation.fermer() } label: {
                    Image(systemName: "xmark").font(.footnote.weight(.semibold)).foregroundStyle(.secondary)
                        .frame(width: 32, height: 32).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Fermer la réponse")
            }
            Text(reponse.isEmpty ? "Fuzti réfléchit…" : reponse)
                .font(.callout)
                .foregroundStyle(.primary)
                .lineLimit(6)
                // Les derniers mots écrits restent visibles.
                .truncationMode(.head)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityIdentifier("reponse-simulee")
        }
        .padding(.leading, 16).padding(.trailing, 6).padding(.top, 4).padding(.bottom, 14)
        .verre(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("carte-reponse")
    }

    private var menuPlus: some View {
        VStack(alignment: .leading, spacing: 0) {
            ligne("photo.on.rectangle", "Photos")
            ligne("camera", "Caméra")
            ligne("doc", "Fichier")
            ligne("tag", "Vendre quelque chose")
        }
        .padding(.vertical, 6)
        .frame(width: 240, alignment: .leading)
        .verre(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .transition(.opacity.combined(with: .move(edge: .bottom)))
        .accessibilityIdentifier("menu-plus")
    }

    private func ligne(_ symbole: String, _ titre: String) -> some View {
        Button { plusOuvert = false } label: {
            HStack(spacing: 12) {
                Image(systemName: symbole).frame(width: 22)
                Text(titre).font(.system(size: 15))
                Spacer(minLength: 0)
            }
            .foregroundStyle(.primary)
            .padding(.horizontal, 16)
            .frame(height: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

/// Une conversation simulée (aucun réseau). Mêmes règles que l'app (ChatViewModel) : un envoi pendant une réponse va
/// dans la file, la file part à la fin de chaque réponse, Stop arrête la réponse et laisse la file en attente.
///
/// Run 14 : la réponse s'écrit mot à mot (un mot toutes les 0,45 s, ~34 s en tout). Au run 49280676496, elle s'écrivait
/// lettre à lettre toutes les 50 ms et se terminait en ~10 s ; l'app n'étant jamais au repos, XCUITest attendait avant
/// de taper et d'envoyer le second message, qui partait donc APRÈS la fin de la réponse : il démarrait une nouvelle
/// réponse (« Et pour demain ? ») au lieu d'aller dans la file. Le rythme plus lent laisse l'app au repos entre deux
/// mots, et la réponse dure assez pour filmer Stop et la file d'attente.
@MainActor
@Observable
final class ConversationSimulee {
    var question: String?
    var reponse: String?
    var enCours = false
    var dejaRepondu = false
    var file: [MessageEnFile] = []
    private var tache: Task<Void, Never>?

    static let texte = "Avec plaisir ! Je regarde ça pour toi : je compare les meilleures options du jour, je vérifie les prix, les horaires et les délais de chaque trajet, puis je regarde les places encore libres et les correspondances possibles. Ensuite, je te propose un récapitulatif clair avec les trois meilleures solutions, la moins chère, la plus rapide et la plus confortable. Tu pourras choisir en un geste, et je m'occupe du reste."
    /// Écriture mot à mot : pause avant le premier mot (« Fuzti réfléchit… »), puis un mot toutes les 0,45 s.
    private static let attenteDebut: Duration = .milliseconds(1200)
    private static let pasMot: Duration = .milliseconds(450)

    func envoyer(_ t: String) {
        if enCours {
            file.append(MessageEnFile(texte: t))
            return
        }
        demarrer(t)
    }

    func stopper() {
        tache?.cancel()
        tache = nil
        enCours = false
        dejaRepondu = true
    }

    func fermer() {
        stopper()
        question = nil
        reponse = nil
    }

    /// Captures rapides : une réponse « en cours » posée telle quelle, sans tâche d'écriture (elle ne bouge pas).
    func figer(question: String, reponse: String, file: [MessageEnFile]) {
        tache?.cancel()
        tache = nil
        self.question = question
        self.reponse = reponse
        self.file = file
        enCours = true
        dejaRepondu = false
    }

    func retirer(_ id: UUID) { file.removeAll { $0.id == id } }

    func envoyerMaintenant(_ id: UUID) {
        guard !enCours, let i = file.firstIndex(where: { $0.id == id }) else { return }
        demarrer(file.remove(at: i).texte)
    }

    private func demarrer(_ t: String) {
        question = t
        reponse = ""
        enCours = true
        tache?.cancel()
        tache = Task { [weak self] in
            try? await Task.sleep(for: Self.attenteDebut)
            let mots = Self.texte.split(separator: " ", omittingEmptySubsequences: true)
            for (i, mot) in mots.enumerated() {
                if Task.isCancelled { return }
                self?.reponse?.append((i == 0 ? "" : " ") + String(mot))
                try? await Task.sleep(for: Self.pasMot)
            }
            if Task.isCancelled { return }
            self?.finir()
        }
    }

    private func finir() {
        tache = nil
        enCours = false
        dejaRepondu = true
        if !file.isEmpty { demarrer(file.removeFirst().texte) }
    }
}
