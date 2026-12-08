import GameCore

enum TableEventLabel {
    static func describe(_ event: TableEvent, table: TableState) -> String {
        switch event {
        case .opening(let seat, let dice):
            return "\(name(seat, table)) rolled \(diceText(dice))."
        case .movement(let seat, let from, let to, let dice, let judgment):
            let direction = judgment == .negative ? "backward" : "forward"
            return "\(name(seat, table)) rolled \(diceText(dice)) and moved \(direction) from space \(from) to \(to)."
        case .card(let seat, let card):
            return "\(name(seat, table)) revealed \(card.kind.title) \(card.id)."
        case .tally(let purpose, let count, let attempt):
            let label: String
            switch purpose {
            case .scenario: label = "positive / negative"
            case .challenge: label = "challenger / original judgment"
            case .debate: label = "first / second debater"
            }
            return "Vote \(attempt) (\(label)): \(count.first)–\(count.second)."
        case .judgment(let card, let result):
            return "\(card.id): \(result?.title ?? "No judgment")."
        case .debate(let card, let winner, let from, let to):
            if let winner, let from, let to { return "\(card.id): \(name(winner, table)) won the debate and moved from space \(from) to \(to)." }
            return "\(card.id): The debate ended in a tie. No one advances."
        case .challenge(let card, let challenger, let accepted):
            return accepted
                ? "\(card.id): \(name(challenger, table))’s challenge was accepted."
                : "\(card.id): \(name(challenger, table))’s challenge was not accepted."
        }
    }

    private static func name(_ seat: Int, _ table: TableState) -> String {
        return table.player(seat)?.displayName ?? "Player \(seat)"
    }

    private static func diceText(_ values: [Int]) -> String {
        return values.map { String($0) }.joined(separator: " + ")
    }
}
