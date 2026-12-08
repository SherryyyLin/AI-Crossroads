public struct DeckState: Codable, Equatable, Sendable {
    public internal(set) var upcoming: [CardReference]
    public internal(set) var discarded: [CardReference] = []
}
