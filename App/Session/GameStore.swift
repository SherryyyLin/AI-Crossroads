import Combine
import Foundation
import GameCore

@MainActor
final class GameStore: ObservableObject {
    enum Route: Hashable { case home, localSetup, hostSetup, join, lobby, table }
    enum Role { case idle, local, host, guest }

    @Published private(set) var navigationPath: [Route] = []
    @Published var role: Role = .idle
    @Published var lobby: RoomLobby?
    @Published var table: TableState?
    @Published var nearby: [NearbyRoom] = []
    @Published var roomSearchID: UUID?
    @Published var roomDiscoveryIssue: RoomDiscoveryIssue?
    @Published var mySeat: Int?
    @Published var connecting = false
    @Published var roomFailed = false
    @Published var notice: String?
    @Published var saveIssue = false
    @Published var voteDraft = VoteTally()
    @Published var hasLocalSave: Bool
    @Published var submittedOpeningRound: Int?

    let catalog: ContentCatalog?
    let saves: LocalSaveStore
    let random: RandomInputs
    let transport: LANTransport
    var game: GameState?
    var hostRoom: HostRoom?
    var hostLink: UUID?
    var joiningName = ""

    init(catalog: ContentCatalog?, saves: LocalSaveStore = .standard(), random: RandomInputs = RandomInputs()) {
        self.catalog = catalog
        self.saves = saves
        self.random = random
        self.transport = LANTransport()
        hasLocalSave = saves.exists
        transport.onEvent = { [weak self] event in self?.handle(event) }
    }

    var isHost: Bool { return role == .host || role == .local }

    var route: Route {
        get { navigationPath.last ?? .home }
        set {
            guard newValue != route else { return }
            switch newValue {
            case .home: navigationPath = []
            case .localSetup, .hostSetup, .join: navigationPath = [newValue]
            case .lobby, .table: navigationPath.append(newValue)
            }
        }
    }

    func updateNavigationPath(_ path: [Route]) {
        let destination = path.last ?? .home
        guard destination != route, route != .table else { return }
        switch destination {
        case .home: goHome()
        case .localSetup, .hostSetup:
            if route == .lobby { resetSession() }
            route = destination
        case .join: browseRooms()
        case .lobby, .table: break
        }
    }

    func canAct(for table: TableState) -> Bool {
        guard !roomFailed else { return false }
        if let round = table.parallelOpeningRound {
            return submittedOpeningRound != round && mySeat.map { table.openingPending.contains($0) } == true
        }
        guard let seat = table.actionSeat else { return false }
        return role == .local || mySeat == seat
    }

    func goHome() {
        route = .home
        resetSession()
    }

    func resetSession() {
        role = .idle
        transport.stop()
        hostLink = nil
        hostRoom = nil
        lobby = nil
        game = nil
        table = nil
        nearby = []
        roomSearchID = nil
        roomDiscoveryIssue = nil
        mySeat = nil
        connecting = false
        roomFailed = false
        notice = nil
        saveIssue = false
        voteDraft = VoteTally()
        submittedOpeningRound = nil
        hasLocalSave = saves.exists
    }

    func explain(_ error: any Error) {
        if let rule = error as? GameRuleError { notice = rule.message }
        else if let content = error as? ContentError { notice = content.rawValue }
        else if let save = error as? LocalSaveError { notice = save.rawValue }
        else { notice = "That action couldn’t be completed. Please try again." }
    }
}
