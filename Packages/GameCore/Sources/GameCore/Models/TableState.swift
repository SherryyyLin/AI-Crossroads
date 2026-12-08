public enum GamePhase: String, Codable, Equatable, Sendable {
    case openingRoll, roll, reading, consensus, caseStatement, challenge, consequence
    /// After a challenge against the player who drew the card: the challenger rolls one die (red forward if they won, green backward if they lost).
    case challengeMove
    case debateStatements, vote, handoff, finished
}

public struct DebatePair: Codable, Equatable, Sendable {
    public let first: Int
    public let second: Int
}

public enum TableEvent: Codable, Equatable, Sendable {
    case opening(seat: Int, dice: [Int])
    case movement(seat: Int, from: Int, to: Int, dice: [Int], judgment: Judgment?)
    case card(seat: Int, card: CardReference)
    case tally(purpose: VotePurpose, count: VoteTally, attempt: Int)
    case judgment(card: CardReference, result: Judgment?)
    case debate(card: CardReference, winner: Int?, from: Int?, to: Int?)
    /// Result of a challenge: `accepted` means the group sided with the challenger and the judgment flipped.
    case challenge(card: CardReference, challenger: Int, accepted: Bool)
}

public struct OpeningRanking: Codable, Equatable, Sendable {
    public internal(set) var groups: [[Int]]
    public internal(set) var lastTiebreak: [Int: Int] = [:]

    public var tiedSeats: [Int] { return groups.filter { $0.count > 1 }.flatMap { $0 } }
    public var order: [Int]? { return tiedSeats.isEmpty ? groups.flatMap { $0 } : nil }
}

public struct TableState: Codable, Equatable, Sendable {
    public let board: GameBoard
    public internal(set) var players: [GamePlayer]
    public internal(set) var phase: GamePhase = .openingRoll
    public internal(set) var revision = 0
    public internal(set) var currentSeat: Int?
    public internal(set) var openingPending: [Int]
    public internal(set) var openingScores: [Int: Int] = [:]
    public internal(set) var openingAttempt = 1
    public internal(set) var openingRanking: OpeningRanking?
    public internal(set) var currentCard: CardReference?
    public internal(set) var judgment: Judgment?
    public internal(set) var alternative: Judgment?
    /// The player challenging the current judgment, while a challenge is open.
    public internal(set) var challenger: Int?
    /// Which die the challenger rolls in `.challengeMove`: positive = red, forward; negative = green, backward.
    public internal(set) var challengerMove: Judgment?
    public internal(set) var debate: DebatePair?
    public internal(set) var vote: VoteRound?
    public internal(set) var winner: Int?
    public internal(set) var noDebateCard = false
    public internal(set) var events: [TableEvent] = []

    init(board: GameBoard, players: [GamePlayer], parallelOpening: Bool) {
        self.board = board
        self.players = players
        openingPending = players.map(\.id)
        if parallelOpening { openingRanking = OpeningRanking(groups: [openingPending]) }
    }

    public var parallelOpeningRound: Int? {
        return phase == .openingRoll && openingRanking != nil ? openingAttempt : nil
    }

    public var revealedCards: [CardReference] {
        var seenIDs: Set<String> = []
        return events.compactMap { event in
            guard case let .card(_, card) = event, seenIDs.insert(card.id).inserted else { return nil }
            return card
        }
    }

    public var actionSeat: Int? {
        switch phase {
        case .openingRoll: return openingRanking == nil ? openingPending.first : nil
        case .roll, .reading, .caseStatement, .consequence, .handoff: return currentSeat
        case .challengeMove: return challenger
        default: return nil
        }
    }

    public func player(_ id: Int?) -> GamePlayer? {
        return players.first { $0.id == id }
    }
}
