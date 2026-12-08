public enum GameBoard: String, Codable, CaseIterable, Sendable {
    case short, long

    public var finish: Int { return self == .short ? 27 : 68 }
}

public enum CardKind: String, Codable, Sendable {
    case consensus, makeACase

    var discussionPhase: GamePhase { return self == .consensus ? .consensus : .caseStatement }
}

public struct CardReference: Codable, Equatable, Hashable, Sendable {
    public let id: String
    public let kind: CardKind

    public init(id: String, kind: CardKind) {
        self.id = id
        self.kind = kind
    }
}
