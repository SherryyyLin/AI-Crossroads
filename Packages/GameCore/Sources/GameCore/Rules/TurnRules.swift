enum TurnRules {
    static func roll(_ dice: [Int], in game: inout GameState, shuffle: DeckShuffle) throws {
        guard let seat = game.table.currentSeat else { throw GameRuleError.wrongPhase }
        let isConsequence = game.table.phase == .consequence
        let total = try MovementRules.total(dice, count: isConsequence ? 1 : 2)
        let judgment = isConsequence ? game.table.judgment : nil
        if isConsequence && judgment == nil { throw GameRuleError.wrongPhase }

        let movement = try MovementRules.move(seat, steps: judgment == .negative ? -total : total, table: &game.table)
        game.table.events.append(.movement(seat: seat, from: movement.from, to: movement.to, dice: dice, judgment: judgment))
        if game.table.phase == .finished {
            end(&game)
            return
        }

        if let opponent = DebateRules.opponent(for: seat, in: game.table.players, on: game.table.board) {
            if let card = try DeckRules.draw(from: &game.deck, kind: .makeACase, shuffle: shuffle) {
                discardCurrent(&game)
                game.table.debate = DebatePair(first: seat, second: opponent)
                reveal(card, seat: seat, table: &game.table)
                game.table.phase = .debateStatements
            } else {
                game.table.noDebateCard = true
                end(&game)
            }
        } else if isConsequence {
            end(&game)
        } else if let card = try DeckRules.draw(from: &game.deck, shuffle: shuffle) {
            reveal(card, seat: seat, table: &game.table)
            game.table.phase = card.kind.discussionPhase
        } else {
            throw GameRuleError.invalidDeck
        }
    }

    /// The challenger's single die after a challenge against the player who drew the card:
    /// red and forward if they won, green and backward if they lost. Then the drawer rolls.
    static func challengerRoll(_ dice: [Int], in game: inout GameState) throws {
        guard let seat = game.table.challenger, let direction = game.table.challengerMove else { throw GameRuleError.wrongPhase }
        let total = try MovementRules.total(dice, count: 1)
        let movement = try MovementRules.move(seat, steps: direction == .negative ? -total : total, table: &game.table)
        game.table.events.append(.movement(seat: seat, from: movement.from, to: movement.to, dice: dice, judgment: direction))
        game.table.challenger = nil
        game.table.challengerMove = nil
        if game.table.phase == .finished {
            end(&game)
        } else {
            game.table.phase = .consequence
        }
    }

    static func end(_ game: inout GameState) {
        discardCurrent(&game)
        game.table.vote = nil
        game.table.debate = nil
        game.table.challenger = nil
        game.table.challengerMove = nil
        game.voteDraft = VoteTally()
        if game.table.phase != .finished { game.table.phase = .handoff }
    }

    static func advance(_ table: inout TableState) throws {
        guard let current = table.currentSeat, let next = SetupRules.nextSeat(after: current, in: table) else {
            throw GameRuleError.wrongPhase
        }
        table.currentSeat = next
        table.noDebateCard = false
        table.judgment = nil
        table.alternative = nil
        table.challenger = nil
        table.challengerMove = nil
        table.phase = .roll
    }

    private static func reveal(_ card: CardReference, seat: Int, table: inout TableState) {
        table.currentCard = card
        table.events.append(.card(seat: seat, card: card))
    }

    private static func discardCurrent(_ game: inout GameState) {
        guard let card = game.table.currentCard else { return }
        DeckRules.discard(card, into: &game.deck)
        game.table.currentCard = nil
    }
}
