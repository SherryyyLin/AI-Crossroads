import SwiftUI
import GameCore

struct DebateView: View {
    let table: TableState

    var body: some View {
        if let pair = table.debate {
            LabeledContent("Positive Position", value: table.player(pair.first)?.displayName ?? "First debater")
            LabeledContent("Negative Position", value: table.player(pair.second)?.displayName ?? "Second debater")
        }
    }
}
