import GameCore

extension GameBoard {
    var title: String { return self == .short ? "Short Board · 27 spaces" : "Long Board · 68 spaces" }
}

extension CardKind {
    var title: String { return self == .consensus ? "Consensus Card" : "Make-a-Case Card" }
}

extension Judgment {
    var title: String { return self == .positive ? "Positive" : "Negative" }
    var movementPrompt: String { return self == .positive ? "Roll Red Dice (Forward)" : "Roll Green Dice (Backward)" }
}

extension GamePhase {
    var title: String {
        switch self {
        case .openingRoll: return "Decide Who Goes First"
        case .roll: return "Roll and Move"
        case .reading: return "Read the Scenario"
        case .consensus: return "Reach Consensus"
        case .caseStatement: return "Make a Case"
        case .challenge: return "Challenge the Judgment"
        case .consequence: return "Consequence Move"
        case .challengeMove: return "Challenge Move"
        case .debateStatements: return "Debate Space"
        case .vote: return "Group Vote"
        case .handoff: return "Next Player"
        case .finished: return "Game Over"
        }
    }
}

extension GamePlayer {
    /// On one device, players without a nickname are stored as their seat number; show "Player 2", not "2".
    /// Older saves stored nicknames as "2·Qiao"; show just "Qiao".
    var displayName: String {
        if name == String(id) { return "Player \(id)" }
        let seatPrefix = "\(id)·"
        return name.hasPrefix(seatPrefix) ? String(name.dropFirst(seatPrefix.count)) : name
    }
}
