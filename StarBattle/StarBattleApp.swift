import SwiftUI

@main
struct StarBattleApp: App {
    var body: some Scene {
        WindowGroup {
            GameView()
                .preferredColorScheme(.dark)
        }
    }
}

struct GameView: View {
    private enum Sheet: String, Identifiable {
        case library
        case rules

        var id: String { rawValue }
    }

    @State private var game = GameSession()
    @State private var sheet: Sheet?
    @State private var confirmReset = false
    @AccessibilityFocusState private var hintFocused: Bool
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    var body: some View {
        ScrollViewReader { scroll in
            ScrollView {
                VStack(spacing: 16) {
                    header
                    puzzleStatus

                    BoardView(puzzle: game.puzzle, marks: game.marks, hint: game.currentHint, onTap: game.tap)
                        .padding(.leading, -5)

                    controls
                    gameMessage
                        .id("game-message")
                }
                .padding(.horizontal, 20)
                .padding(.top, horizontalSizeClass == .regular ? 28 : 9)
                .padding(.bottom, 24)
                .frame(maxWidth: horizontalSizeClass == .regular ? 620 : 516)
                .frame(maxWidth: .infinity)
            }
            .scrollBounceBehavior(.basedOnSize)
            .onChange(of: game.currentHint != nil) { _, isVisible in
                if isVisible {
                    withAnimation(.easeInOut(duration: 0.22)) {
                        scroll.scrollTo("game-message", anchor: .bottom)
                    }
                    hintFocused = true
                }
            }
        }
        .background {
            ZStack(alignment: .topLeading) {
                Theme.background
                RadialGradient(
                    colors: [Color(red: 0.10, green: 0.14, blue: 0.23), Theme.background],
                    center: .topLeading,
                    startRadius: 16,
                    endRadius: 500
                )
            }
            .ignoresSafeArea()
        }
        .foregroundStyle(Theme.primary)
        .sheet(item: $sheet) { destination in
            switch destination {
            case .library:
                LibrarySheet(game: game)
            case .rules:
                RulesSheet()
            }
        }
        .confirmationDialog("Rätsel neu starten?", isPresented: $confirmReset, titleVisibility: .visible) {
            Button("Rätsel zurücksetzen", role: .destructive) { game.reset() }
            Button("Abbrechen", role: .cancel) {}
        } message: {
            Text("Alle Sterne und Kreuze in diesem Rätsel werden entfernt.")
        }
    }

    private var header: some View {
        HStack(spacing: 11) {
            ZStack {
                RoundedRectangle(cornerRadius: 13)
                    .fill(Theme.gold)
                    .frame(width: 42, height: 42)
                Image(systemName: "star.fill")
                    .font(.system(size: 21, weight: .semibold))
                    .foregroundStyle(Theme.background)
            }
            .accessibilityHidden(true)

            Text("Star Battle")
                .font(.system(.largeTitle, design: .serif, weight: .semibold))
                .accessibilityAddTraits(.isHeader)
                .lineLimit(1)
                .minimumScaleFactor(0.67)

            Spacer(minLength: 4)

            HStack(spacing: 6) {
                iconButton("square.grid.2x2", label: "Rätsel wählen") { sheet = .library }
                iconButton("questionmark", label: "Spielregeln") { sheet = .rules }
            }
        }
        .frame(minHeight: 48)
    }

    private var puzzleStatus: some View {
        let conflicts = game.puzzle.conflicts(among: game.stars)
        let hasConflicts = !conflicts.isEmpty
        return HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(game.puzzle.title)
                    .font(.system(.title3, design: .serif, weight: .semibold))
                    .accessibilityAddTraits(.isHeader)
                Text("\(game.puzzle.size) × \(game.puzzle.size)  ·  2 Sterne je Gruppe")
                    .font(.caption)
                    .foregroundStyle(Theme.secondary)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 4) {
                HStack(spacing: 6) {
                    Image(systemName: game.isSolved ? "checkmark.seal.fill" : "star.fill")
                        .font(.caption)
                    Text("\(game.stars.count) / \(game.puzzle.starGoal)")
                        .font(.system(.subheadline, design: .monospaced, weight: .semibold))
                        .contentTransition(.numericText())
                }
                .foregroundStyle(game.isSolved ? Theme.green : hasConflicts ? Theme.red : Theme.gold)
                .accessibilityLabel("\(game.stars.count) von \(game.puzzle.starGoal) Sternen")
                if hasConflicts {
                    Label("Regelkonflikt", systemImage: "exclamationmark.circle")
                        .font(.caption2)
                        .foregroundStyle(Theme.red)
                }
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
        .frame(minHeight: 65)
        .background(Theme.panel, in: .rect(cornerRadius: 13))
        .overlay {
            RoundedRectangle(cornerRadius: 13)
                .strokeBorder(Theme.border, lineWidth: 1)
                .allowsHitTesting(false)
        }
    }

    private var controls: some View {
        HStack(spacing: 8) {
            HStack(spacing: 3) {
                modeButton(.star, title: "Stern", symbol: "star.fill")
                modeButton(.excluded, title: "Kreuz", symbol: "xmark")
            }
            .padding(3)
            .background(Theme.panel, in: .rect(cornerRadius: 12))
            .overlay {
                RoundedRectangle(cornerRadius: 12)
                    .strokeBorder(Theme.border, lineWidth: 1)
                    .allowsHitTesting(false)
            }
            .disabled(game.isSolved)

            iconButton("arrow.uturn.backward", label: "Rückgängig", action: game.undo)
                .disabled(!game.canUndo)

            Menu {
                Button("Rätsel neu starten", systemImage: "arrow.counterclockwise", role: .destructive) {
                    confirmReset = true
                }
                .disabled(!game.canUndo)
            } label: {
                iconLabel("ellipsis")
            }
            .accessibilityLabel("Weitere Aktionen")
        }
    }

    private func modeButton(_ mode: CellMark, title: String, symbol: String) -> some View {
        let selected = game.inputMode == mode
        return Button {
            game.inputMode = mode
        } label: {
            Label(title, systemImage: symbol)
                .font(.subheadline.weight(selected ? .bold : .semibold))
                .foregroundStyle(selected ? Theme.background : Theme.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.72)
                .padding(.horizontal, 4)
                .frame(maxWidth: .infinity, minHeight: 40)
                .background {
                    if selected {
                        RoundedRectangle(cornerRadius: 9).fill(Theme.gold)
                    }
                }
        }
        .buttonStyle(.plain)
        .opacity(game.isSolved ? 0.56 : 1)
        .accessibilityAddTraits(selected ? .isSelected : [])
        .accessibilityIdentifier(mode == .star ? "mode-star" : "mode-cross")
    }

    @ViewBuilder
    private var gameMessage: some View {
        if game.isSolved {
            VStack(alignment: .leading, spacing: 9) {
                Label("Rätsel gelöst!", systemImage: "checkmark.seal.fill")
                    .font(.headline)
                    .foregroundStyle(Theme.green)

                if let next = game.puzzles.first(where: { !game.status(for: $0).isSolved }) {
                    primaryButton("Nächstes Rätsel", symbol: "arrow.right") {
                        game.select(next)
                    }
                } else {
                    Text("Du hast alle \(game.puzzles.count) Rätsel gelöst.")
                        .font(.subheadline)
                        .foregroundStyle(Theme.secondary)
                    primaryButton("Rätsel wählen", symbol: "square.grid.2x2") {
                        sheet = .library
                    }
                }
            }
            .padding(13)
            .background(Theme.panel, in: .rect(cornerRadius: 13))
        } else if let hint = game.currentHint {
            VStack(alignment: .leading, spacing: 9) {
                HStack(alignment: .top) {
                    Label(hint.title, systemImage: "lightbulb.fill")
                        .font(.headline)
                        .foregroundStyle(Theme.gold)
                        .accessibilityAddTraits(.isHeader)
                        .accessibilityFocused($hintFocused)
                        .accessibilityIdentifier("hint-title")
                        .frame(maxWidth: .infinity, alignment: .leading)

                    Button {
                        game.currentHint = nil
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(Theme.secondary)
                            .frame(width: 38, height: 32)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Hinweis schließen")
                    .padding(.trailing, -8)
                    .padding(.top, -7)
                }

                Text(hint.explanation)
                    .font(.subheadline)
                    .foregroundStyle(Theme.primary)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("hint-explanation")

                primaryButton(hint.actionTitle, symbol: "checkmark", action: game.applyHint)
                    .accessibilityIdentifier("apply-hint")
            }
            .padding(13)
            .background(Theme.panel, in: .rect(cornerRadius: 13))
            .overlay {
                RoundedRectangle(cornerRadius: 13)
                    .strokeBorder(Theme.gold.opacity(0.40), lineWidth: 1)
                    .allowsHitTesting(false)
            }
        } else {
            primaryButton("Hinweis", symbol: "lightbulb", action: game.showHint)
                .accessibilityIdentifier("show-hint")
        }
    }
}

private struct IconButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(isEnabled ? (configuration.isPressed ? 0.65 : 1) : 0.43)
    }
}

private func iconButton(_ symbol: String, label: String, action: @escaping () -> Void) -> some View {
    Button(action: action) { iconLabel(symbol) }
        .buttonStyle(IconButtonStyle())
        .accessibilityLabel(label)
}

private func iconLabel(_ symbol: String) -> some View {
    Image(systemName: symbol)
        .font(.system(size: 16, weight: .semibold))
        .foregroundStyle(Theme.secondary)
        .frame(width: 44, height: 46)
        .background(Theme.panel, in: .rect(cornerRadius: 12))
        .overlay {
            RoundedRectangle(cornerRadius: 12)
                .strokeBorder(Theme.border, lineWidth: 1)
        }
}

private func primaryButton(_ title: String, symbol: String, action: @escaping () -> Void) -> some View {
    Button(action: action) {
        HStack(spacing: 9) {
            Image(systemName: symbol)
                .font(.system(size: 16, weight: .semibold))
            Text(title)
                .font(.body.weight(.bold))
        }
        .multilineTextAlignment(.center)
        .foregroundStyle(Theme.background)
        .frame(maxWidth: .infinity, minHeight: 48)
        .padding(.horizontal, 10)
        .background(Theme.gold.gradient, in: .rect(cornerRadius: 12))
        .contentShape(.rect(cornerRadius: 12))
    }
    .buttonStyle(IconButtonStyle())
}

private struct LibrarySheet: View {
    let game: GameSession
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        SheetFrame(title: "Rätsel wählen") {
            ForEach(game.puzzles) { puzzle in
                let status = game.status(for: puzzle)
                let selected = game.puzzle.id == puzzle.id

                Button {
                    game.select(puzzle)
                    dismiss()
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: status.isSolved ? "checkmark.seal.fill" : "star")
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundStyle(status.isSolved ? Theme.green : Theme.gold)
                            .frame(width: 36, height: 36)
                            .background(Theme.background, in: .rect(cornerRadius: 9))
                            .accessibilityHidden(true)

                        VStack(alignment: .leading, spacing: 3) {
                            Text(puzzle.title)
                                .font(.headline)
                                .foregroundStyle(Theme.primary)
                            Text("\(puzzle.size) × \(puzzle.size)  ·  \(status.starCount) von \(puzzle.starGoal) Sternen")
                                .font(.caption)
                                .foregroundStyle(Theme.secondary)
                        }
                        Spacer(minLength: 0)
                        Image(systemName: selected ? "checkmark" : "chevron.right")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(selected ? Theme.gold : Theme.secondary)
                            .accessibilityHidden(true)
                    }
                    .padding(12)
                    .background(Theme.panel, in: .rect(cornerRadius: 12))
                    .contentShape(.rect(cornerRadius: 12))
                }
                .buttonStyle(IconButtonStyle())
                .accessibilityAddTraits(selected ? .isSelected : [])
                .accessibilityIdentifier("puzzle-\(puzzle.id)")
            }
        }
    }
}

private struct RulesSheet: View {
    private let privacyURL = URL(string: "https://github.com/nasch72kadse/StarBattleComplete/blob/main/PRIVACY.md")!

    var body: some View {
        SheetFrame(title: "Spielregeln") {
            rule("Zwei Sterne pro Gruppe", symbol: "star.fill",
                 text: "Setze genau zwei Sterne in jede Zeile, jede Spalte und jedes farbig markierte Gebiet.")
            rule("Abstand halten", symbol: "square.dashed",
                 text: "Sterne dürfen sich weder an einer Kante noch diagonal berühren.")
            rule("Felder markieren", symbol: "xmark",
                 text: "Wähle Stern oder Kreuz und tippe auf ein Feld. Erneutes Tippen mit demselben Werkzeug entfernt die Markierung.")
            rule("Hinweise nutzen", symbol: "lightbulb",
                 text: "Der Hinweis hebt Felder hervor und erklärt den nächsten Schritt. Du kannst ihn selbst ausführen oder direkt übernehmen.")
            rule("Datenschutz", symbol: "hand.raised",
                 text: "Star Battle speichert deinen Spielstand auf dem Gerät. Die App nutzt keine Konten, Werbung oder Analysedienste.")
            Link(destination: privacyURL) {
                Label("Datenschutzerklärung", systemImage: "arrow.up.right")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.gold)
                    .frame(minHeight: 44, alignment: .leading)
                    .padding(.horizontal, 14)
            }
        }
    }

    private func rule(_ title: String, symbol: String, text: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Label(title, systemImage: symbol)
                .font(.headline)
                .foregroundStyle(Theme.gold)
            Text(text)
                .font(.subheadline)
                .foregroundStyle(Theme.primary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.panel, in: .rect(cornerRadius: 12))
    }
}

private struct SheetFrame<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text(title)
                        .font(.system(.largeTitle, design: .serif, weight: .semibold))
                        .foregroundStyle(Theme.primary)
                        .accessibilityAddTraits(.isHeader)
                    Spacer()
                    iconButton("xmark", label: "Schließen") { dismiss() }
                }
                .padding(.bottom, 4)

                content
            }
            .padding(20)
            .frame(maxWidth: 500)
            .frame(maxWidth: .infinity)
        }
        .presentationDragIndicator(.visible)
        .presentationBackground(Theme.background)
    }
}
