import Foundation
import GameCore

struct RoomLobby: Codable, Equatable {
    let name: String
    let hostSeat: Int?
    var board: GameBoard = .short
    var players: [GamePlayer]

    var canStart: Bool { return players.count >= RuleSet.minimumPlayers }

    func availableTokens(for seat: Int?) -> [Int] {
        let reserved = Set(players.filter { $0.id != seat }.map(\.token))
        return (1...RuleSet.maximumPlayers).filter { !reserved.contains($0) }
    }

    mutating func setToken(_ token: Int, for seat: Int) -> Bool {
        guard availableTokens(for: seat).contains(token),
              let index = players.firstIndex(where: { $0.id == seat }) else { return false }
        let player = players[index]
        players[index] = GamePlayer(id: player.id, name: player.name, token: token)
        return true
    }

    static func displayName(_ value: String, fallback: String) -> String {
        let text = String(value.trimmingCharacters(in: .whitespacesAndNewlines).prefix(24))
        return text.isEmpty ? fallback : text
    }
}
