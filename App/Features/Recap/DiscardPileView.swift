import SwiftUI

struct DiscardPileView: View {
    let review: CardReviewPDF
    @Environment(\.dismiss) private var dismiss
    @State private var exportsReview = false

    var body: some View {
        NavigationStack {
            Group {
                if review.cards.isEmpty {
                    ContentUnavailableView("No cards revealed yet", systemImage: "rectangle.stack",
                                           description: Text("Cards appear here as soon as they’re revealed."))
                } else {
                    List {
                        Section {
                            ForEach(review.cards, id: \.id) { card in
                                DisclosureGroup {
                                    cardDetails(card)
                                } label: {
                                    Text("\(card.id) · \(card.kind.title)").font(.headline)
                                }
                                .accessibilityIdentifier("discard-card-\(card.id)")
                            }
                        } header: {
                            Text("Cards seen: \(review.cards.count)")
                        } footer: {
                            Text("Includes the card in play. Repeat draws appear once, in the order you first saw them.")
                        }
                    }
                    .scrollContentBackground(.hidden)
                }
            }
            .background(GameTheme.paper.ignoresSafeArea())
            .navigationTitle("Discard Pile")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Done") { dismiss() } }
                ToolbarItem(placement: .primaryAction) {
                    Button("Export PDF", systemImage: "square.and.arrow.up") { exportsReview = true }
                        .labelStyle(.titleAndIcon)
                        .disabled(review.cards.isEmpty)
                        .accessibilityIdentifier("discard-export")
                }
            }
            .cardReviewExporter(review, isPresented: $exportsReview)
        }
    }

    private func cardDetails(_ card: CardCopy) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            if let image = ScenarioCardArtwork.image(for: card.id) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .frame(maxWidth: 180)
                    .accessibilityHidden(true)
            }
            Text(card.english)
        }
        .font(.callout)
        .textSelection(.enabled)
        .padding(.vertical, 8)
    }
}
