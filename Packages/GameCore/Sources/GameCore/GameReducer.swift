public enum GameReducer {
    public static func perform(
        _ action: GameAction, in game: inout GameState, shuffle: DeckShuffle = { $0.shuffled() }
    ) throws {
        var next = game
        switch (next.table.phase, action) {
        case (.openingRoll, .roll(let dice)):
            try SetupRules.openingRoll(dice, table: &next.table)
        case (.openingRoll, .openingRoll(let seat, let dice)):
            try SetupRules.parallelOpeningRoll(dice, seat: seat, table: &next.table)
        case (.challengeMove, .roll(let dice)):
            try TurnRules.challengerRoll(dice, in: &next)
        case (.roll, .roll(let dice)), (.consequence, .roll(let dice)):
            try TurnRules.roll(dice, in: &next, shuffle: shuffle)
        case (.reading, .confirmReading):
            guard let card = next.table.currentCard else { throw GameRuleError.wrongPhase }
            next.table.phase = card.kind.discussionPhase
        case (.consensus, .resolveConsensus(let judgment)):
            try DecisionRules.confirm(judgment, game: &next)
        case (.caseStatement, .confirmCase):
            DecisionRules.openVote(.scenario, game: &next)
        case (.challenge, .keepJudgment):
            try DecisionRules.finalizeJudgment(next.table.judgment, game: &next)
        case (.challenge, .challenge(let alternative, let challenger)):
            try DecisionRules.challenge(alternative, by: challenger, game: &next)
        case (.debateStatements, .confirmDebate):
            DecisionRules.openVote(.debate, game: &next)
        case (.vote, .submitVotes(let tally)):
            try DecisionRules.submit(tally, game: &next)
        case (.handoff, .nextTurn):
            try TurnRules.advance(&next.table)
        default:
            throw GameRuleError.wrongPhase
        }
        next.table.revision += 1
        game = next
    }
}
