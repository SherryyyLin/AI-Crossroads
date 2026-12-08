import SwiftUI
import UniformTypeIdentifiers

extension View {
    func cardReviewExporter(_ review: CardReviewPDF, isPresented: Binding<Bool>) -> some View {
        modifier(CardReviewExporter(review: review, isPresented: isPresented))
    }
}

private struct CardReviewExporter: ViewModifier {
    let review: CardReviewPDF
    @Binding var isPresented: Bool
    @State private var exportFailed = false

    func body(content: Content) -> some View {
        content
            .fileExporter(isPresented: $isPresented, item: review, contentTypes: [.pdf],
                          defaultFilename: "AI Crossroads - Card Review") { result in
                if case .failure = result { exportFailed = true }
            }
            .alert("Couldn’t export the cards", isPresented: $exportFailed) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("Try exporting the review again.")
            }
    }
}
