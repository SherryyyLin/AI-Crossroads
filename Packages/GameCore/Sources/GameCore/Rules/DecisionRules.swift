public enum VoteResult: Equatable, Sendable {
    case first, second, tie
}

public enum DecisionRules {
    public static func isValidDraft(_ tally: VoteTally, eligible: Int) -> Bool {
        guard eligible > 0, (0...eligible).contains(tally.second) else { return false }
        return (0...(eligible - tally.second)).contains(tally.first)
    }

    public static func result(_ tally: VoteTally, eligible: Int) throws -> VoteResult {
        guard isValidDraft(tally, eligible: eligible),
              tally.first == eligible - tally.second else { throw GameRuleError.invalidTally }
        if tally.first == tally.second { return .tie }
        return tally.first > tally.second ? .first : .second
    }

    static func openVote(_ purpose: VotePurpose, game: inout GameState) {
        // A debate and a challenge both have two players arguing; everyone else votes.
        let arguing = purpose == .debate || (purpose == .challenge && game.table.challenger != nil)
        let eligible = game.table.players.count - (arguing ? 2 : 0)
        game.table.vote = VoteRound(purpose: purpose, eligible: eligible)
        game.table.phase = .vote
        game.voteDraft = VoteTally()
    }

    static func confirm(_ judgment: Judgment?, game: inout GameState) throws {
        guard game.table.currentCard != nil else { throw GameRuleError.wrongPhase }
        if let judgment {
            game.table.judgment = judgment
            game.table.phase = .challenge
        } else {
            try finalizeJudgment(nil, game: &game)
        }
    }

    /// A player who disagrees with the judgment challenges it. The player who drew the card and the
    /// challenger argue opposite outcomes, then everyone else votes.
    static func challenge(_ alternative: Judgment, by challenger: Int, game: inout GameState) throws {
        guard let original = game.table.judgment, alternative == original.opposite,
              challenger != game.table.currentSeat,
              game.table.players.contains(where: { $0.id == challenger }) else {
            throw GameRuleError.invalidChallenge
        }
        game.table.alternative = alternative
        game.table.challenger = challenger
        openVote(.challenge, game: &game)
    }

    /// Movement follows the dice. The player who drew the card always rolls once, by the winning judgment.
    /// - Challenge **against** the drawer (the card was judged positive): the challenger rolls too —
    ///   the red die forward if the group sided with them, the green die backward if it didn't.
    /// - Challenge **for** the drawer (the card was judged negative): only the drawer rolls.
    /// The challenger rolls first (`.challengeMove`), then the drawer (`.consequence`).
    private static func resolveChallenge(_ result: VoteResult, game: inout GameState) throws {
        guard let card = game.table.currentCard, let original = game.table.judgment else { throw GameRuleError.wrongPhase }
        let accepted = result == .first
        let final = accepted ? game.table.alternative : original
        guard let challenger = game.table.challenger else {
            try finalizeJudgment(final, game: &game)
            return
        }
        game.table.events.append(.challenge(card: card, challenger: challenger, accepted: accepted))
        try finalizeJudgment(final, game: &game)
        if original == .positive {
            game.table.challengerMove = accepted ? .positive : .negative
            game.table.phase = .challengeMove
        } else {
            game.table.challenger = nil
        }
    }

    static func submit(_ tally: VoteTally, game: inout GameState) throws {
        guard var vote = game.table.vote else { throw GameRuleError.wrongPhase }
        let result = try result(tally, eligible: vote.eligible)
        game.table.events.append(.tally(purpose: vote.purpose, count: tally, attempt: vote.attempt))
        game.voteDraft = VoteTally()
        if result == .tie && vote.attempt == 1 {
            vote.attempt = 2
            game.table.vote = vote
            return
        }

        game.table.vote = nil
        switch vote.purpose {
        case .scenario:
            try confirm(result == .tie ? nil : (result == .first ? .positive : .negative), game: &game)
        case .challenge:
            try resolveChallenge(result, game: &game)
        case .debate:
            try DebateRules.finish(result, game: &game)
        }
    }

    static func finalizeJudgment(_ result: Judgment?, game: inout GameState) throws {
        guard let card = game.table.currentCard else { throw GameRuleError.wrongPhase }
        game.table.judgment = result
        game.table.alternative = nil
        game.table.events.append(.judgment(card: card, result: result))
        if result == nil {
            TurnRules.end(&game)
        } else {
            game.table.phase = .consequence
        }
    }
}
