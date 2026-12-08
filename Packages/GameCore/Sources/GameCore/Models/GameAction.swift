public enum GameAction: Equatable, Sendable {
    case roll([Int])
    case openingRoll(seat: Int, dice: [Int])
    case confirmReading
    case resolveConsensus(Judgment?)
    case confirmCase
    case keepJudgment
    /// `by` is the seat of the player who challenges (anyone except the player who drew the card).
    case challenge(Judgment, by: Int)
    case confirmDebate
    case submitVotes(VoteTally)
    case nextTurn
}

public enum GameRuleError: Error, Equatable, Sendable {
    case invalidPlayers, invalidDice, invalidDeck, wrongPhase, invalidTally, invalidChallenge

    public var message: String {
        switch self {
        case .invalidPlayers: return "The game needs \(RuleSet.minimumPlayers)–\(RuleSet.maximumPlayers) players, each with a unique seat and token."
        case .invalidDice: return "The number of dice or the roll result is invalid."
        case .invalidDeck: return "The deck contains missing or duplicate cards."
        case .wrongPhase: return "That action isn’t available at this stage."
        case .invalidTally: return "The total vote count must match the number of eligible voters."
        case .invalidChallenge: return "A challenge must propose the opposite judgment and come from a player other than the one who drew the card."
        }
    }
}
