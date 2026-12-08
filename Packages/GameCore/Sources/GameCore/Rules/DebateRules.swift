public enum DebateRules {
    public static func opponent(for seat: Int, in players: [GamePlayer], on board: GameBoard) -> Int? {
        guard let index = players.firstIndex(where: { $0.id == seat }) else { return nil }
        let position = players[index].position
        guard position > 0, position < board.finish else { return nil }
        for offset in 1..<players.count {
            let candidate = players[(index + offset) % players.count]
            if candidate.position == position { return candidate.id }
        }
        return nil
    }

    static func finish(_ result: VoteResult, game: inout GameState) throws {
        guard let pair = game.table.debate, let card = game.table.currentCard else {
            throw GameRuleError.wrongPhase
        }

        let winner: Int?
        switch result {
        case .first: winner = pair.first
        case .second: winner = pair.second
        case .tie: winner = nil
        }
        if let winner {
            let movement = try MovementRules.move(winner, steps: RuleSet.debateReward, table: &game.table)
            game.table.events.append(.debate(card: card, winner: winner, from: movement.from, to: movement.to))
        } else {
            game.table.events.append(.debate(card: card, winner: nil, from: nil, to: nil))
        }
        TurnRules.end(&game)
    }
}
