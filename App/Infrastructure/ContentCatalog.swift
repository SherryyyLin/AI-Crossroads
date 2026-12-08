import Foundation
import GameCore

enum ContentError: String, Error {
    case missingFile = "Game resources are missing. Please reinstall the app."
}

struct ContentCatalog {
    let version: Int
    let references: [CardReference]
    let cards: [String: CardCopy]
    let boards: [GameBoard: BoardLayout]

    init(bundle: Bundle) throws {
        guard let cardURL = bundle.url(forResource: "cards", withExtension: "json"),
              let boardURL = bundle.url(forResource: "boards", withExtension: "json") else {
            throw ContentError.missingFile
        }
        let decoder = JSONDecoder()
        let cardFile = try decoder.decode(CardFile.self, from: Data(contentsOf: cardURL))
        let boardList = try decoder.decode([BoardLayout].self, from: Data(contentsOf: boardURL))
        version = cardFile.version
        references = cardFile.cards.map(\.reference)
        cards = Dictionary(uniqueKeysWithValues: cardFile.cards.map { ($0.id, $0) })
        boards = Dictionary(uniqueKeysWithValues: boardList.map { ($0.id, $0) })
    }

    private struct CardFile: Decodable {
        let version: Int
        let cards: [CardCopy]
    }
}
