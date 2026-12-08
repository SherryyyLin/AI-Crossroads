public enum MovementRules {
    public static func total(_ dice: [Int], count: Int) throws -> Int {
        guard dice.count == count, dice.allSatisfy({ (1...6).contains($0) }) else {
            throw GameRuleError.invalidDice
        }
        return dice.reduce(0, +)
    }

    public static func landing(from: Int, steps: Int, on board: GameBoard) -> Int {
        return min(board.finish, max(0, from + steps))
    }

    @discardableResult
    static func move(_ seat: Int, steps: Int, table: inout TableState) throws -> (from: Int, to: Int) {
        guard let index = table.players.firstIndex(where: { $0.id == seat }) else {
            throw GameRuleError.invalidPlayers
        }
        let start = table.players[index].position
        let end = landing(from: start, steps: steps, on: table.board)
        table.players[index].position = end
        if end == table.board.finish {
            table.winner = seat
            table.phase = .finished
        }
        return (start, end)
    }
}
