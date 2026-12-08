import SwiftUI
import GameCore

struct RootView: View {
    @ObservedObject var store: GameStore
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOverEnabled
    @State private var showsRules = false
    @State private var showsDiscardPile = false
    @State private var confirmsExit = false
    @State private var tablePresentation = TablePresentation()
    @State private var cardLocation: TableCardLocation?

    var body: some View {
        let cue = tablePresentation.cue
        ZStack {
            navigation
                .environment(\.tableCueActive, cue != nil)
                .allowsHitTesting(cue == nil)
                .accessibilityHidden(cue != nil)
            if let cue {
                TableCueView(content: cue.content, cardLocation: cardLocation,
                             viewerSeat: store.mySeat, sharedDevice: store.role == .local) {
                    tablePresentation.finish(cue.id)
                }
                .id(cue.id)
            }
        }
        .onChange(of: store.notice) { _, notice in
            if voiceOverEnabled, let notice {
                AccessibilityNotification.Announcement(noticeText(notice)).post()
            }
        }
        .onChange(of: store.table, initial: true) { previous, table in
            guard store.route == .table, let table, !store.roomFailed else { return }
            let updates = TableCue.updates(from: previous, to: table, mySeat: store.mySeat, hostSeat: store.lobby?.hostSeat)
            tablePresentation.enqueue(table, cues: updates)
            if !updates.isEmpty {
                showsRules = false
                showsDiscardPile = false
            }
        }
        .onChange(of: store.route) { _, route in
            if route != .table {
                tablePresentation = TablePresentation()
                cardLocation = nil
                showsDiscardPile = false
            }
        }
        .onChange(of: store.roomFailed) { _, failed in
            if failed { tablePresentation = TablePresentation(table: store.table) }
        }
        .sheet(isPresented: $showsRules) {
            NavigationStack {
                RulesView()
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) { Button("Done") { showsRules = false } }
                    }
            }
        }
        .sheet(isPresented: $showsDiscardPile) {
            if let table = tablePresentation.displayedTable, let catalog = store.catalog {
                DiscardPileView(review: CardReviewPDF(table: table, catalog: catalog))
            }
        }
        .confirmationDialog("Return to Home?", isPresented: $confirmsExit, titleVisibility: .visible) {
            Button("Back to Home", role: .destructive) { store.goHome() }
        } message: {
            Text(store.role == .local ? "You can resume a saved game from Home." : "You can’t rejoin a room once the game has started.")
        }
    }

    private var navigation: some View {
        NavigationStack(path: Binding(get: { store.navigationPath }, set: store.updateNavigationPath)) {
            HomeView(store: store) { showsRules = true }
                .toolbar(.hidden, for: .navigationBar)
                .safeAreaInset(edge: .bottom) { currentNotice }
                .navigationDestination(for: GameStore.Route.self) { route in
                    screen(for: route)
                        .navigationTitle(title(for: route))
                        .navigationBarTitleDisplayMode(route == .table ? .inline : .automatic)
                        .navigationBarBackButtonHidden(route == .table)
                        .toolbar(.visible, for: .navigationBar)
                        .toolbar {
                            if route == .table {
                                ToolbarItemGroup(placement: .cancellationAction) {
                                    Button("Back to Home", systemImage: "chevron.left") { confirmsExit = true }
                                        .labelStyle(.iconOnly)
                                    if tablePresentation.displayedTable?.parallelOpeningRound == nil {
                                        Button("Discard Pile", systemImage: "rectangle.stack") { showsDiscardPile = true }
                                            .labelStyle(.iconOnly)
                                            .accessibilityIdentifier("table-discard-pile")
                                    }
                                }
                            }
                            ToolbarItem(placement: .primaryAction) { rulesButton }
                        }
                        .safeAreaInset(edge: .bottom) { currentNotice }
                }
        }
    }

    @ViewBuilder private func screen(for route: GameStore.Route) -> some View {
        switch route {
        case .home: EmptyView()
        case .localSetup: SetupView(store: store)
        case .hostSetup: HostSetupView(store: store)
        case .join: JoinRoomView(store: store)
        case .lobby:
            if let lobby = store.lobby { RoomLobbyView(store: store, lobby: lobby) }
        case .table:
            tableScreen.onPreferenceChange(TableCardLocationKey.self) { cardLocation = $0 }
        }
    }

    private func title(for route: GameStore.Route) -> String {
        switch route {
        case .home: ""
        case .localSetup: "Single-Device Setup"
        case .hostSetup: "Host a Room"
        case .join: "Join a Room"
        case .lobby: "Room Lobby"
        case .table: tablePresentation.displayedTable?.phase == .finished ? "Game Recap" : "Game"
        }
    }

    private var rulesButton: some View {
        Button("Rules", systemImage: "book") { showsRules = true }
    }

    @ViewBuilder private var currentNotice: some View {
        if let notice = store.notice { noticeBanner(notice) }
    }

    private func noticeBanner(_ notice: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Label(noticeText(notice), systemImage: "info.circle")
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, 10)
            Button { store.notice = nil } label: {
                Label("Dismiss notice", systemImage: "xmark")
                    .labelStyle(.iconOnly)
                    .frame(minWidth: 44, minHeight: 44)
                    .contentShape(Rectangle())
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 4)
        .background(.regularMaterial)
        .accessibilityElement(children: .contain)
    }

    private func noticeText(_ notice: String) -> String {
        guard store.route == .home else { return notice }
        switch notice {
        case LocalSaveError.incompatible.rawValue: return "This saved game was made with a different version and can’t be resumed."
        case LocalSaveError.corrupt.rawValue: return "The saved game couldn’t be opened."
        default: return "That action couldn’t be completed. Please try again."
        }
    }

    @ViewBuilder private var tableScreen: some View {
        if let table = tablePresentation.displayedTable, let catalog = store.catalog {
            if table.phase == .finished { RecapView(table: table, catalog: catalog) }
            else if let round = table.parallelOpeningRound { RoomOpeningRollView(store: store, table: table, round: round) }
            else { TableView(store: store, table: table, catalog: catalog, revealingCardID: tablePresentation.revealingCardID) }
        }
    }
}
