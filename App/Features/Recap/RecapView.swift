import SwiftUI
import GameCore

struct RecapView: View {
    let table: TableState
    let catalog: ContentCatalog
    @State private var exportsReview = false

    var body: some View {
        let review = CardReviewPDF(table: table, catalog: catalog)
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                GamePanel {
                    Label("\(table.player(table.winner)?.displayName ?? "A player") wins", systemImage: "trophy.fill")
                        .font(.title.bold()).accessibilityAddTraits(.isHeader)
                    Text("\(table.board.title) · \(table.players.count) players")
                        .foregroundStyle(.secondary)
                }
                if !review.cards.isEmpty {
                    GameActionButton(title: "Export Review Cards", systemImage: "square.and.arrow.up") { exportsReview = true }
                        .accessibilityHint("Save the cards revealed in this game as a PDF.")
                        .accessibilityIdentifier("recap-export")
                }
                GamePanel {
                    PlayerPositionsView(table: table)
                }
                GamePanel {
                    Text("Discussion Recap").font(.headline).accessibilityAddTraits(.isHeader)
                    ForEach(discussed) { entry in
                        DisclosureGroup {
                            if let card = catalog.cards[entry.card.id] {
                                Text(card.english).font(.callout).textSelection(.enabled).padding(.top, 8)
                            }
                            Text(entry.outcome).font(.subheadline).padding(.top, 4)
                            if let challenge = entry.challenge {
                                Text(challenge).font(.subheadline).foregroundStyle(.secondary)
                            }
                        } label: {
                            Text("\(entry.card.id) · \(entry.card.kind.title) · \(entry.outcome)")
                                .frame(minHeight: 44)
                        }
                    }
                    if discussed.isEmpty { Text("No Scenario Cards were drawn this game.") }
                }
            }
            .frame(maxWidth: 720)
            .padding()
            .frame(maxWidth: .infinity)
        }
        .background(GameTheme.paper.ignoresSafeArea())
        .cardReviewExporter(review, isPresented: $exportsReview)
    }

    private var discussed: [RecapEntry] {
        var entries: [RecapEntry] = []
        for (index, event) in table.events.enumerated() {
            switch event {
            case .card(_, let card): entries.append(RecapEntry(id: index, card: card))
            case .judgment(let card, let result):
                if let entry = entries.lastIndex(where: { $0.card == card }) {
                    entries[entry].outcome = result?.title ?? "No judgment"
                }
            case .debate(let card, let winner, _, _):
                if let entry = entries.lastIndex(where: { $0.card == card }) {
                    entries[entry].outcome = table.player(winner).map { "\($0.displayName) won" } ?? "No winner"
                }
            case .challenge(let card, let challenger, let accepted):
                if let entry = entries.lastIndex(where: { $0.card == card }) {
                    let name = table.player(challenger)?.displayName ?? "A player"
                    entries[entry].challenge = accepted ? "\(name)’s challenge accepted" : "\(name)’s challenge not accepted"
                }
            default: break
            }
        }
        return entries
    }

    private struct RecapEntry: Identifiable {
        let id: Int
        let card: CardReference
        var outcome = "No judgment"
        var challenge: String?
    }
}
