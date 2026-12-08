import Foundation
import GameCore

enum RoomProtocol {
    static let version = 5   // 5: challenges record the challenger; the challenger rolls after a challenge against the drawer
    static let serviceType = "_aicrossroads._tcp"
}

struct JoinRequest: Codable {
    let protocolVersion: Int
    let contentVersion: Int
    let playerName: String
}

enum PlayerCommand: String, Codable {
    case roll, confirmCase, nextTurn
}

struct PlayerRequest: Codable {
    let revision: Int
    let command: PlayerCommand
    var openingRound: Int? = nil
}

enum ClientMessage: Codable {
    case join(JoinRequest)
    case token(Int)
    case action(PlayerRequest)
}

enum HostMessage: Codable {
    case joined(seat: Int, lobby: RoomLobby)
    case lobby(RoomLobby)
    case table(TableState)
    case rejected(String)
}
