import SwiftUI
import GameCore

struct FirstRollView: View {
    let table: TableState

    var body: some View {
        Text(table.openingAttempt == 1 ? "Take turns rolling two dice. The highest roll goes first." : "Only the players tied for the highest roll roll again.")
        DisclosureGroup {
            VStack(alignment: .leading, spacing: 10) {
                ForEach(table.players) { player in
                    if table.openingPending.contains(player.id) || table.openingScores[player.id] != nil {
                        LabeledContent(player.displayName, value: table.openingScores[player.id].map { "\($0) points" } ?? "Not rolled yet")
                            .monospacedDigit()
                    }
                }
            }
        } label: {
            Text("Opening Roll Scores").frame(minHeight: 44)
        }
    }
}
