import SwiftUI
import GameCore

struct RoomLobbyView: View {
    @ObservedObject var store: GameStore
    let lobby: RoomLobby
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.prefersTextFirstLayout) private var prefersTextFirstLayout

    var body: some View {
        GameSetupForm(docksActions: !prefersTextFirstLayout) {
            Section("Room") {
                Text(lobby.name).font(.title2.bold())
                Text("\(lobby.players.count) / \(RuleSet.maximumPlayers) players")
                Text(lobby.hostSeat == nil ? "The teacher’s device is the class display (not a player)" : "The host is also playing")
                    .foregroundStyle(.secondary)
            }
            Section("Board and Tokens") {
                if store.isHost {
                    Picker("Game Board", selection: Binding(get: { lobby.board }, set: store.pickBoard)) {
                        ForEach(GameBoard.allCases, id: \.self) { board in Text(board.title).tag(board) }
                    }
                } else { LabeledContent("Game Board", value: lobby.board.title) }
                if let seat = store.mySeat, let player = lobby.players.first(where: { $0.id == seat }) {
                    Picker("Your Token", selection: Binding(get: { player.token }, set: store.chooseToken)) {
                        ForEach(lobby.availableTokens(for: seat), id: \.self) { token in Text("Token \(token)").tag(token) }
                    }
                }
            }
            Section("Clockwise Seating Order") {
                ForEach(Array(lobby.players.enumerated()), id: \.element.id) { order, player in
                    seatRow(player, order: order)
                }
            }
        } actions: {
            if store.roomFailed {
                GameActionStatus(title: "The room closed. Return to Home to start again.", systemImage: "exclamationmark.triangle")
            } else if store.isHost {
                VStack(spacing: 0) {
                    if !lobby.canStart {
                        let missing = RuleSet.minimumPlayers - lobby.players.count
                        GameActionStatus(title: missing == 1 ? "1 more player needed to start" : "\(missing) more players needed to start",
                                         systemImage: "person.2")
                    }
                    GameActionButton(title: "Start Game", systemImage: "dice", action: store.startRoom)
                        .disabled(!lobby.canStart)
                        .accessibilityIdentifier("room-start")
                }
            } else {
                GameActionStatus(title: lobby.hostSeat == nil ? "Waiting for the teacher to start the game" : "Waiting for the host to start the game")
            }
        }
    }

    private func seatRow(_ player: GamePlayer, order: Int) -> some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
            : AnyLayout(HStackLayout(spacing: 8))
        return layout {
            HStack(spacing: 8) {
                TokenBadge(token: player.token)
                VStack(alignment: .leading, spacing: 2) {
                    Text(player.name)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(seatDetails(for: player, order: order))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .combine)
            if store.isHost {
                HStack(spacing: 4) {
                    seatButton("Move \(player.name) up", systemImage: "arrow.up") { store.shiftSeat(player.id, direction: -1) }
                        .disabled(order == 0)
                    seatButton("Move \(player.name) down", systemImage: "arrow.down") { store.shiftSeat(player.id, direction: 1) }
                        .disabled(order + 1 == lobby.players.count)
                }
                .buttonStyle(.borderless)
                .fixedSize(horizontal: true, vertical: false)
            }
        }
    }

    private func seatDetails(for player: GamePlayer, order: Int) -> String {
        var details = ["Seat \(order + 1)"]
        if player.id == store.mySeat { details.append("You") }
        if player.id == lobby.hostSeat { details.append("Host") }
        return details.joined(separator: " · ")
    }

    private func seatButton(_ title: String, systemImage: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: systemImage)
                .labelStyle(.iconOnly)
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(Rectangle())
        }
    }
}
