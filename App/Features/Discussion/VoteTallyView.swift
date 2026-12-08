import SwiftUI
import GameCore

struct VoteTallyView: View {
    @ObservedObject var store: GameStore
    let table: TableState
    let vote: VoteRound
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        Text(prompt)
        Text("\(vote.eligible) eligible voters")
            .font(.subheadline)
            .foregroundStyle(GameTheme.secondaryText)
        if vote.attempt == 2 {
            Label("Tie · Vote again", systemImage: "arrow.clockwise")
        }
        if store.isHost {
            // Two equal counters side by side, so both fit on a phone without scrolling.
            let layout = typeSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(spacing: 10))
                : AnyLayout(HStackLayout(alignment: .top, spacing: 10))
            layout {
                voteCounter(options.first, icon: icons.first, tint: tints.first, count: \.first, otherVotes: store.voteDraft.second)
                voteCounter(options.second, icon: icons.second, tint: tints.second, count: \.second, otherVotes: store.voteDraft.first)
            }
            Text("\(store.voteDraft.first + store.voteDraft.second) / \(vote.eligible) votes recorded")
                .font(.caption).foregroundStyle(.secondary)
                .frame(maxWidth: .infinity)
        }
    }

    private var prompt: String {
        switch vote.purpose {
        case .scenario: return "Positive or negative?"
        case .challenge:
            let challenger = table.player(table.challenger)?.displayName ?? "A player"
            return "\(challenger)’s challenge: \(table.alternative?.title ?? "")"
        case .debate: return "Which argument was stronger?"
        }
    }

    private var options: (first: String, second: String) {
        switch vote.purpose {
        case .scenario: return ("Positive", "Negative")
        case .challenge: return ("Accept challenge", "Reject challenge")
        case .debate:
            return (table.player(table.debate?.first)?.displayName ?? "First debater", table.player(table.debate?.second)?.displayName ?? "Second debater")
        }
    }

    /// Thumbs up / down for the group's positive–negative vote, as in the printed game.
    private var icons: (first: String?, second: String?) {
        return vote.purpose == .scenario ? ("hand.thumbsup.fill", "hand.thumbsdown.fill") : (nil, nil)
    }

    /// Red for positive and green for negative, as on the dice; the other votes use the game colour.
    private var tints: (first: Color, second: Color) {
        return vote.purpose == .scenario ? (BoardPalette.positiveDie, BoardPalette.negativeDie) : (GameTheme.tint, GameTheme.tint)
    }

    private func voteCounter(_ title: String, icon: String?, tint: Color, count key: WritableKeyPath<VoteTally, Int>, otherVotes: Int) -> some View {
        let count = store.voteDraft[keyPath: key]
        let range = availableRange(otherVotes: otherVotes)
        let shape = RoundedRectangle(cornerRadius: 14, style: .continuous)
        return VStack(spacing: 6) {
            HStack(spacing: 6) {
                if let icon {
                    Image(systemName: icon).foregroundStyle(tint)
                }
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            HStack(spacing: 0) {
                countButton("minus", tint: tint, disabled: count <= range.lowerBound) { binding(key).wrappedValue = count - 1 }
                Text(count, format: .number)
                    .font(.boardNumber(26))
                    .monospacedDigit()
                    .contentTransition(.numericText(value: Double(count)))
                    .animation(.snappy, value: count)
                    .frame(maxWidth: .infinity)
                countButton("plus", tint: tint, disabled: count >= range.upperBound) { binding(key).wrappedValue = count + 1 }
            }
        }
        .padding(.vertical, 10)
        .padding(.horizontal, 8)
        .frame(maxWidth: .infinity)
        .background(tint.opacity(0.1), in: shape)
        .overlay { shape.strokeBorder(tint.opacity(0.35)).allowsHitTesting(false) }
        // VoiceOver: one adjustable element, like a stepper (swipe up or down to change the count).
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(title))
        .accessibilityValue(Text(count, format: .number))
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment where count < range.upperBound: binding(key).wrappedValue = count + 1
            case .decrement where count > range.lowerBound: binding(key).wrappedValue = count - 1
            default: break
            }
        }
    }

    private func countButton(_ symbol: String, tint: Color, disabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.subheadline.weight(.bold))
                .foregroundStyle(.white)
                .frame(width: 30, height: 30)
                .background(tint, in: Circle())
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(PressableStyle())
        .disabled(disabled)
        .opacity(disabled ? 0.35 : 1)
    }

    private func availableRange(otherVotes: Int) -> ClosedRange<Int> {
        return 0...max(0, vote.eligible - otherVotes)
    }

    private func binding(_ key: WritableKeyPath<VoteTally, Int>) -> Binding<Int> {
        Binding(get: { store.voteDraft[keyPath: key] }, set: { value in
            var draft = store.voteDraft
            draft[keyPath: key] = value
            store.setVoteDraft(draft, revision: table.revision)
        })
    }
}
