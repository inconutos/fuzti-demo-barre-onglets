import SwiftUI

/// La barre « Parle à Fuzti » de la démo (capsule de rayon 28 ; au repos une ligne : +, texte vivant, micro ; la puce
/// « Auto » seulement pendant la saisie ; pas de bouton d'appel), redessinée ici avec des SF Symbols.
/// Le bouton + ouvre ses options, le micro passe en dictée simulée, l'indice du champ change toutes les 3 s.
/// Le menu de la puce reprend celui de l'app : modèles Fuzti Auto, GPT, Claude, Grok, Gemini, DeepSeek et la
/// réflexion Rapide / Équilibré / Approfondi.
struct BarrePrompt: View {
    @Binding var saisie: String
    var focus: FocusState<Bool>.Binding

    @State private var plusOuvert = false
    @State private var modeleOuvert = false
    @State private var modele = "fuzti-auto"
    @State private var effort = "normal"
    @State private var dictee = false
    @State private var pouls = false
    @State private var indice = 0

    private static let indices = ["Parle à Fuzti…", "Parle à Fuzti… un trajet ?", "Parle à Fuzti… une annonce ?",
                                  "Parle à Fuzti… un rappel ?"]
    /// Les modèles du menu « Auto » de l'app (id, nom, marque).
    private static let modeles: [Modele] = [
        Modele(id: "fuzti-auto", nom: "Fuzti Auto", marque: "F"),
        Modele(id: "chatgpt", nom: "GPT", marque: "G"),
        Modele(id: "claude", nom: "Claude", marque: "C"),
        Modele(id: "grok", nom: "Grok", marque: "X"),
        Modele(id: "gemini", nom: "Gemini", marque: "Ge"),
        Modele(id: "deepseek", nom: "DeepSeek", marque: "D"),
    ]
    /// La réflexion de l'app (id, nom).
    private static let efforts: [Effort] = [
        Effort(id: "rapide", nom: "Rapide"), Effort(id: "normal", nom: "Équilibré"), Effort(id: "poussee", nom: "Approfondi"),
    ]

    /// Le texte de la puce : « Auto » pour Fuzti Auto, sinon le nom du modèle.
    private var pastille: String {
        modele == "fuzti-auto" ? "Auto" : (Self.modeles.first { $0.id == modele }?.nom ?? "Auto")
    }

    private var tape: Bool { !saisie.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if plusOuvert { menuPlus }
            if modeleOuvert { menuModeles }
            capsule
        }
        .animation(.easeOut(duration: 0.2), value: plusOuvert)
        .animation(.easeOut(duration: 0.2), value: modeleOuvert)
        .task {
            // Indice vivant : le texte d'invite change toutes les 3 s tant que le champ est vide.
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(3))
                if saisie.isEmpty && !focus.wrappedValue {
                    withAnimation(.easeInOut(duration: 0.3)) { indice = (indice + 1) % Self.indices.count }
                }
            }
        }
    }

    /// La puce du modèle n'est montrée que pendant la saisie (champ focalisé, clavier sorti).
    private var avecModele: Bool { focus.wrappedValue && !dictee }

    /// Au repos : une seule ligne compacte (+, texte vivant, micro). Pendant la saisie, la puce Auto apparaît dessous,
    /// juste au-dessus du clavier, en fondu (même mouvement que le clavier, aucun saut).
    private var capsule: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .center, spacing: 6) {
                rond(plusOuvert ? "xmark" : "plus", libelle: plusOuvert ? "Fermer le menu" : "Ajouter") {
                    modeleOuvert = false
                    plusOuvert.toggle()
                }
                champ
                boutonMicro
            }
            .frame(minHeight: 36)
            if avecModele {
                pilule
                    .padding(.leading, 2)
                    .padding(.bottom, 2)
                    .transition(.opacity.combined(with: .move(edge: .bottom)))
            }
        }
        .padding(.vertical, 6)
        .padding(.horizontal, 8)
        .animation(.smooth(duration: 0.25), value: avecModele)
        .onChange(of: focus.wrappedValue) { _, f in if !f { modeleOuvert = false } }
        .background {
            ZStack {
                RoundedRectangle(cornerRadius: 28).fill(Color(red: 0.08, green: 0.11, blue: 0.17, opacity: 0.55))
                RoundedRectangle(cornerRadius: 28)
                    .strokeBorder(Color(red: 0.85, green: 0.92, blue: 0.98, opacity: focus.wrappedValue ? 0.7 : 0.36),
                                  lineWidth: focus.wrappedValue ? 1 : 0.75)
            }
        }
        // Conteneur : `.contain` garde les identifiants des enfants (champ-prompt, puce-modele…) ; l'identifiant
        // « capsule-prompt » est celui de la capsule entière (le test mesure son bas, puce Auto comprise).
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("capsule-prompt")
    }

    @ViewBuilder private var champ: some View {
        if dictee {
            HStack(spacing: 7) {
                Circle().fill(Color(red: 0.9, green: 0.28, blue: 0.3)).frame(width: 8, height: 8).opacity(pouls ? 1 : 0.4)
                Text("Dictée en cours…").font(.system(size: 17)).foregroundStyle(.white.opacity(0.92))
            }
            .padding(.leading, 4).padding(.vertical, 4)
            .frame(maxWidth: .infinity, alignment: .leading)
            .frame(height: 30)
            .onAppear { withAnimation(.easeInOut(duration: 0.55).repeatForever(autoreverses: true)) { pouls = true } }
        } else {
            TextField("", text: $saisie, prompt: Text(Self.indices[indice]).foregroundStyle(Color.white), axis: .vertical)
                .font(.system(size: 17))
                .lineLimit(1...5)
                .foregroundStyle(Color(red: 0.95, green: 0.96, blue: 1))
                .tint(.white)
                .submitLabel(.send)
                .focused(focus)
                .onSubmit { saisie = "" }
                .padding(.vertical, 4)
                .padding(.leading, 4).padding(.trailing, 4)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityLabel("Parle à Fuzti")
                .accessibilityIdentifier("champ-prompt")
        }
    }

    private var pilule: some View {
        Button {
            plusOuvert = false
            modeleOuvert.toggle()
        } label: {
            HStack(spacing: 4) {
                Image(systemName: "sparkle").font(.system(size: 11, weight: .bold))
                    .foregroundStyle(Color(red: 0.96, green: 0.74, blue: 0.45))
                Text(pastille).font(.system(size: 13, weight: .medium)).lineLimit(1)
                Image(systemName: "chevron.down").font(.system(size: 9, weight: .bold))
                    .rotationEffect(.degrees(modeleOuvert ? 180 : 0)).opacity(0.8)
            }
            .foregroundStyle(.white)
            .padding(.leading, 7).padding(.trailing, 9)
            .frame(height: 26)
            .background(Color.white.opacity(0.08), in: Capsule())
            .overlay(Capsule().strokeBorder(Color.white.opacity(0.18), lineWidth: 0.5))
            .contentShape(Rectangle().inset(by: -9))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Modèle : " + (pastille == "Auto" ? "Fuzti Auto" : pastille))
        .accessibilityIdentifier("puce-modele")
    }

    private var boutonMicro: some View {
        Button {
            if tape { saisie = "" } else { dictee.toggle(); pouls = false }
        } label: {
            Image(systemName: tape ? "arrow.up" : "mic")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(tape ? Color(red: 0.08, green: 0.09, blue: 0.17) : .white)
                .frame(width: 30, height: 30)
                .background(Circle().fill(tape ? Color.white : dictee ? Color(red: 0.9, green: 0.28, blue: 0.3) : Color.white.opacity(0.09)))
                .overlay(Circle().strokeBorder(Color.white.opacity(tape || dictee ? 0 : 0.16), lineWidth: 0.5))
                .contentShape(Circle().inset(by: -7))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(tape ? "Envoyer" : dictee ? "Arrêter la dictée" : "Micro")
        .accessibilityIdentifier("micro")
    }

    private func rond(_ symbole: String, libelle: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbole)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 30, height: 30)
                .background(Circle().fill(Color.white.opacity(0.09)))
                .overlay(Circle().strokeBorder(Color.white.opacity(0.18), lineWidth: 0.5))
                .frame(width: 44, height: 44)
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .frame(width: 30, height: 30)
        .accessibilityLabel(libelle)
        .accessibilityIdentifier("bouton-plus")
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
        .background(RoundedRectangle(cornerRadius: 20).fill(Color(red: 0.1, green: 0.12, blue: 0.18, opacity: 0.92)))
        .transition(.opacity.combined(with: .move(edge: .bottom)))
        .accessibilityIdentifier("menu-plus")
    }

    private var menuModeles: some View {
        VStack(alignment: .leading, spacing: 0) {
            titreMenu("Modèle")
            VStack(spacing: 2) {
                ForEach(Self.modeles) { m in
                    VStack(spacing: 0) {
                        if m.id != Self.modeles.first?.id { Rectangle().fill(Color.white.opacity(0.07)).frame(height: 1) }
                        ligneModele(id: m.id, nom: m.nom, marque: m.marque)
                    }
                }
            }
            titreMenu("Réflexion")
            HStack(spacing: 4) {
                ForEach(Self.efforts) { e in
                    let on = e.id == effort
                    Button { effort = e.id } label: {
                        Text(e.nom)
                            .font(.system(size: 12, weight: on ? .bold : .medium))
                            .foregroundStyle(on ? Color(red: 0.08, green: 0.09, blue: 0.17) : Color.white.opacity(0.8))
                            .lineLimit(1)
                            .frame(maxWidth: .infinity, minHeight: 28)
                            .background(on ? Color.white : Color.clear, in: RoundedRectangle(cornerRadius: 9))
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(on ? .isSelected : [])
                }
            }
            .padding(3)
            .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 12))
            .padding(.horizontal, 4).padding(.bottom, 4)
        }
        .padding(8)
        .frame(width: 230)
        .background {
            ZStack {
                RoundedRectangle(cornerRadius: 18).fill(.ultraThinMaterial)
                RoundedRectangle(cornerRadius: 18).fill(Color(red: 22 / 255, green: 24 / 255, blue: 36 / 255, opacity: 0.62))
            }
            .shadow(color: Color.black.opacity(0.35), radius: 18, y: 16)
        }
        .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(Color.white.opacity(0.16), lineWidth: 1))
        .foregroundStyle(Color.white)
        .transition(.opacity.combined(with: .move(edge: .bottom)))
        .accessibilityIdentifier("menu-modele")
    }

    private func titreMenu(_ t: String) -> some View {
        Text(t.uppercased())
            .font(.system(size: 10.5, weight: .bold))
            .tracking(0.84)
            .foregroundStyle(Color.white.opacity(0.55))
            .padding(.top, 6).padding(.bottom, 4).padding(.horizontal, 8)
            .accessibilityAddTraits(.isHeader)
    }

    private func ligneModele(id: String, nom: String, marque: String) -> some View {
        let on = id == modele
        let auto = id == "fuzti-auto"
        return Button {
            modele = id
            modeleOuvert = false
        } label: {
            HStack(spacing: 10) {
                Text(marque)
                    .font(.system(size: 10.5, weight: .bold))
                    .foregroundStyle(auto ? Color(red: 0.16, green: 0.1, blue: 0.03) : Color.white)
                    .frame(width: 22, height: 22)
                    .background(auto ? Color(red: 0.95, green: 0.76, blue: 0.31) : Color.white.opacity(0.14),
                                in: RoundedRectangle(cornerRadius: 6))
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(nom).font(.system(size: 14, weight: .medium))
                    if auto { Text("par défaut").font(.system(size: 11)).foregroundStyle(Color.white.opacity(0.62)) }
                }
                Spacer(minLength: 0)
                if on { Image(systemName: "checkmark").font(.system(size: 13, weight: .bold)) }
            }
            .padding(.vertical, 6).padding(.horizontal, 8)
            .frame(minHeight: 40)
            .background(Color.white.opacity(on ? 0.12 : 0), in: RoundedRectangle(cornerRadius: 12))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(on ? .isSelected : [])
    }

    private func ligne(_ symbole: String, _ titre: String) -> some View {
        Button { plusOuvert = false } label: {
            HStack(spacing: 12) {
                Image(systemName: symbole).frame(width: 22)
                Text(titre).font(.system(size: 15))
                Spacer(minLength: 0)
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 16)
            .frame(height: 42)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

/// Un modèle du menu « Auto ».
private struct Modele: Identifiable {
    let id: String
    let nom: String
    let marque: String
}

/// Un réglage de réflexion.
private struct Effort: Identifiable {
    let id: String
    let nom: String
}
