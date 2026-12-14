import SwiftUI

/// La barre « Parle à Fuzti » de la démo, reprise de la mise en page de la PR (capsule de rayon 28, champ en haut,
/// puis le bouton +, la puce « Auto », le micro et l'appel), redessinée ici avec des SF Symbols, sans aucun code de
/// l'app. Le bouton + ouvre ses options, le micro passe en dictée simulée, l'indice du champ change toutes les 3 s.
struct BarrePrompt: View {
    @Binding var saisie: String
    var focus: FocusState<Bool>.Binding

    @State private var plusOuvert = false
    @State private var modeleOuvert = false
    @State private var modele = "Auto"
    @State private var dictee = false
    @State private var pouls = false
    @State private var indice = 0

    private static let indices = ["Parle à Fuzti…", "Parle à Fuzti… un trajet ?", "Parle à Fuzti… une annonce ?",
                                  "Parle à Fuzti… un rappel ?"]
    private static let modeles = ["Auto", "Rapide", "Réflexion"]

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

    private var capsule: some View {
        VStack(spacing: 0) {
            champ.frame(minHeight: 48, alignment: .topLeading)
            HStack(spacing: 9) {
                rond(plusOuvert ? "xmark" : "plus", libelle: plusOuvert ? "Fermer le menu" : "Ajouter") {
                    modeleOuvert = false
                    plusOuvert.toggle()
                }
                if !dictee { pilule }
                Spacer(minLength: 0)
                boutonMicro
                if !tape && !dictee {
                    Button {} label: {
                        Image(systemName: "phone.fill")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(Color(red: 0.04, green: 0.12, blue: 0.24))
                            .frame(width: 32, height: 32)
                            .background(Circle().fill(RadialGradient(colors: [Color(red: 0.72, green: 0.97, blue: 0.99),
                                                                              Color(red: 0.33, green: 0.89, blue: 0.97)],
                                                                     center: UnitPoint(x: 0.35, y: 0.28), startRadius: 0, endRadius: 31)))
                    }
                    .buttonStyle(.plain)
                    .padding(.leading, 3)
                    .accessibilityLabel("Appeler Fuzti")
                }
            }
            .frame(height: 32)
        }
        .padding(.vertical, 6)
        .padding(.horizontal, 10)
        .background {
            ZStack {
                RoundedRectangle(cornerRadius: 28).fill(Color(red: 0.08, green: 0.11, blue: 0.17, opacity: 0.55))
                RoundedRectangle(cornerRadius: 28)
                    .strokeBorder(Color(red: 0.85, green: 0.92, blue: 0.98, opacity: focus.wrappedValue ? 0.7 : 0.36),
                                  lineWidth: focus.wrappedValue ? 1 : 0.75)
            }
        }
        .accessibilityIdentifier("barre-prompt")
    }

    @ViewBuilder private var champ: some View {
        if dictee {
            HStack(spacing: 7) {
                Circle().fill(Color(red: 0.9, green: 0.28, blue: 0.3)).frame(width: 8, height: 8).opacity(pouls ? 1 : 0.4)
                Text("Dictée en cours…").font(.system(size: 17)).foregroundStyle(.white.opacity(0.92))
            }
            .padding(.leading, 16).padding(.vertical, 4)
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
                .padding(.leading, 16).padding(.trailing, 6)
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
                Text(modele).font(.system(size: 13, weight: .medium)).lineLimit(1)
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
        .accessibilityLabel("Modèle : " + (modele == "Auto" ? "Fuzti Auto" : modele))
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
            ForEach(Self.modeles, id: \.self) { m in
                Button {
                    modele = m
                    modeleOuvert = false
                } label: {
                    HStack {
                        Text(m).font(.system(size: 15))
                        Spacer()
                        if m == modele { Image(systemName: "checkmark").font(.system(size: 13, weight: .semibold)) }
                    }
                    .foregroundStyle(.white)
                    .padding(.horizontal, 16)
                    .frame(height: 40)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.vertical, 6)
        .frame(width: 200)
        .background(RoundedRectangle(cornerRadius: 20).fill(Color(red: 0.1, green: 0.12, blue: 0.18, opacity: 0.92)))
        .padding(.leading, 40)
        .transition(.opacity.combined(with: .move(edge: .bottom)))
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
