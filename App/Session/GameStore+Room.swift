import Foundation
import GameCore

extension GameStore {
    func createRoom(name: String, hostPlays: Bool, playerName: String) {
        guard let catalog else { return }
        resetSession()
        let title = RoomLobby.displayName(name, fallback: "AI Crossroads")
        let room = HostRoom(name: title, hostPlays: hostPlays, playerName: playerName, contentVersion: catalog.version)
        do {
            try transport.host(named: title)
            role = .host
            hostRoom = room
            lobby = room.lobby
            mySeat = room.lobby.hostSeat
            route = .lobby
        } catch {
            print("😡 ERROR: \(error.localizedDescription) in the room")
            explain(error)
        }
    }

    func browseRooms() {
        if route != .join { resetSession() }
        if let peer = hostLink {
            hostLink = nil
            transport.close(peer)
        }
        nearby = []
        roomDiscoveryIssue = nil
        roomSearchID = nil
        notice = nil
        connecting = false
        role = .guest
        route = .join
        transport.browse()
    }

    func joinRoom(_ room: NearbyRoom, name: String) {
        guard role == .guest, !connecting else { return }
        joiningName = RoomLobby.displayName(name, fallback: "")
        notice = nil
        connecting = true
        hostLink = transport.connect(room)
    }

    func pickBoard(_ board: GameBoard) {
        guard role == .host, var room = hostRoom, !room.isStarted else { return }
        room.lobby.board = board
        updateLobby(room)
    }

    func shiftSeat(_ seat: Int, direction: Int) {
        guard role == .host, var room = hostRoom, !room.isStarted,
              let index = room.lobby.players.firstIndex(where: { $0.id == seat }),
              room.lobby.players.indices.contains(index + direction) else { return }
        room.lobby.players.swapAt(index, index + direction)
        updateLobby(room)
    }

    func chooseToken(_ token: Int) {
        guard let mySeat, route == .lobby else { return }
        if role == .guest, let hostLink { transport.send(ClientMessage.token(token), to: hostLink) }
        if role == .host { applyToken(token, seat: mySeat) }
    }

    func startRoom() {
        guard let catalog, role == .host, var room = hostRoom, !room.isStarted else { return }
        do {
            try room.start()
            let new = try GameState(players: room.lobby.players, board: room.lobby.board, contentVersion: catalog.version,
                                    cards: catalog.references, parallelOpening: true, shuffle: random.shuffle)
            hostRoom = room
            accept(new)
        } catch {
            print("😡 ERROR: \(error.localizedDescription) in the room")
            explain(error)
        }
    }

    func broadcast(_ message: HostMessage) {
        guard let room = hostRoom else { return }
        for peer in room.seatsByPeer.keys { transport.send(message, to: peer) }
    }

    func updateLobby(_ room: HostRoom) {
        hostRoom = room
        lobby = room.lobby
        broadcast(.lobby(room.lobby))
    }

    @discardableResult
    func applyToken(_ token: Int, seat: Int) -> Bool {
        guard var room = hostRoom, !room.isStarted, room.lobby.setToken(token, for: seat) else { return false }
        updateLobby(room)
        return true
    }
}
