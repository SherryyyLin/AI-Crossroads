import SwiftUI
import GameCore

struct JudgmentView: View {
    let table: TableState

    var body: some View {
        if table.phase == .challenge, let judgment = table.judgment {
            Text("Initial judgment: \(judgment.title)")
            // Wording from the AI Crossroads Quick Start Guide.
            Text("Any player may challenge the active player’s interpretation by proposing an alternative judgment and explaining their reasoning. The group votes; if the challenge is accepted, use the challenger’s outcome to determine movement.")
                .font(.subheadline)
                .foregroundStyle(GameTheme.secondaryText)
        }
    }
}
