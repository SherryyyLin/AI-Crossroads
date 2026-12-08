import SwiftUI
import UIKit

struct ScenarioView: View {
    let card: CardCopy
    let width: CGFloat
    @Environment(\.tableCueActive) private var tableCueActive
    @State private var showsOriginal = false

    var body: some View {
        if let image = ScenarioCardArtwork.image(for: card.id) {
            Button { showsOriginal = true } label: {
                ScenarioCardFront(image: image, reflection: 0.34, intensity: 0.18)
                    .frame(width: width, height: width / ScenarioCardArtwork.aspectRatio)
                    .shadow(color: .black.opacity(0.16), radius: 8, y: 5)
            }
            .buttonStyle(.plain)
            .background {
                GeometryReader { geometry in
                    Color.clear.preference(key: TableCardLocationKey.self,
                                           value: TableCardLocation(id: card.id, frame: geometry.frame(in: .global)))
                }
            }
            .accessibilityLabel("View Original Card")
            .accessibilityValue(card.english)
            .accessibilityIdentifier("scenario-artwork")
            .frame(maxWidth: .infinity)
            .onChange(of: tableCueActive) { _, active in
                if active { showsOriginal = false }
            }
            .sheet(isPresented: $showsOriginal) {
                NavigationStack {
                    RestingScenarioCard(image: image, label: card.english)
                        .padding(20)
                        .frame(maxWidth: 440)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(GameTheme.paper.ignoresSafeArea())
                        .navigationTitle("\(card.kind.title) · \(card.id)")
                        .navigationBarTitleDisplayMode(.inline)
                        .toolbar {
                            ToolbarItem(placement: .confirmationAction) { Button("Done") { showsOriginal = false } }
                        }
                }
            }
        } else {
            Text(card.english)
        }
    }
}

struct TableCardLocation: Equatable {
    let id: String
    let frame: CGRect
}

struct TableCardLocationKey: PreferenceKey {
    static let defaultValue: TableCardLocation? = nil

    static func reduce(value: inout TableCardLocation?, nextValue: () -> TableCardLocation?) {
        value = nextValue() ?? value
    }
}
