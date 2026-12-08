import Foundation
import GameCore

struct CardCopy: Decodable {
    let id: String
    let kind: CardKind
    let english: String

    var reference: CardReference { return CardReference(id: id, kind: kind) }
}

struct BoardPoint: Decodable {
    let horizontal: Double
    let vertical: Double

    init(from decoder: any Decoder) throws {
        var values = try decoder.unkeyedContainer()
        horizontal = try values.decode(Double.self)
        vertical = try values.decode(Double.self)
        guard values.isAtEnd else {
            throw DecodingError.dataCorruptedError(in: values, debugDescription: "Expected a two-coordinate board point")
        }
    }
}

struct BoardLayout: Decodable {
    let id: GameBoard
    let image: String
    let width: Double
    let height: Double
    let anchors: [BoardPoint]

    var aspectRatio: Double { return width / height }
}
