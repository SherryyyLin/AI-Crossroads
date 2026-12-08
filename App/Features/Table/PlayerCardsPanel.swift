import SwiftUI
import GameCore
import ImageIO
import UIKit

/// Every card each player has drawn, with how the group judged it.
/// Shown under the live board, so a teacher's iPad (or Mac) works as the class display.
struct PlayerCardsPanel: View {
    let table: TableState
    let catalog: ContentCatalog
    @State private var opened: OpenedCard?

    private struct OpenedCard: Identifiable { let id: String }

    enum Outcome: Equatable {
        case pending, positive, negative, noJudgment, debate(winner: String?)
    }

    struct Draw: Identifiable {
        let id: Int
        let seat: Int
        let card: CardReference
        var outcome: Outcome = .pending
    }

    var body: some View {
        let draws = Self.draws(in: table)
        VStack(alignment: .leading, spacing: 8) {
            Text("Players and Cards")
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
            // Adaptive grid (as in the course's card grids): two players per row on an iPad or Mac.
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 270), spacing: 10)], alignment: .leading, spacing: 8) {
                ForEach(table.players) { player in
                    playerCell(player, draws: draws.filter { $0.seat == player.id })
                }
            }
        }
        .sheet(item: $opened) { card in
            CardDetailSheet(id: card.id, catalog: catalog)
        }
        .accessibilityIdentifier("player-cards-panel")
    }

    private func playerCell(_ player: GamePlayer, draws mine: [Draw]) -> some View {
        let isCurrent = player.id == (table.actionSeat ?? table.currentSeat)
        return HStack(alignment: .center, spacing: 8) {
            TokenBadge(token: player.token, diameter: 24)
            VStack(alignment: .leading, spacing: 1) {
                Text(player.displayName)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(1)
                Text(position(of: player))
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(isCurrent ? GameTheme.tint : GameTheme.secondaryText)
            }
            .frame(width: 76, alignment: .leading)
            if mine.isEmpty {
                Text("No cards yet")
                    .font(.caption)
                    .foregroundStyle(GameTheme.secondaryText)
                    .frame(maxWidth: .infinity, minHeight: 50, alignment: .leading)
            } else {
                ScrollView(.horizontal) {
                    HStack(spacing: 6) {
                        ForEach(mine) { draw in thumbnail(draw) }
                    }
                }
                .scrollIndicators(.hidden)
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 5)
        .background(isCurrent ? GameTheme.tint.opacity(0.14) : GameTheme.card.opacity(0.6),
                    in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(isCurrent ? .isSelected : [])
    }

    private func thumbnail(_ draw: Draw) -> some View {
        Button { opened = OpenedCard(id: draw.card.id) } label: {
            ZStack(alignment: .topTrailing) {
                Group {
                    if let image = CardThumbnails.image(for: draw.card.id) {
                        Image(uiImage: image).resizable()
                    } else {
                        RoundedRectangle(cornerRadius: 6).fill(GameTheme.card)
                    }
                }
                .aspectRatio(ScenarioCardArtwork.aspectRatio, contentMode: .fit)
                .frame(height: 46)
                .clipShape(RoundedRectangle(cornerRadius: 5, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 5, style: .continuous)
                        .strokeBorder(draw.outcome == .pending ? GameTheme.tint : GameTheme.cardBorder,
                                      lineWidth: draw.outcome == .pending ? 2 : 1)
                }
                badge(draw.outcome).offset(x: 5, y: -4)
            }
            .padding(.top, 4)
            .padding(.trailing, 5)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(draw.card.id), \(draw.card.kind.title)")
        .accessibilityValue(outcomeText(draw.outcome))
        .accessibilityHint("Opens the card.")
    }

    @ViewBuilder private func badge(_ outcome: Outcome) -> some View {
        let (symbol, color): (String, Color) = switch outcome {
        case .positive: ("hand.thumbsup.fill", BoardPalette.positiveDie)
        case .negative: ("hand.thumbsdown.fill", BoardPalette.negativeDie)
        case .pending: ("ellipsis", GameTheme.tint)
        case .noJudgment: ("equal", BoardPalette.grey)
        case .debate: ("person.2.fill", BoardPalette.orange)
        }
        Image(systemName: symbol)
            .font(.system(size: 9, weight: .bold))
            .foregroundStyle(.white)
            .frame(width: 18, height: 18)
            .background(color, in: Circle())
            .overlay { Circle().strokeBorder(.white.opacity(0.9), lineWidth: 1.5) }
            .accessibilityHidden(true)
    }

    private func position(of player: GamePlayer) -> String {
        if player.position == 0 { return "Start" }
        if player.position == table.board.finish { return "Finish" }
        return "Space \(player.position)"
    }

    private func outcomeText(_ outcome: Outcome) -> String {
        switch outcome {
        case .pending: "Being discussed"
        case .positive: "Positive"
        case .negative: "Negative"
        case .noJudgment: "No judgment (tied twice)"
        case .debate(let winner): winner.map { "Debate won by \($0)" } ?? "Debate tied"
        }
    }

    /// Reads the public game log: each revealed card, then its judgment or debate result.
    static func draws(in table: TableState) -> [Draw] {
        var draws: [Draw] = []
        for (index, event) in table.events.enumerated() {
            switch event {
            case .card(let seat, let card):
                draws.append(Draw(id: index, seat: seat, card: card))
            case .judgment(let card, let result):
                if let last = draws.lastIndex(where: { $0.card == card }) {
                    draws[last].outcome = result == .positive ? .positive : (result == .negative ? .negative : .noJudgment)
                }
            case .debate(let card, let winner, _, _):
                if let last = draws.lastIndex(where: { $0.card == card }) {
                    draws[last].outcome = .debate(winner: table.player(winner)?.displayName)
                }
            default:
                break
            }
        }
        return draws
    }
}

/// Large view of one card, with its English and Chinese text.
private struct CardDetailSheet: View {
    let id: String
    let catalog: ContentCatalog
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    if let image = ScenarioCardArtwork.image(for: id) {
                        RestingScenarioCard(image: image, label: catalog.cards[id]?.english ?? id)
                            .frame(maxWidth: 320)
                    }
                    if let card = catalog.cards[id] {
                        Text(card.english)
                        .frame(maxWidth: 420, alignment: .leading)
                    }
                }
                .padding(24)
                .frame(maxWidth: .infinity)
            }
            .background(GameTheme.paper.ignoresSafeArea())
            .navigationTitle(catalog.cards[id].map { "\($0.kind.title) · \(id)" } ?? id)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
            }
        }
    }
}

/// Small, cached thumbnails of the card faces (the originals are ~2 MB each).
@MainActor
enum CardThumbnails {
    private static let cache = NSCache<NSString, UIImage>()

    static func image(for id: String) -> UIImage? {
        if let cached = cache.object(forKey: id as NSString) { return cached }
        guard let url = Bundle.main.url(forResource: "card-\(id)", withExtension: "png"),
              let source = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceThumbnailMaxPixelSize: 240,
            kCGImageSourceCreateThumbnailWithTransform: true
        ]
        guard let thumb = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else { return nil }
        let image = UIImage(cgImage: thumb)
        cache.setObject(image, forKey: id as NSString)
        return image
    }
}
