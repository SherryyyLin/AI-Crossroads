import GameCore

struct RandomInputs {
    var dice: (Int) -> [Int] = { count in (0..<count).map { _ in Int.random(in: 1...6) } }
    var shuffle: DeckShuffle = { $0.shuffled() }
}
