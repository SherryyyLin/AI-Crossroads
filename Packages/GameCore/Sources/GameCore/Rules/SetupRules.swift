public enum SetupRules {
    public static func validate(_ players: [GamePlayer]) throws {
        let range = 1...RuleSet.maximumPlayers
        guard (RuleSet.minimumPlayers...RuleSet.maximumPlayers).contains(players.count),
              Set(players.map(\.id)).count == players.count,
              Set(players.map(\.token)).count == players.count,
              players.allSatisfy({ range.contains($0.id) && range.contains($0.token) && !$0.name.isEmpty }) else {
            throw GameRuleError.invalidPlayers
        }
    }

    static func openingRoll(_ dice: [Int], table: inout TableState) throws {
        guard table.openingRanking == nil, !table.openingPending.isEmpty else { throw GameRuleError.wrongPhase }
        try recordOpeningRoll(dice, pendingIndex: 0, table: &table)
        guard table.openingPending.isEmpty, let highest = table.openingScores.values.max() else { return }

        let best = table.players.map(\.id).filter { table.openingScores[$0] == highest }
        if best.count == 1 {
            table.currentSeat = best[0]
            table.phase = .roll
        } else {
            table.openingPending = best
            table.openingScores = [:]
            table.openingAttempt += 1
        }
    }

    static func parallelOpeningRoll(_ dice: [Int], seat: Int, table: inout TableState) throws {
        guard var ranking = table.openingRanking, let pendingIndex = table.openingPending.firstIndex(of: seat) else {
            throw GameRuleError.wrongPhase
        }
        try recordOpeningRoll(dice, pendingIndex: pendingIndex, table: &table)
        guard table.openingPending.isEmpty else { return }

        let scores = table.openingScores
        ranking.groups = ranking.groups.flatMap { group in
            guard group.count > 1 else { return [group] }
            let byScore = Dictionary(grouping: group) { scores[$0, default: 0] }
            return byScore.keys.sorted(by: >).compactMap { byScore[$0] }
        }
        if table.openingAttempt > 1 { ranking.lastTiebreak = scores }
        table.openingRanking = ranking
        if let first = ranking.order?.first {
            table.currentSeat = first
            table.phase = .roll
        } else {
            table.openingPending = ranking.tiedSeats
            table.openingScores = [:]
            table.openingAttempt += 1
        }
    }

    private static func recordOpeningRoll(_ dice: [Int], pendingIndex: Int, table: inout TableState) throws {
        let score = try MovementRules.total(dice, count: 2)
        let seat = table.openingPending.remove(at: pendingIndex)
        table.openingScores[seat] = score
        table.events.append(.opening(seat: seat, dice: dice))
    }

    static func nextSeat(after seat: Int, in table: TableState) -> Int? {
        let order = table.openingRanking?.order ?? table.players.map(\.id)
        guard let index = order.firstIndex(of: seat) else { return nil }
        return order[(index + 1) % order.count]
    }
}
