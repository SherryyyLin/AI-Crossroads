public enum Judgment: String, Codable, Equatable, Sendable {
    case positive, negative

    public var opposite: Judgment { return self == .positive ? .negative : .positive }
}

public enum VotePurpose: String, Codable, Equatable, Sendable {
    case scenario, challenge, debate
}

public struct VoteRound: Codable, Equatable, Sendable {
    public let purpose: VotePurpose
    public let eligible: Int
    public internal(set) var attempt = 1

    public init(purpose: VotePurpose, eligible: Int) {
        self.purpose = purpose
        self.eligible = eligible
    }
}

public struct VoteTally: Codable, Equatable, Sendable {
    public var first: Int
    public var second: Int

    public init(first: Int = 0, second: Int = 0) {
        self.first = first
        self.second = second
    }
}
