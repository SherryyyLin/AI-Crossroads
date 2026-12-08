public struct GamePlayer: Codable, Equatable, Identifiable, Sendable {
    public let id: Int
    public let name: String
    public let token: Int
    public internal(set) var position: Int

    public init(id: Int, name: String, token: Int, position: Int = 0) {
        self.id = id
        self.name = name
        self.token = token
        self.position = position
    }
}
