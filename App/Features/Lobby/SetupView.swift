import SwiftUI
import GameCore

struct SetupView: View {
    @ObservedObject var store: GameStore
    @Environment(\.prefersTextFirstLayout) private var prefersTextFirstLayout
    @FocusState private var focusedSeat: Int?
    @State private var playerCount = RuleSet.minimumPlayers
    @State private var board = GameBoard.short
    @State private var nicknames = Array(repeating: "", count: RuleSet.maximumPlayers)
    @State private var confirmsReplacement = false

    var body: some View {
        GameSetupForm(docksActions: !prefersTextFirstLayout && focusedSeat == nil) {
            Section {
                Stepper("\(playerCount) players", value: $playerCount, in: RuleSet.minimumPlayers...RuleSet.maximumPlayers)
                Picker("Game Board", selection: $board) {
                    ForEach(GameBoard.allCases, id: \.self) { option in Text(option.title).tag(option) }
                }
            } header: {
                Text("Game Setup")
            } footer: {
                Text("Sit in clockwise order. Tokens are assigned by seat.")
            }
            Section {
                ForEach(1...playerCount, id: \.self) { seat in
                    HStack(spacing: 12) {
                        TokenBadge(token: seat, diameter: 24).accessibilityHidden(true)
                        TextField("Enter a nickname", text: $nicknames[seat - 1])
                            .autocorrectionDisabled()
                            .submitLabel(.done)
                            .focused($focusedSeat, equals: seat)
                            .accessibilityLabel("Nickname for player \(seat)")
                            .accessibilityIdentifier("local-nickname-\(seat)")
                    }
                }
            } header: {
                Text("Player Nicknames (Optional)")
            } footer: {
                Text("Leave a nickname blank to show only the player number.")
            }
        } actions: {
            GameActionButton(title: "Start Game", systemImage: "dice") {
                focusedSeat = nil
                if store.hasLocalSave { confirmsReplacement = true } else { start() }
            }
            .accessibilityIdentifier("start-local")
        }
        .scrollDismissesKeyboard(.interactively)
        .onSubmit { focusedSeat = nil }
        .confirmationDialog("Replace the Saved Game?", isPresented: $confirmsReplacement, titleVisibility: .visible) {
            Button("Replace and Start", role: .destructive, action: start)
        }
    }

    private func start() {
        let seats = (1...playerCount).map { seat in
            let nickname = nicknames[seat - 1].trimmingCharacters(in: .whitespacesAndNewlines)
            let name = nickname.isEmpty ? "\(seat)" : String(nickname.prefix(24))
            return GamePlayer(id: seat, name: name, token: seat)
        }
        store.startLocal(players: seats, board: board)
    }
}
