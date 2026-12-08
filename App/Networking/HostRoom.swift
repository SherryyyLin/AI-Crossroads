import Foundation
import GameCore

enum RoomJoinError: String, Error, Equatable {
    case version = "The game versions don’t match. Install the same version on both devices."
    case started = "This game has already started. You can’t join now."
    case full = "The room is full. There are no open seats."
}

struct HostRoom {
    var lobby: RoomLobby
    private(set) var seatsByPeer: [UUID: Int] = [:]
    private(set) var isStarted = false
    let contentVersion: Int

    init(name: String, hostPlays: Bool, playerName: String, contentVersion: Int) {
        let player = GamePlayer(id: 1, name: RoomLobby.displayName(playerName, fallback: "Player 1"), token: 1)
        lobby = RoomLobby(name: name, hostSeat: hostPlays ? 1 : nil, players: hostPlays ? [player] : [])
        self.contentVersion = contentVersion
    }

    mutating func join(_ request: JoinRequest, peer: UUID) throws -> Int {
        guard request.protocolVersion == RoomProtocol.version, request.contentVersion == contentVersion else { throw RoomJoinError.version }
        guard !isStarted else { throw RoomJoinError.started }
        let occupied = Set(lobby.players.map(\.id))
        guard let seat = (1...RuleSet.maximumPlayers).first(where: { !occupied.contains($0) }),
              let token = lobby.availableTokens(for: nil).first else { throw RoomJoinError.full }
        let name = RoomLobby.displayName(request.playerName, fallback: "Player \(seat)")
        seatsByPeer[peer] = seat
        lobby.players.append(GamePlayer(id: seat, name: name, token: token))
        return seat
    }

    mutating func leave(_ peer: UUID) -> Bool {
        guard let seat = seatsByPeer.removeValue(forKey: peer) else { return false }
        if !isStarted { lobby.players.removeAll { $0.id == seat } }
        return true
    }

    mutating func start() throws {
        try SetupRules.validate(lobby.players)
        isStarted = true
    }
}
