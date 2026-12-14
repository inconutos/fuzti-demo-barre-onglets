import SwiftUI
import Observation

/// La barre « Parle à Fuzti » de la démo : la barre de saisie de l'app (BarreSaisie.swift, copie conforme) avec, autour,
/// le menu +, l'invite vivante (elle change toutes les 3 s), une dictée simulée et une conversation simulée pour filmer :
/// - clavier fermé, une ligne (+, invite, micro) ; clavier ouvert, deux rangées (champ ; +, « Auto Équilibré », micro,
///   rond d'envoi cyan dès qu'il y a du texte) ;
/// - la puce ouvre la feuille système « Configurer » (Modèle, Réflexion, Vitesse) ;
/// - l'envoi lance une réponse simulée de Fuzti qui s'écrit lettre à lettre : champ vide, le rond devient Stop ; un
///   message envoyé pendant la réponse rejoint la file d'attente (au-dessus de la barre) et part à sa fin.
struct BarrePrompt: View {
    @Binding var saisie: String
    var focus: FocusState<Bool>.Binding

    @State private var plusOuvert = false
    @State private var dictee = false
    @State private var indice = 0
    @State private var conversation = ConversationSimulee()

    private static let indices = ["Parle à Fuzti…", "Parle à Fuzti… un trajet ?", "Parle à Fuzti… une annonce ?",
                                  "Parle à Fuzti… un rappel ?"]

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let reponse = conversation.reponse {
                carteReponse(question: conversation.question ?? "", reponse: reponse)
                    .transition(.opacity.combined(with: .move(edge: .bottom)))
            }
            if !conversation.file.isEmpty {
                FileAttenteFuzti(file: conversation.file, reponseEnCours: conversation.enCours,
                                 annuler: { id in conversation.retirer(id) },
                                 envoyerMaintenant: { id in conversation.envoyerMaintenant(id) })
                    .padding(.horizontal, 4)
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
                             stop: { conversation.stopper() })
        }
        .animation(.smooth(duration: 0.25), value: conversation.reponse == nil)
        .animation(.easeOut(duration: 0.2), value: plusOuvert)
        .task {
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

/// Une conversation simulée (aucun réseau) : la réponse s'écrit en une dizaine de secondes, assez pour filmer Stop et
/// la file d'attente. Mêmes règles que l'app (ChatViewModel) : un envoi pendant une réponse va dans la file, la file
/// part à la fin de chaque réponse, Stop arrête la réponse et laisse la file en attente.
@MainActor
@Observable
final class ConversationSimulee {
    var question: String?
    var reponse: String?
    var enCours = false
    var dejaRepondu = false
    var file: [MessageEnFile] = []
    private var tache: Task<Void, Never>?

    private static let texte = "Avec plaisir ! Je regarde ça pour toi : je compare les meilleures options, je vérifie les prix et les délais, puis je te propose un récapitulatif clair. Tu pourras choisir en un geste."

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

    func retirer(_ id: UUID) { file.removeAll { $0.id == id } }

    func envoyerMaintenant(_ id: UUID) {
        guard !enCours, let i = file.firstIndex(where: { $0.id == id }) else { return }
        demarrer(file.remove(at: i).texte)
    }

    private func demarrer(_ t: String) {
        question = t
        reponse = ""
        enCours = true
        tache = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(900))
            for c in Self.texte {
                if Task.isCancelled { return }
                self?.reponse?.append(c)
                try? await Task.sleep(for: .milliseconds(50))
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
