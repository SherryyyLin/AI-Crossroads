import SwiftUI
import GameCore

struct CardScrollView<Content: View>: View {
    let card: CardCopy?
    let cardWidth: CGFloat
    let hidesCard: Bool       // while the card is still flying onto the table
    let phase: GamePhase      // each new step starts at the top, with the full card
    @ViewBuilder var content: Content

    @State private var scrolled: CGFloat = 0
    private let thumbnailHeight: CGFloat = 64

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(spacing: 0) {
                    if let card, cardWidth > 0 {
                        header(card).zIndex(1) // drawn above the details that scroll underneath it
                    }
                    content
                }
                .id("turn-start")
                .onGeometryChange(for: CGFloat.self) { geometry in
                    -geometry.frame(in: .named("card-scroll")).minY
                } action: { scrolled = $0 }
            }
            .coordinateSpace(.named("card-scroll"))
            .onChange(of: phase) { _, _ in
                proxy.scrollTo("turn-start", anchor: .top)
            }
        }
    }

    private func header(_ card: CardCopy) -> some View {
        let cardHeight = cardWidth / ScenarioCardArtwork.aspectRatio
        let fullHeight = cardHeight + 24
        let thumbHeight = min(thumbnailHeight, cardHeight)
        let thumbWidth = thumbHeight * ScenarioCardArtwork.aspectRatio
        let smallHeight = thumbHeight + 16
        let shrinkDistance = max(1, fullHeight - smallHeight)
        let progress = min(max(scrolled / shrinkDistance, 0), 1)
        let scale = 1 - (1 - thumbHeight / cardHeight) * progress
        let visibleHeight = fullHeight - shrinkDistance * progress
        let slide = min(max((progress - 0.5) / 0.5, 0), 1)

        return GeometryReader { frame in
            let restingLeading = (frame.size.width - cardWidth) / 2          // where the full card sits
            let centeredLeading = (frame.size.width - cardWidth * scale) / 2 // where the shrinking card stays centred
            ZStack(alignment: .top) {
                // Covers the details as they scroll under the small card.
                GameTheme.paper
                    .frame(height: visibleHeight)
                    .overlay(alignment: .bottom) { Divider().opacity(progress) }
                ScenarioView(card: card, width: cardWidth)
                    .frame(width: cardWidth, height: cardHeight)
                    .id(card.id)
                    .opacity(hidesCard ? 0 : 1)
                    .scaleEffect(scale, anchor: .topLeading)
                    .offset(x: centeredLeading * (1 - slide) - restingLeading, y: -4 * progress)
                    .padding(.top, 12)
                    // Where the card is matters only for the card-reveal animation, which uses the full card.
                    .transformPreference(TableCardLocationKey.self) { location in
                        if progress > 0 { location = nil }
                    }
                // The card's words appear beside the thumbnail, so the group still knows what they are discussing.
                Text(card.english)
                    .font(.footnote)
                    .lineLimit(3)
                    .minimumScaleFactor(0.85)
                    .frame(width: max(0, frame.size.width - thumbWidth - 12), height: thumbHeight, alignment: .leading)
                    .frame(maxWidth: .infinity, alignment: .trailing)
                    .padding(.top, 8)
                    .opacity(min(max((progress - 0.75) / 0.25, 0), 1))
                    .accessibilityHidden(true)
            }
        }
        .frame(height: fullHeight)
        .offset(y: max(0, scrolled)) // stays at the top while the details scroll by
    }
}
