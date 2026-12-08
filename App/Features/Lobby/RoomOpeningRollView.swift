import SwiftUI
import GameCore

struct RoomOpeningRollView: View {
    @ObservedObject var store: GameStore
    let table: TableState
    let round: Int

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text(round == 1 ? "Decide the Turn Order" : "Tiebreak · Round \(round)")
                    .font(.title2.bold())
                    .accessibilityAddTraits(.isHeader)
                if store.roomFailed {
                    Text("The room closed.")
                } else if round == 1 {
                    Text(store.canAct(for: table) ? "Roll when you’re ready." : "Waiting for the other players…")
                } else if let ranking = table.openingRanking {
                    GamePanel {
                        Text(store.canAct(for: table) ? "Your reroll" : "Waiting for the tiebreaker…").font(.headline)
                        ForEach(ranking.tiedSeats.compactMap { table.player($0) }) { player in
                            LabeledContent(player.displayName, value: table.openingScores[player.id].map { "\($0) points" } ?? "Not rolled yet")
                                .monospacedDigit()
                        }
                    }
                    if !ranking.lastTiebreak.isEmpty {
                        GamePanel {
                            Text("Previous Reroll").font(.headline)
                            ForEach(table.players.filter { ranking.lastTiebreak[$0.id] != nil }) { player in
                                if let score = ranking.lastTiebreak[player.id] { LabeledContent(player.displayName, value: "\(score) points") }
                            }
                        }
                    }
                }
            }
            .frame(maxWidth: 520, alignment: .leading)
            .padding(20)
            .frame(maxWidth: .infinity)
        }
        .background(GameTheme.paper.ignoresSafeArea())
        .safeAreaInset(edge: .bottom) {
            if store.canAct(for: table) {
                GameActionButton(title: round == 1 ? "Roll Two Dice" : "Roll Again", systemImage: "dice") {
                    store.playerAction(.roll, revision: table.revision, openingRound: round)
                }
                .accessibilityIdentifier("opening-roll")
                .frame(maxWidth: 520)
                .padding(20)
                .frame(maxWidth: .infinity)
                .background(GameTheme.paper)
            }
        }
    }
}

struct OpeningOrderView: View {
    let players: [GamePlayer]
    let tiebreak: [Int: Int]
    var topScore: Int? = nil
    /// This device's seat in a room (nil on a shared device).
    var viewerSeat: Int? = nil
    var sharedDevice = false
    let onContinue: () -> Void
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOverEnabled
    @State private var seconds = 5
    @State private var appeared = false
    @State private var cheer = 0

    private var first: GamePlayer? { return players.first }
    private var viewerGoesFirst: Bool { return !sharedDevice && first.map { $0.id == viewerSeat } == true }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                if let first { firstRollerCard(first) }
                Text("Turn Order")
                    .font(.boardDisplay(26, relativeTo: .title2))
                    .accessibilityAddTraits(.isHeader)
                ForEach(Array(players.enumerated()), id: \.element.id) { rank, player in
                    HStack(spacing: 12) {
                        Text("\(rank + 1)")
                            .font(.boardNumber(17))
                            .monospacedDigit()
                            .frame(width: 22)
                        TokenBadge(token: player.token)
                        Text(player.displayName).fontWeight(.semibold)
                        if player.id == viewerSeat && !sharedDevice {
                            Text("You").font(.caption.weight(.bold)).foregroundStyle(GameTheme.tint)
                        }
                        Spacer()
                        if let score = tiebreak[player.id] {
                            Text("Reroll: \(score)").font(.subheadline).foregroundStyle(GameTheme.secondaryText)
                        }
                    }
                    .padding(12)
                    .gameCardSurface()
                    .accessibilityElement(children: .combine)
                }
            }
            .frame(maxWidth: 520, alignment: .leading)
            .padding(20)
            .frame(maxWidth: .infinity)
        }
        .accessibilityIdentifier("room-turn-order")
        .safeAreaInset(edge: .bottom) {
            GameActionButton(title: "Continue · \(seconds)s", systemImage: "arrow.right", action: onContinue)
                .accessibilityLabel("Continue")
                .accessibilityValue("\(seconds) seconds")
                .accessibilityIdentifier("room-order-continue")
                .frame(maxWidth: 520)
                .padding(20)
                .frame(maxWidth: .infinity)
                .background(GameTheme.paper)
        }
        // The first player's own phone vibrates (on a shared device, the device itself does).
        .sensoryFeedback(.success, trigger: cheer)
        .onAppear {
            if viewerGoesFirst || sharedDevice { cheer += 1 }
            if voiceOverEnabled, let first {
                AccessibilityNotification.Announcement(viewerGoesFirst ? "You rolled the highest. You go first."
                                                                       : "\(first.displayName) rolled the highest and goes first.").post()
            }
            if reduceMotion { appeared = true }
            else { withAnimation(.spring(duration: 0.5, bounce: 0.3)) { appeared = true } }
        }
        .task(id: scenePhase) {
            guard scenePhase == .active else { return }
            do {
                while seconds > 0 {
                    try await Task.sleep(for: .seconds(1))
                    seconds -= 1
                }
                onContinue()
            } catch {
                print("😡 ERROR: \(error.localizedDescription) counting down to the game")
            }
        }
    }

    private func firstRollerCard(_ player: GamePlayer) -> some View {
        VStack(spacing: 12) {
            ZStack {
                Circle().fill(BoardPalette.gold.opacity(0.25)).frame(width: 104, height: 104)
                TokenBadge(token: player.token, diameter: 72)
            }
            .scaleEffect(appeared ? 1 : 0.85)
            Text(viewerGoesFirst ? "You rolled the highest!" : "\(player.displayName) rolled the highest!")
                .font(.boardDisplay(30, relativeTo: .title))
                .multilineTextAlignment(.center)
                .accessibilityAddTraits(.isHeader)
            if let topScore {
                Label {
                    Text("\(topScore)").font(.boardNumber(22)).monospacedDigit()
                } icon: {
                    Image(systemName: "dice.fill")
                }
                .foregroundStyle(BoardPalette.gold)
                .accessibilityLabel("Rolled \(topScore)")
            }
            Text(viewerGoesFirst ? "You go first." : (sharedDevice ? "\(player.displayName) goes first. Pass them the device." : "\(player.displayName) goes first."))
                .font(.headline)
                .foregroundStyle(.white.opacity(0.85))
                .multilineTextAlignment(.center)
        }
        .foregroundStyle(.white)
        .padding(.vertical, 24)
        .padding(.horizontal, 20)
        .frame(maxWidth: .infinity)
        .background {
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .fill(LinearGradient(colors: [Color("OpeningTop"), Color("WinnerDark")], startPoint: .top, endPoint: .bottom))
                .overlay {
                    RadialGradient(colors: [BoardPalette.gold.opacity(0.35), .clear], center: .top, startRadius: 0, endRadius: 220)
                        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
                }
        }
        .opacity(appeared ? 1 : 0)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("first-roller")
    }
}
