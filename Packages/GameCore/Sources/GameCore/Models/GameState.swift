public struct GameState: Codable, Equatable, Sendable {
    public let ruleVersion: Int
    public let contentVersion: Int
    public internal(set) var table: TableState
    public internal(set) var deck: DeckState
    public var voteDraft: VoteTally

    public init(
        players: [GamePlayer], board: GameBoard, contentVersion: Int,
        cards: [CardReference], parallelOpening: Bool = false, shuffle: DeckShuffle = { $0.shuffled() }
    ) throws {
        try SetupRules.validate(players)
        ruleVersion = RuleSet.version
        self.contentVersion = contentVersion
        table = TableState(board: board, players: players.map {
            GamePlayer(id: $0.id, name: $0.name, token: $0.token)
        }, parallelOpening: parallelOpening)
        deck = try DeckRules.makeDeck(cards, shuffle: shuffle)
        voteDraft = VoteTally()
    }
}
