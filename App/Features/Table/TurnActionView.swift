import SwiftUI
import GameCore

struct TurnActionView: View {
    @ObservedObject var store: GameStore
    let table: TableState
    @AccessibilityFocusState private var headingFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .center, spacing: 12) {
                Text(table.phase.title)
                    .font(.title2.bold()).accessibilityAddTraits(.isHeader)
                    .accessibilityFocused($headingFocused)
                    .frame(maxWidth: .infinity, alignment: .leading)
                // Scaffolding while the group discusses the card: opens only when someone asks.
                if !store.roomFailed, isDiscussion, let card = table.currentCard {
                    DiscussionHintButton(card: card)
                }
            }
            if store.roomFailed {
                Text("This multiplayer game can’t continue. Return to Home to start again.")
            } else {
                phaseDetails
            }
        }
        .onChange(of: table.phase, initial: true) { _, _ in headingFocused = true }
        .onChange(of: table.actionSeat) { _, _ in headingFocused = true }
    }

    private var isDiscussion: Bool {
        switch table.phase {
        case .reading, .consensus, .caseStatement, .challenge, .vote, .debateStatements: true
        default: false
        }
    }

    @ViewBuilder private var phaseDetails: some View {
        switch table.phase {
        case .openingRoll: FirstRollView(table: table)
        case .consensus, .challenge:
            JudgmentView(table: table)
        case .debateStatements:
            DebateView(table: table)
        case .vote:
            if let vote = table.vote { VoteTallyView(store: store, table: table, vote: vote) }
        case .challengeMove:
            EmptyView()
        case .handoff:
            if table.noDebateCard { Text("No Make-a-Case Cards are available. No debate reward is awarded.") }
        case .roll, .reading, .caseStatement, .consequence, .finished: EmptyView()
        }
    }
}
