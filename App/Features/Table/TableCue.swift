import SwiftUI
import GameCore

struct TableCue: Identifiable {
    enum Content: Equatable {
        case dice(TableDiceRoll)
        case card(CardReference)
        case order([GamePlayer], tiebreak: [Int: Int], topScore: Int?)
        case actor(Actor)
        case winner(GamePlayer, standings: [GamePlayer], finish: Int)

        fileprivate var delaysTableUpdate: Bool {
            switch self {
            case .dice, .order: true
            case .card, .actor, .winner: false
            }
        }
    }

    struct Actor: Equatable {
        let name: String
        let token: Int?
        let phase: GamePhase

        init?(table: TableState, hostSeat: Int?) {
            guard table.openingRanking != nil, table.phase != .openingRoll else { return nil }
            phase = table.phase
            if let player = table.player(table.actionSeat) {
                name = player.displayName
                token = player.token
            } else {
                switch phase {
                case .consensus, .challenge, .debateStatements, .vote:
                    // A host without a seat is the teacher's class display.
                    name = table.player(hostSeat)?.displayName ?? "Teacher"
                    token = table.player(hostSeat)?.token
                default: return nil
                }
            }
        }
    }

    let id = UUID()
    let content: Content

    static func updates(from previous: TableState?, to table: TableState, mySeat: Int?, hostSeat: Int?) -> [Content] {
        var cues: [Content] = []
        let previousCount = min(previous?.events.count ?? table.events.count, table.events.count)
        for index in previousCount..<table.events.count {
            let event = table.events[index]
            if case let .opening(seat, _) = event, table.openingRanking != nil, mySeat != seat { continue }
            if let roll = TableDiceRoll(id: index, event: event, table: table) {
                cues.append(.dice(roll))
            } else if case let .card(_, reference) = event {
                cues.append(.card(reference))
            }
        }
        if let ranking = table.openingRanking, let order = ranking.order, previous?.openingRanking?.order != order {
            cues.append(.order(order.compactMap { table.player($0) }, tiebreak: ranking.lastTiebreak,
                               topScore: order.first.flatMap { table.openingScores[$0] }))
        } else if table.openingRanking == nil, previous?.phase == .openingRoll, table.phase == .roll,
                  let first = table.players.firstIndex(where: { $0.id == table.currentSeat }) {
            let order = table.players[first...] + table.players[..<first]
            cues.append(.order(Array(order), tiebreak: [:], topScore: table.currentSeat.flatMap { table.openingScores[$0] }))
        }
        if let actor = Actor(table: table, hostSeat: hostSeat), actor != previous.flatMap({ Actor(table: $0, hostSeat: hostSeat) }) {
            cues.append(.actor(actor))
        }
        // Only when the game ends during play (not when a finished save is reopened).
        if let previous, previous.phase != .finished, table.phase == .finished, let winner = table.player(table.winner) {
            cues.append(.winner(winner, standings: table.players.sorted { $0.position > $1.position },
                                finish: table.board.finish))
        }
        return cues
    }
}

struct TablePresentation {
    private struct Update {
        let table: TableState
        var cues: [TableCue]
    }

    private(set) var displayedTable: TableState?
    private var pending: [Update] = []

    init(table: TableState? = nil) {
        displayedTable = table
    }

    var cue: TableCue? { return pending.first?.cues.first }

    var revealingCardID: String? {
        guard let table = displayedTable, let reference = table.currentCard,
              let update = pending.first, update.table.revision == table.revision else { return nil }
        return update.cues.contains { $0.content == .card(reference) } ? reference.id : nil
    }

    mutating func enqueue(_ table: TableState, cues: [TableCue.Content]) {
        pending.append(Update(table: table, cues: cues.map { TableCue(content: $0) }))
        advance()
    }

    mutating func finish(_ id: TableCue.ID) {
        guard cue?.id == id else { return }
        pending[0].cues.removeFirst()
        advance()
    }

    private mutating func advance() {
        while let update = pending.first {
            guard !update.cues.contains(where: { $0.content.delaysTableUpdate }) else { return }
            displayedTable = update.table
            guard update.cues.isEmpty else { return }
            pending.removeFirst()
        }
    }
}

struct TableCueView: View {
    let content: TableCue.Content
    let cardLocation: TableCardLocation?
    /// This device's seat in a room (nil on a shared device).
    var viewerSeat: Int? = nil
    /// True when one device is shared by the whole table.
    var sharedDevice = false
    let onFinish: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOverEnabled
    @State private var actorVisible = false

    var body: some View {
        Group {
            switch content {
            case .dice(let roll):
                DiceRollFeedback(roll: roll, onFinish: onFinish)
            case .card(let reference):
                if !reduceMotion, !voiceOverEnabled,
                   let front = ScenarioCardArtwork.image(for: reference.id), let back = ScenarioCardArtwork.back(for: reference.kind) {
                    CardRevealView(front: front, back: back, tableFrame: landing(for: reference.id), onFinish: onFinish)
                } else {
                    Color.clear.task { onFinish() }
                }
            case .order(let players, let tiebreak, let topScore):
                OpeningOrderView(players: players, tiebreak: tiebreak, topScore: topScore,
                                 viewerSeat: viewerSeat, sharedDevice: sharedDevice, onContinue: onFinish)
            case .winner(let winner, let standings, let finish):
                WinnerCelebrationView(winner: winner, standings: standings, finish: finish,
                                      viewer: sharedDevice ? .sharedDevice : (viewerSeat == winner.id ? .winner : .otherPlayer),
                                      onContinue: onFinish)
            case .actor(let actor):
                VStack(spacing: 12) {
                    if let token = actor.token { TokenBadge(token: token, diameter: 64) }
                    Text(actor.name).font(.boardDisplay(44, relativeTo: .largeTitle))
                    Text(actor.phase.title).foregroundStyle(GameTheme.secondaryText)
                }
                .multilineTextAlignment(.center)
                .padding(24)
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("room-acting-player")
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(GameTheme.paper.ignoresSafeArea())
                .opacity(reduceMotion || actorVisible ? 1 : 0)
                .task {
                    if voiceOverEnabled { AccessibilityNotification.Announcement("\(actor.name). \(actor.phase.title)").post() }
                    do {
                        if reduceMotion {
                            try await Task.sleep(for: .milliseconds(950))
                        } else {
                            withAnimation(.easeOut(duration: 0.16)) { actorVisible = true }
                            try await Task.sleep(for: .milliseconds(790))
                            withAnimation(.easeIn(duration: 0.16)) { actorVisible = false }
                            try await Task.sleep(for: .milliseconds(160))
                        }
                        onFinish()
                    } catch {
                        print("😡 ERROR: \(error.localizedDescription) showing whose turn it is")
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background {
            switch content {
            case .order: GameTheme.paper.ignoresSafeArea()
            case .dice, .card, .actor, .winner: EmptyView()
            }
        }
    }

    private func landing(for id: String) -> CGRect? {
        guard let cardLocation, cardLocation.id == id, !cardLocation.frame.isEmpty else { return nil }
        return cardLocation.frame
    }
}

private struct TableCueActiveKey: EnvironmentKey {
    static let defaultValue = false
}

extension EnvironmentValues {
    var tableCueActive: Bool {
        get { self[TableCueActiveKey.self] }
        set { self[TableCueActiveKey.self] = newValue }
    }
}
