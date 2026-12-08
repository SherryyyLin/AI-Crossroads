public typealias DeckShuffle = ([CardReference]) -> [CardReference]

public enum DeckRules {
    public static func makeDeck(_ cards: [CardReference], shuffle: DeckShuffle) throws -> DeckState {
        guard !cards.isEmpty, Set(cards.map(\.id)).count == cards.count else {
            throw GameRuleError.invalidDeck
        }
        return DeckState(upcoming: try shuffled(cards, using: shuffle))
    }

    public static func draw(
        from deck: inout DeckState, kind: CardKind? = nil, shuffle: DeckShuffle
    ) throws -> CardReference? {
        if let kind {
            if !deck.upcoming.contains(where: { $0.kind == kind }) {
                let eligible = deck.discarded.filter { $0.kind == kind }
                deck.upcoming += try shuffled(eligible, using: shuffle)
                deck.discarded.removeAll { $0.kind == kind }
            }
            guard let index = deck.upcoming.firstIndex(where: { $0.kind == kind }) else { return nil }
            return deck.upcoming.remove(at: index)
        }

        if deck.upcoming.isEmpty {
            deck.upcoming = try shuffled(deck.discarded, using: shuffle)
            deck.discarded.removeAll()
        }
        return deck.upcoming.isEmpty ? nil : deck.upcoming.removeFirst()
    }

    public static func discard(_ card: CardReference, into deck: inout DeckState) {
        guard !deck.discarded.contains(card), !deck.upcoming.contains(card) else { return }
        deck.discarded.append(card)
    }

    private static func shuffled(_ cards: [CardReference], using shuffle: DeckShuffle) throws -> [CardReference] {
        guard cards.count > 1 else { return cards }
        let result = shuffle(cards)
        guard result.count == cards.count, Set(result) == Set(cards) else { throw GameRuleError.invalidDeck }
        return result
    }
}
