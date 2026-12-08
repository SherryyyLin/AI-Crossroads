import Testing
@testable import GameCore

/// The challenge rule follows the dice:
/// - Against a positive judgment, the winner rolls the red die forward and the loser the green die backward
///   (the challenger rolls first, then the player who drew the card).
/// - For a negative judgment (a challenge in the drawer's favor), only the player who drew the card rolls.
struct ChallengeRulesTests {
    private let players = [
        GamePlayer(id: 1, name: "Qiao", token: 1), GamePlayer(id: 2, name: "Ruiqian", token: 2),
        GamePlayer(id: 3, name: "Sam", token: 3), GamePlayer(id: 4, name: "Alex", token: 4)
    ]
    private let keepOrder: DeckShuffle = { $0 }

    /// Player 1 goes first, moves to space 5, draws a Consensus card, and the group gives `judgment`.
    private func gameAtChallenge(_ judgment: Judgment) throws -> GameState {
        var game = try GameState(players: players, board: .short, contentVersion: 1,
                                 cards: [CardReference(id: "C01", kind: .consensus), CardReference(id: "M01", kind: .makeACase)],
                                 shuffle: keepOrder)
        try GameReducer.perform(.roll([6, 6]), in: &game, shuffle: keepOrder)
        for _ in 0..<3 { try GameReducer.perform(.roll([1, 1]), in: &game, shuffle: keepOrder) }
        try GameReducer.perform(.roll([2, 3]), in: &game, shuffle: keepOrder)
        try GameReducer.perform(.resolveConsensus(judgment), in: &game, shuffle: keepOrder)
        #expect(game.table.phase == .challenge)
        return game
    }

    private func perform(_ action: GameAction, _ game: inout GameState) throws {
        try GameReducer.perform(action, in: &game, shuffle: keepOrder)
    }

    private func position(_ seat: Int, _ game: GameState) -> Int { game.table.player(seat)?.position ?? -1 }

    // Case 1: against a positive judgment, the group sides with the challenger.
    @Test func challengerWinsAgainstDrawer() throws {
        var game = try gameAtChallenge(.positive)
        try perform(.challenge(.negative, by: 2), &game)
        #expect(game.table.vote?.eligible == 2)                 // the two arguing don't vote
        try perform(.submitVotes(VoteTally(first: 2, second: 0)), &game)
        #expect(game.table.phase == .challengeMove)
        #expect(game.table.actionSeat == 2)
        #expect(game.table.challengerMove == .positive)
        try perform(.roll([3]), &game)                         // challenger: red die, forward
        #expect(position(2, game) == 3)
        #expect(game.table.phase == .consequence)
        #expect(game.table.judgment == .negative)
        try perform(.roll([4]), &game)                         // drawer: green die, backward
        #expect(position(1, game) == 1)
    }

    // Case 2: against a positive judgment, the group keeps the original — the challenger failed.
    @Test func challengerLosesAgainstDrawer() throws {
        var game = try gameAtChallenge(.positive)
        game.table.players[1].position = 10
        try perform(.challenge(.negative, by: 2), &game)
        try perform(.submitVotes(VoteTally(first: 0, second: 2)), &game)
        #expect(game.table.phase == .challengeMove)
        #expect(game.table.challengerMove == .negative)
        try perform(.roll([3]), &game)                         // challenger: green die, backward
        #expect(position(2, game) == 7)
        try perform(.roll([4]), &game)                         // drawer: red die, forward
        #expect(position(1, game) == 9)
    }

    // Case 3: challenge in the drawer's favor (negative judgment), group agrees — only the drawer rolls, forward.
    @Test func challengeForDrawerAccepted() throws {
        var game = try gameAtChallenge(.negative)
        try perform(.challenge(.positive, by: 3), &game)
        try perform(.submitVotes(VoteTally(first: 2, second: 0)), &game)
        #expect(game.table.phase == .consequence)              // no challenger roll
        #expect(game.table.judgment == .positive)
        try perform(.roll([4]), &game)
        #expect(position(1, game) == 9)
        #expect(position(3, game) == 0)
    }

    // Case 4: challenge in the drawer's favor, group disagrees — only the drawer rolls, backward.
    @Test func challengeForDrawerRejected() throws {
        var game = try gameAtChallenge(.negative)
        try perform(.challenge(.positive, by: 3), &game)
        try perform(.submitVotes(VoteTally(first: 0, second: 2)), &game)
        #expect(game.table.phase == .consequence)
        #expect(game.table.judgment == .negative)
        try perform(.roll([4]), &game)
        #expect(position(1, game) == 1)
        #expect(position(3, game) == 0)
    }

    @Test func playerWhoDrewTheCardCannotChallenge() throws {
        var game = try gameAtChallenge(.positive)
        #expect(throws: GameRuleError.invalidChallenge) { try perform(.challenge(.negative, by: 1), &game) }
    }

    @Test func secondTieKeepsOriginalJudgment() throws {
        var game = try gameAtChallenge(.positive)
        try perform(.challenge(.negative, by: 4), &game)
        try perform(.submitVotes(VoteTally(first: 1, second: 1)), &game)
        #expect(game.table.vote?.attempt == 2)
        try perform(.submitVotes(VoteTally(first: 1, second: 1)), &game)
        #expect(game.table.judgment == .positive)
        #expect(game.table.challengerMove == .negative)        // the challenge failed
    }

    @Test func challengerReachingFinishWins() throws {
        var game = try gameAtChallenge(.positive)
        game.table.players[1].position = game.table.board.finish - 2
        try perform(.challenge(.negative, by: 2), &game)
        try perform(.submitVotes(VoteTally(first: 2, second: 0)), &game)
        try perform(.roll([5]), &game)
        #expect(game.table.phase == .finished)
        #expect(game.table.winner == 2)
    }
}
