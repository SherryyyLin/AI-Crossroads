import SwiftUI
import GameCore

struct TableView: View {
    @ObservedObject var store: GameStore
    let table: TableState
    let catalog: ContentCatalog
    let revealingCardID: String?
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.prefersTextFirstLayout) private var prefersTextFirstLayout
    @Environment(\.tableCueActive) private var tableCueActive
    @State private var showsBoard = false
    @State private var showsPublicRecords = false

    var body: some View {
        GeometryReader { frame in
            let wide = frame.size.width >= 760 && !typeSize.isAccessibilitySize
            let docksActions = !prefersTextFirstLayout && frame.size.height >= 400
            let cardWidth = min(214, max(0, frame.size.width - 40), frame.size.height * (docksActions ? 0.46 : 0.35) * ScenarioCardArtwork.aspectRatio)
            HStack(alignment: .top, spacing: 20) {
                actionColumn(showsBoardButton: !wide, docksActions: docksActions, cardWidth: cardWidth)
                    .frame(width: wide ? min(360, frame.size.width * 0.36) : nil)
                if wide {
                    boardPanel
                }
            }
            .frame(maxWidth: wide ? 1500 : 620)
            .padding(.horizontal, 20)
            .frame(maxWidth: .infinity)
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button("Public Game Log", systemImage: "list.bullet.rectangle") { showsPublicRecords = true }
                        .labelStyle(.iconOnly)
                        .accessibilityIdentifier("table-public-records")
                }
            }
        }
        .background(GameTheme.paper.ignoresSafeArea())
        .onChange(of: tableCueActive) { _, active in
            if active {
                showsBoard = false
                showsPublicRecords = false
            }
        }
        .sheet(isPresented: $showsBoard) {
            NavigationStack {
                boardPanel
                    .background(GameTheme.paper.ignoresSafeArea())
                    .navigationTitle("Game Board")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Back to Game") { showsBoard = false }
                        }
                    }
            }
        }
        .sheet(isPresented: $showsPublicRecords) {
            NavigationStack {
                ScrollView { publicRecordsPanel.padding(20) }
                    .background(GameTheme.paper.ignoresSafeArea())
                    .navigationTitle("Public Game Log")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Back to Game") { showsPublicRecords = false }
                        }
                    }
            }
        }
    }

    private func actionColumn(showsBoardButton: Bool, docksActions: Bool, cardWidth: CGFloat) -> some View {
        VStack(spacing: 0) {
            if docksActions {
                turnHeader(showsBoardButton: showsBoardButton)
                    .padding(.top, 8)
                    .padding(.bottom, 4)
            }
            actionScroller(showsBoardButton: showsBoardButton, includesActions: !docksActions, cardWidth: cardWidth)
            if docksActions { TurnControlsView(store: store, table: table) }
        }
    }

    // The card scrolls with the turn details and shrinks to a thumbnail, so the choices below it are easy to reach.
    private func actionScroller(showsBoardButton: Bool, includesActions: Bool, cardWidth: CGFloat) -> some View {
        let card = store.roomFailed ? nil : table.currentCard.flatMap { catalog.cards[$0.id] }
        return CardScrollView(card: card, cardWidth: cardWidth, hidesCard: card != nil && revealingCardID == card?.id, phase: table.phase) {
            VStack(alignment: .leading, spacing: 16) {
                if includesActions {
                    turnHeader(showsBoardButton: showsBoardButton)
                }
                TurnActionView(store: store, table: table)
                if includesActions { TurnControlsView(store: store, table: table) }
                if store.saveIssue {
                    Label("Your latest move hasn’t been saved", systemImage: "exclamationmark.triangle")
                    Button("Try Saving Again") { store.saveLocal() }
                        .buttonStyle(.bordered)
                        .controlSize(.large)
                }
            }
            .padding(.vertical, 14)
        }
        .accessibilityIdentifier("table-content-scroll")
    }

    private func turnHeader(showsBoardButton: Bool) -> some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
            : AnyLayout(HStackLayout(spacing: 12))
        return layout {
            if let player = table.player(table.actionSeat ?? table.currentSeat) {
                playerStatus(player)
            }
            if showsBoardButton {
                Button { showsBoard = true } label: {
                    Label("Board", systemImage: "map")
                        .labelStyle(.titleAndIcon)
                        .font(.subheadline.weight(.semibold))
                        .padding(.horizontal, 8)
                        .frame(minWidth: 44, minHeight: 44)
                        .fixedSize(horizontal: true, vertical: false)
                        .background(GameTheme.paper, in: RoundedRectangle(cornerRadius: 10))
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .foregroundStyle(GameTheme.tint)
                .accessibilityLabel("View Board")
                .accessibilityIdentifier("table-board")
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .gameCardSurface()
    }

    private func playerStatus(_ player: GamePlayer) -> some View {
        let name = Text(player.displayName).font(.headline)
        let isYourTurn = store.mySeat == player.id && table.actionSeat == player.id
        let caption = isYourTurn ? "Your Turn" : (table.phase == .openingRoll ? "Rolling Next" : "Current Player")
        let position = Text(player.position == 0 ? "Start" : "Space \(player.position)")
            .font(.subheadline.monospacedDigit())
            .foregroundStyle(GameTheme.secondaryText)
        return HStack(spacing: 10) {
            TokenBadge(token: player.token, diameter: 34)
            VStack(alignment: .leading, spacing: 3) {
                Text(caption)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(GameTheme.secondaryText)
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        name
                        Text("·").foregroundStyle(GameTheme.secondaryText).accessibilityHidden(true)
                        position
                    }
                    .fixedSize(horizontal: true, vertical: false)
                    VStack(alignment: .leading, spacing: 3) { name; position }
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("table-current-player")
    }

    private var publicRecordsPanel: some View {
        let visible = table.events.filter { event in
            if table.openingRanking != nil, case let .opening(seat, _) = event { return seat == store.mySeat }
            return true
        }
        let records = Array(visible.suffix(15).enumerated())
        return VStack(alignment: .leading, spacing: 8) {
            if records.isEmpty {
                Text("No entries yet").foregroundStyle(.secondary)
            } else {
                ForEach(records, id: \.offset) { _, event in
                    Text(TableEventLabel.describe(event, table: table)).font(.footnote)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var boardPanel: some View {
        GeometryReader { frame in
            VStack(alignment: .leading, spacing: 10) {
                if let layout = catalog.boards[table.board] {
                    // The board is the big picture. Below it, just enough room for the players
                    // (two per row on a wide screen); with more players that list scrolls.
                    let rows = CGFloat((table.players.count + 1) / 2)
                    let reservedHeight: CGFloat = typeSize.isAccessibilitySize ? 340 : min(40 + rows * 64, 280)
                    let mapHeight = max(min(frame.size.height - reservedHeight, frame.size.height * 0.72), frame.size.height * 0.3)
                    let mapWidth = min(frame.size.width, mapHeight * layout.aspectRatio)
                    BoardView(layout: layout, players: table.players, viewportWidth: mapWidth, title: table.board.title)
                } else {
                    Text(table.board.title).font(.headline).accessibilityAddTraits(.isHeader)
                }
                ScrollView {
                    PlayerCardsPanel(table: table, catalog: catalog)
                        .padding(.horizontal, 16)
                        .padding(.bottom, 12)
                }
                .scrollBounceBehavior(.basedOnSize)
                .accessibilityIdentifier("board-positions")
            }
            .padding(.top, 8)
        }
    }
}
