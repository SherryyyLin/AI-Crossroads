import SwiftUI
import UIKit
import GameCore

struct TableDiceRoll: Equatable {
    let id: Int
    let player: String
    let dice: [Int]
    let judgment: Judgment?
    let title: String

    init?(id: Int, event: TableEvent, table: TableState) {
        let seat: Int
        switch event {
        case .opening(let roller, let dice):
            seat = roller
            self.dice = dice
            judgment = nil
            title = "Opening Roll"
        case .movement(let roller, _, _, let dice, let direction):
            seat = roller
            self.dice = dice
            judgment = direction
            title = direction?.movementPrompt ?? "Two-Dice Roll"
        default:
            return nil
        }
        guard (1...2).contains(dice.count), dice.allSatisfy({ (1...6).contains($0) }) else { return nil }
        self.id = id
        player = table.player(seat)?.displayName ?? "Player \(seat)"
    }

    var result: String {
        let sum = dice.reduce(0, +)
        let score = "\(sum) \(sum == 1 ? "point" : "points")"
        guard dice.count == 2 else { return score }
        return "Red \(dice[0]) + Green \(dice[1]) = \(score)"
    }
}

struct DiceRollFeedback: View {
    let roll: TableDiceRoll
    let onFinish: () -> Void

    private let entranceDuration = 0.22
    private let exitDuration = 0.18
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOverEnabled
    @Environment(\.prefersTextFirstLayout) private var prefersTextFirstLayout
    @State private var presented = false
    @State private var settled = false
    @State private var beganAt: Date?

    var body: some View {
        let playsAnimation = !reduceMotion && !voiceOverEnabled && !prefersTextFirstLayout
        ZStack {
            Color.black.opacity(presented ? 0.26 : 0)
                .ignoresSafeArea()
                .accessibilityHidden(true)
            diceCard(playsAnimation: playsAnimation)
                .frame(maxWidth: 300)
                .padding(24)
                .opacity(presented ? 1 : 0)
                .scaleEffect(reduceMotion || presented ? 1 : 0.98)
                .offset(y: reduceMotion || presented ? 0 : 12)
                .accessibilityHidden(!presented)
        }
        .task(id: playsAnimation) {
            do {
                withAnimation(.easeOut(duration: entranceDuration)) { presented = true }
                if !settled {
                    if playsAnimation {
                        try await Task.sleep(for: .seconds(entranceDuration))
                        beganAt = Date()
                        try await Task.sleep(for: .seconds(DiceThrowMotion.duration))
                    }
                    try Task.checkCancellation()
                    withAnimation(.easeInOut(duration: 0.12)) { settled = true }
                    if voiceOverEnabled {
                        UIAccessibility.post(notification: .announcement, argument: "\(roll.player) rolled \(roll.result)")
                    }
                }
                try await Task.sleep(for: .milliseconds(850))
                withAnimation(.easeIn(duration: exitDuration)) { presented = false }
                try await Task.sleep(for: .seconds(exitDuration))
                try Task.checkCancellation()
                onFinish()
            } catch {
                print("😡 ERROR: \(error.localizedDescription) rolling the dice")
            }
        }
    }

    private func diceCard(playsAnimation: Bool) -> some View {
        let showsResult = !playsAnimation || settled
        return VStack(spacing: 12) {
            if playsAnimation {
                TimelineView(.animation(paused: showsResult || beganAt == nil)) { timeline in
                    let elapsed = showsResult ? DiceThrowMotion.duration : beganAt.map { timeline.date.timeIntervalSince($0) } ?? 0
                    DiceThrowScene(roll: roll, elapsed: elapsed)
                }
                .frame(width: 176, height: 176)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                .accessibilityHidden(true)
            }
            VStack(spacing: 4) {
                Text("\(roll.player) · \(roll.title)")
                    .font(.subheadline)
                    .foregroundStyle(GameTheme.secondaryText)
                Text(showsResult ? roll.result : "Rolling…")
                    .font(.headline.monospacedDigit())
                    .contentTransition(.opacity)
                    .accessibilityIdentifier(showsResult ? "dice-roll-result" : "dice-roll-progress")
            }
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
        }
        .padding(16)
        .gameCardSurface()
        .shadow(color: .black.opacity(0.18), radius: 18, y: 8)
    }
}
