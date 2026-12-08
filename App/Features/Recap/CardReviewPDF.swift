import CoreTransferable
import GameCore
import ImageIO
import SwiftUI
import UniformTypeIdentifiers

struct CardReviewPDF: Transferable {
    let cards: [CardCopy]

    init(table: TableState, catalog: ContentCatalog) {
        cards = table.revealedCards.compactMap { catalog.cards[$0.id] }
    }

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .pdf) { review in try await review.pdfData() }
    }

    @MainActor
    func pdfData(artworkURL: (String) -> URL? = { id in
        Bundle.main.url(forResource: "card-\(id)", withExtension: "png")
    }) throws -> Data {
        let data = NSMutableData()
        var page = CGRect(x: 0, y: 0, width: 595, height: 842)
        guard !cards.isEmpty, let consumer = CGDataConsumer(data: data as CFMutableData),
              let context = CGContext(consumer: consumer, mediaBox: &page,
                                      [kCGPDFContextTitle: "AI Crossroads - Card Review"] as CFDictionary) else {
            throw CocoaError(.fileWriteUnknown)
        }
        for (index, card) in cards.enumerated() {
            let artwork = artworkURL(card.id).flatMap(Self.loadArtwork)
            let content = ReviewPage(card: card, artwork: artwork, pageNumber: index + 1, pageCount: cards.count)
                .frame(width: page.width, height: page.height)
                .environment(\.colorScheme, .light)
                .environment(\.dynamicTypeSize, .medium)
            ImageRenderer(content: content).render { _, draw in
                context.beginPDFPage(nil)
                draw(context)
                context.endPDFPage()
            }
        }
        context.closePDF()
        return data as Data
    }

    private static func loadArtwork(_ url: URL) -> CGImage? {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
        return CGImageSourceCreateThumbnailAtIndex(source, 0, [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: 900
        ] as CFDictionary)
    }

    private struct ReviewPage: View {
        let card: CardCopy
        let artwork: CGImage?
        let pageNumber: Int
        let pageCount: Int
        private let accent = Color(red: 0.58, green: 0.22, blue: 0.14)

        var body: some View {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("AI CROSSROADS / CARD REVIEW")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(accent)
                    Text("\(card.id) · \(card.kind.title)").font(.system(size: 28, weight: .bold))
                }
                if let artwork {
                    Image(decorative: artwork, scale: 1)
                        .resizable()
                        .scaledToFit()
                        .frame(height: 390)
                        .frame(maxWidth: .infinity)
                }
                passage("ENGLISH", card.english)
                Spacer(minLength: 0)
                Rectangle().fill(accent.opacity(0.35)).frame(height: 1)
                Text("\(pageNumber) / \(pageCount)")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(accent)
                    .frame(maxWidth: .infinity, alignment: .trailing)
            }
            .padding(44)
            .foregroundStyle(Color(red: 0.13, green: 0.10, blue: 0.09))
            .background(.white)
        }

        private func passage(_ language: String, _ copy: String, font: Font = .system(size: 16)) -> some View {
            VStack(alignment: .leading, spacing: 6) {
                Text(language).font(.system(size: 11, weight: .semibold)).foregroundStyle(accent)
                Text(copy).font(font).fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}
