#if DEBUG
import GameCore
import SwiftUI

@MainActor
private struct CanvasPreview: View {
    @StateObject private var store: GameStore

    init(_ route: GameStore.Route = .home) {
        _store = StateObject(wrappedValue: Self.makeStore(at: route))
    }

    var body: some View {
        RootView(store: store)
            .tint(GameTheme.tint)
    }

    private static func makeStore(at route: GameStore.Route) -> GameStore {
        let catalog = try? ContentCatalog(bundle: .main)
        let directory = URL.temporaryDirectory
            .appendingPathComponent("AICrossroads-Canvas", isDirectory: true)
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
        let store = GameStore(catalog: catalog, saves: LocalSaveStore(directory: directory))

        switch route {
        case .home, .localSetup, .hostSetup:
            store.route = route
        case .join:
            store.role = .guest
            store.roomSearchID = UUID()
            store.notice = "Canvas preview. Tap Search Again to look for a real room."
            store.route = .join
        case .lobby:
            guard let catalog else { break }
            var room = HostRoom(name: "Canvas Sample Room", hostPlays: true, playerName: "Player 1",
                                contentVersion: catalog.version)
            room.lobby.players = samplePlayers
            store.role = .host
            store.hostRoom = room
            store.lobby = room.lobby
            store.mySeat = room.lobby.hostSeat
            store.route = .hostSetup
            store.route = .lobby
        case .table:
            store.route = .localSetup
            store.startLocal(players: samplePlayers, board: .short)
        }
        return store
    }

    private static var samplePlayers: [GamePlayer] {
        (1...RuleSet.minimumPlayers).map { seat in
            GamePlayer(id: seat, name: "Player \(seat)", token: seat)
        }
    }
}

#Preview("01 · Home — Interactive") {
    CanvasPreview()
}

#Preview("02 · How to Play") {
    NavigationStack { RulesView() }
        .tint(GameTheme.tint)
}

#Preview("03 · Single-Device Setup") {
    CanvasPreview(.localSetup)
}

#Preview("04 · Host a Room") {
    CanvasPreview(.hostSetup)
}

#Preview("05 · Join a Room") {
    CanvasPreview(.join)
}

#Preview("06 · Room Lobby — Offline Sample") {
    CanvasPreview(.lobby)
}

#Preview("07 · Game Table — Playable Sample") {
    CanvasPreview(.table)
}
#endif
