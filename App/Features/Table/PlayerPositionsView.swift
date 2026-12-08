import SwiftUI
import GameCore

struct PlayerPositionsView: View {
    let table: TableState
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
            : AnyLayout(HStackLayout(spacing: 8))
        VStack(alignment: .leading, spacing: 8) {
            ForEach(table.players) { player in
                HStack(alignment: typeSize.isAccessibilitySize ? .top : .center, spacing: 8) {
                    TokenBadge(token: player.token, diameter: 23)
                    layout {
                        Text(player.displayName).frame(maxWidth: .infinity, alignment: .leading)
                        if player.id == (table.actionSeat ?? table.currentSeat) {
                            if typeSize.isAccessibilitySize {
                                Text("Current player").foregroundStyle(.secondary)
                            } else {
                                Image(systemName: "arrowtriangle.right.fill").accessibilityLabel("Current player")
                            }
                        }
                        Text(position(of: player)).monospacedDigit().layoutPriority(1)
                    }
                }
                .accessibilityElement(children: .combine)
            }
        }
    }

    private func position(of player: GamePlayer) -> String {
        if player.position == 0 { return "Start" }
        if player.position == table.board.finish { return "Finish" }
        return "Space \(player.position)"
    }
}
